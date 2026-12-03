# RTL testbenches

Run all tests from the repository root with `make -C test/rtl` using Icarus
Verilog. To run one test, use its module name, for example
`make -C test/rtl spi_slave_tb`.

| Testbench | Coverage |
| --- | --- |
| [`alu_tb`](alu_tb.sv) | All opcodes across all 8-bit operand pairs |
| [`ctrl_unit_tb`](ctrl_unit_tb.sv) | Every instruction byte in LOAD and EXECUTE |
| [`dmem_tb`](dmem_tb.sv) | Reads, writes, reset, address isolation, and the result port |
| [`datapath_tb`](datapath_tb.sv) | Directed and randomized programs compared with a register and memory model, including address wraparound |
| [`instruction_program_tb`](instruction_program_tb.sv) | Calculator and store/load programs through the instruction-memory write port, with reset and rerun |
| [`spi_slave_tb`](spi_slave_tb.sv) | Independent full-duplex SPI transfer, consecutive bytes under one chip select, and partial-transfer abort/restart |
| [`spi_wrapper_tb`](spi_wrapper_tb.sv) | SPI program loading, exactly four execution edges, and result readback |

The [TinyTapeout pin-level test](../tb.v) runs separately in the RTL and
gate-level GitHub workflows.
