#include <cctype>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <string>
#include <vector>

#include "Vcpu8_top.h"
#include "verilated.h"
#include "verilated_vcd_c.h"

static void print_usage(const char* prog) {
    std::printf(
        "Usage: %s [options]\n"
        "  --max-cycles <N>   Max active clock cycles before timeout (default: 100000)\n"
        "  --vcd <path>       Optional VCD waveform output path\n"
        "  --trace-out <path> Optional commit trace log file path\n"
        "  --ascii            Print printable ASCII character alongside OUT byte\n"
        "  --quiet-trace      Suppress per-commit stdout lines\n"
        "  --allow-fault      Exit 0 even if CPU stops with fault=1\n"
        "  --help             Show this help message\n",
        prog
    );
}

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);

    uint64_t max_cycles = 100000;
    std::string vcd_path;
    std::string trace_path;
    bool show_ascii = false;
    bool quiet_trace = false;
    bool allow_fault = false;

    for (int i = 1; i < argc; ++i) {
        if (std::strcmp(argv[i], "--max-cycles") == 0 && i + 1 < argc) {
            max_cycles = std::strtoull(argv[++i], nullptr, 10);
        } else if (std::strcmp(argv[i], "--vcd") == 0 && i + 1 < argc) {
            vcd_path = argv[++i];
        } else if (std::strcmp(argv[i], "--trace-out") == 0 && i + 1 < argc) {
            trace_path = argv[++i];
        } else if (std::strcmp(argv[i], "--ascii") == 0) {
            show_ascii = true;
        } else if (std::strcmp(argv[i], "--quiet-trace") == 0) {
            quiet_trace = true;
        } else if (std::strcmp(argv[i], "--allow-fault") == 0) {
            allow_fault = true;
        } else if (std::strcmp(argv[i], "--help") == 0) {
            print_usage(argv[0]);
            return 0;
        } else if (argv[i][0] == '+') {
            // Forward plusargs to Verilator runtime
            continue;
        } else {
            std::fprintf(stderr, "Unknown or incomplete argument: %s\n", argv[i]);
            print_usage(argv[0]);
            return 2;
        }
    }

    std::ofstream trace_file;
    if (!trace_path.empty()) {
        trace_file.open(trace_path);
        if (!trace_file.is_open()) {
            std::fprintf(stderr, "ERROR: Failed to open trace output file: %s\n", trace_path.c_str());
            return 2;
        }
    }

    Vcpu8_top* top = new Vcpu8_top;
    VerilatedVcdC* tfp = nullptr;
    if (!vcd_path.empty()) {
        Verilated::traceEverOn(true);
        tfp = new VerilatedVcdC;
        top->trace(tfp, 99);
        tfp->open(vcd_path.c_str());
    }

    uint64_t sim_time = 0;
    auto tick_dump = [&]() {
        if (tfp) {
            tfp->dump(sim_time);
        }
        sim_time += 5;
    };

    // Synchronous active-low reset for 2 cycles
    top->rst_n = 0;
    top->clk = 0;
    top->eval();
    tick_dump();

    for (int r = 0; r < 2; ++r) {
        top->clk = 1;
        top->eval();
        tick_dump();

        top->clk = 0;
        top->eval();
        tick_dump();
    }

    // Release reset cleanly while clk=0 before first active rising edge
    top->rst_n = 1;
    top->eval();
    tick_dump();

    uint64_t cycles = 0;
    uint64_t commits = 0;
    std::vector<uint8_t> out_bytes;
    bool timed_out = false;
    bool last_fault = false;
    uint8_t last_pc = 0;
    uint8_t last_acc = 0;
    uint8_t last_z = 0;
    uint8_t last_c = 0;

    while (cycles < max_cycles) {
        // Rising edge
        top->clk = 1;
        top->eval();
        tick_dump();
        cycles++;

        // Process commit / OUT before checking halted (HALT/fault emits trace_valid on halt edge)
        if (top->trace_valid) {
            commits++;
            last_pc = static_cast<uint8_t>(top->trace_next_pc);
            last_acc = static_cast<uint8_t>(top->trace_acc);
            last_z = static_cast<uint8_t>(top->trace_z & 1U);
            last_c = static_cast<uint8_t>(top->trace_c & 1U);
            last_fault = (top->fault != 0);

            char line[256];
            std::snprintf(
                line, sizeof(line),
                "COMMIT idx=%llu cycle=%llu pc=0x%02X ir=0x%04X next_pc=0x%02X "
                "acc=0x%02X z=%u c=%u mem_we=%u mem_addr=0x%02X mem_data=0x%02X "
                "out_valid=%u out_data=0x%02X halted=%u fault=%u",
                static_cast<unsigned long long>(commits),
                static_cast<unsigned long long>(cycles),
                static_cast<unsigned>(top->trace_pc),
                static_cast<unsigned>(top->trace_ir),
                static_cast<unsigned>(top->trace_next_pc),
                static_cast<unsigned>(top->trace_acc),
                static_cast<unsigned>(top->trace_z & 1U),
                static_cast<unsigned>(top->trace_c & 1U),
                static_cast<unsigned>(top->trace_mem_we & 1U),
                static_cast<unsigned>(top->trace_mem_addr),
                static_cast<unsigned>(top->trace_mem_data),
                static_cast<unsigned>(top->out_valid & 1U),
                static_cast<unsigned>(top->out_data),
                static_cast<unsigned>(top->halted & 1U),
                static_cast<unsigned>(top->fault & 1U)
            );
            if (!quiet_trace) {
                std::printf("%s\n", line);
            }
            if (trace_file.is_open()) {
                trace_file
                    << "{\"trace_valid\":" << static_cast<unsigned>(top->trace_valid)
                    << ",\"trace_pc\":" << static_cast<unsigned>(top->trace_pc)
                    << ",\"trace_ir\":" << static_cast<unsigned>(top->trace_ir)
                    << ",\"trace_next_pc\":" << static_cast<unsigned>(top->trace_next_pc)
                    << ",\"trace_acc\":" << static_cast<unsigned>(top->trace_acc)
                    << ",\"trace_z\":" << static_cast<unsigned>(top->trace_z)
                    << ",\"trace_c\":" << static_cast<unsigned>(top->trace_c)
                    << ",\"trace_mem_we\":" << static_cast<unsigned>(top->trace_mem_we)
                    << ",\"trace_mem_addr\":" << static_cast<unsigned>(top->trace_mem_addr)
                    << ",\"trace_mem_data\":" << static_cast<unsigned>(top->trace_mem_data)
                    << ",\"out_valid\":" << static_cast<unsigned>(top->out_valid)
                    << ",\"out_data\":" << static_cast<unsigned>(top->out_data)
                    << ",\"halted\":" << static_cast<unsigned>(top->halted)
                    << ",\"fault\":" << static_cast<unsigned>(top->fault)
                    << "}\n";
            }
        }

        if (top->out_valid) {
            uint8_t val = static_cast<uint8_t>(top->out_data);
            out_bytes.push_back(val);
            if (show_ascii && std::isprint(val)) {
                std::printf("OUT #%zu: 0x%02X (%u) '%c'\n",
                    out_bytes.size(), static_cast<unsigned>(val), static_cast<unsigned>(val), static_cast<char>(val));
            } else {
                std::printf("OUT #%zu: 0x%02X (%u)\n",
                    out_bytes.size(), static_cast<unsigned>(val), static_cast<unsigned>(val));
            }
        }

        bool is_halted = (top->halted != 0);

        // Falling edge
        top->clk = 0;
        top->eval();
        tick_dump();

        if (is_halted) {
            break;
        }
    }

    if (top->halted == 0) {
        timed_out = true;
    }

    const char* status_str = timed_out ? "TIMEOUT" : (last_fault ? "FAULT" : "HALTED");
    std::printf(
        "SUMMARY: STATUS=%s CYCLES=%llu COMMITS=%llu PC=0x%02X ACC=0x%02X Z=%u C=%u OUT_COUNT=%zu\n",
        status_str,
        static_cast<unsigned long long>(cycles),
        static_cast<unsigned long long>(commits),
        static_cast<unsigned>(last_pc),
        static_cast<unsigned>(last_acc),
        static_cast<unsigned>(last_z),
        static_cast<unsigned>(last_c),
        out_bytes.size()
    );

    std::printf("OUT_BYTES_HEX:");
    for (uint8_t b : out_bytes) {
        std::printf(" 0x%02X", static_cast<unsigned>(b));
    }
    std::printf("\n");

    if (tfp) {
        tfp->close();
        delete tfp;
    }
    top->final();
    delete top;

    if (timed_out) {
        return 2;
    }
    if (last_fault && !allow_fault) {
        return 1;
    }
    return 0;
}
