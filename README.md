# SPI 8-bit CPU

A single-cycle SystemVerilog CPU with a custom 8-bit instruction set, built for
the UCLA Digital Tapeout capstone. An SPI host loads a four-instruction program,
the core executes one instruction per cycle, and the host reads the result on
the next transfer.

**One SKY130 tile · 50 MHz post-route timing target met · 0.941 mW estimated nominal power**

[Explore the routed layout](https://garrettyy.github.io/ttsky-verilog-template/) ·
[View the ASIC build and reports](https://github.com/garrettyy/ttsky-verilog-template/actions/runs/46545395572)

## Architecture

The core has four 8-bit registers, four instruction slots, and eight bytes of
data memory. The ALU shares an adder across addition, subtraction, and load address
calculation. The load/execute controller holds the CPU while the SPI slave receives
four bytes, then runs exactly four core cycles before accepting the next program.
Registers and data memory persist between programs until reset.

```mermaid
flowchart LR
    Host["SPI master"] -->|SCLK, CS_N, MOSI| SPI["SPI slave"]
    SPI -->|MISO| Host
    SPI -->|Bytes + valid| FSM["Load / execute controller"]
    FSM -->|Write instruction bytes| IMEM["Instruction memory · 4 × 8"]
    FSM -->|Run / hold| PC["Program counter"]
    FSM -->|Enable CPU writes| Decode["Control decoder"]
    PC -->|Fetch address| IMEM
    IMEM -->|Opcode| Decode
    IMEM -->|Register fields| RF["Register file · 4 × 8"]
    IMEM -->|Zero-extended immediate| Operand["ALU operand mux"]
    RF -->|Second operand| Operand
    RF -->|First operand| ALU["8-bit ALU"]
    Operand --> ALU
    Decode -.-> ALU
    Decode -.-> Operand
    Decode -.-> WB["Writeback mux"]
    RF -->|Store address and data| DMEM["Data memory · 8 × 8"]
    ALU -->|Load address| DMEM
    ALU -->|Arithmetic or logic result| WB
    DMEM -->|Loaded byte| WB
    WB -->|Register writeback| RF
    DMEM -->|Byte at address 0| SPI
```

## Instruction set

Each instruction is one byte. Bits `[7:5]` hold the opcode. Register numbers
`r0` through `r3` encode as `00`, `01`, `10`, and `11`. All four registers
are writable.

| Format | `[7:5]` | `[4:3]` | `[2:0]` |
| --- | --- | --- | --- |
| R-type | Opcode | First source and destination `rA` | Second source `rB` in `[2:1]`, bit `[0]` ignored |
| I-type | Opcode | Source and destination `rA` | Unsigned immediate `imm3` (0–7) |
| Store | Opcode | Address register `rA` | Data register `rB` in `[2:1]`, bit `[0]` ignored |

| Opcode | Instruction | Operation |
| --- | --- | --- |
| `000` | `ADD rA, rB` | `rA ← rA + rB` |
| `001` | `SUB rA, rB` | `rA ← rA − rB` |
| `010` | `AND rA, rB` | `rA ← rA & rB` |
| `011` | `OR rA, rB` | `rA ← rA OR rB` |
| `100` | `XOR rA, rB` | `rA ← rA XOR rB` |
| `101` | `ADDI rA, imm3` | `rA ← rA + imm3` |
| `110` | `LD rA, imm3` | `rA ← mem[(rA + imm3) mod 8]` |
| `111` | `ST rA, rB` | `mem[rA mod 8] ← rB` |

Arithmetic wraps modulo 256. Data memory uses the low three address bits.
Store sends the address and data directly from the register file. Programs
execute sequentially from slot 0 through slot 3. The ISA has no branches or
condition flags.

<details>
<summary>Original ISA notes and datapath sketch</summary>

<img width="440" alt="Handwritten R-type, I-type, and store instruction encodings" src="https://github.com/user-attachments/assets/9c6d6d2d-9dc7-4b60-af16-2cf2f0891961" />
<img width="640" alt="Hand-drawn CPU datapath with PC, instruction memory, control decoder, register file, ALU, and data memory" src="https://github.com/user-attachments/assets/450cf870-6fa7-44a9-9c22-34f0ef1badee" />

</details>

## SPI demo and verification

Use SPI mode 0, MSB first, with one chip-select assertion per four-byte program.
The simulation uses a 50 MHz core clock and a 3.125 MHz SPI clock. See the
[TinyTapeout pin mapping](info.yaml#L24) and [testbench](test/tb.v).

| Byte | Instruction | Effect after reset |
| --- | --- | --- |
| `A3` | `ADDI r0, 3` | `r0 = 3` |
| `AC` | `ADDI r1, 4` | `r1 = 4` |
| `02` | `ADD r0, r1` | `r0 = 7` |
| `F0` | `ST r2, r0` | `mem[0] = 7` because `r2` starts at zero |

Send `A3 AC 02 F0` over MOSI after reset, deassert chip select, and allow the
four execution cycles to finish. The next transfer returns `07` on MISO
during its first byte while receiving the next program. The first transfer
after reset returns `00`.

The pin-level test verifies successive programs and result readback in RTL and
in the generated gate-level netlist. To run the RTL test locally with Icarus
Verilog, run these commands from the repository root:

```sh
iverilog -g2012 -DSTANDALONE -s tb -o /tmp/capstone_spi_tb src/*.sv src/project.v test/tb.v
vvp /tmp/capstone_spi_tb
```

## Physical design results

The 8-byte design completed place and route on one SKY130 tile at a 20 ns
clock constraint. The die is 161.000 × 111.520 µm. The floorplan reports
9,442.806 µm² of instances in a 16,493.318 µm² core, and global placement
reported 66.398% utilization. GDS generation, precheck, gate-level SPI
simulation, and viewer deployment passed in
[run 46545395572](https://github.com/garrettyy/ttsky-verilog-template/actions/runs/46545395572).
The run's **GDS_logs** artifact contains the raw reports and final layout.

### Post-route timing

All nine analyzed corners had 0 ns setup and hold total negative slack and
zero failing setup or hold endpoints. These are the worst slacks in ns from
`55-openroad-stapostpnr/summary.rpt`.

| Corner | Setup slack (ns) | Hold slack (ns) |
| --- | ---: | ---: |
| nom_tt_025C_1v80 | 11.4268 | 0.3394 |
| nom_ss_100C_1v60 | 3.4849 | 0.9351 |
| nom_ff_n40C_1v95 | 14.1298 | 0.1119 |
| min_tt_025C_1v80 | 11.6519 | 0.3359 |
| min_ss_100C_1v60 | 3.8988 | 0.9290 |
| min_ff_n40C_1v95 | 14.1852 | 0.1097 |
| max_tt_025C_1v80 | 11.2116 | 0.3438 |
| max_ss_100C_1v60 | 3.0815 | 0.9428 |
| max_ff_n40C_1v95 | 14.0743 | 0.1148 |

The worst setup path runs from PC bit 0 to register 2 bit 5. Subtracting its
3.0815 ns slack from the 20 ns period gives an estimated minimum period of
16.9185 ns, or **59.11 MHz**. The implemented clock constraint was 50 MHz.
At the worst slow corner, the report also lists 202 max slew violations
(transition-time limits), separate from setup and hold.

### Hold repair

After clock-tree synthesis, OpenROAD found 143 endpoints requiring hold
repair and inserted 181 hold buffers. In the final netlist and DEF,
`hold100` delays the branch from instruction-memory word 2 bit 5 to mux
`_0795_` at (109.94, 97.92) µm. `hold106` delays the branch from data-memory
word 5 bit 4 to mux `_0749_` at (24.84, 21.76) µm. These delay cells slow
short paths so new data reaches its destination after the hold window.

### Estimated power

The nominal post-route report (`nom_tt_025C_1v80`, 25 °C, 1.80 V,
50 MHz) estimates **0.941 mW** total, including 0.734 mW internal power,
0.207 mW switching power, and 8.53 nW leakage. This is an OpenROAD
estimate without a workload waveform.

## Source and build

- [SystemVerilog RTL and TinyTapeout pin wrapper](src/)
- [TinyTapeout project metadata and pin definitions](info.yaml)
- [GDS workflow](.github/workflows/gds.yaml) and [test workflow](.github/workflows/test.yaml)

Built with the [UCLA capstone starter](https://github.com/UCLA-Tapeout-Club/capstone-skeleton-code)
and the [TinyTapeout SKY130 template](https://github.com/TinyTapeout/ttsky-verilog-template).
