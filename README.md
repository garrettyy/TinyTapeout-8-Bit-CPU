# SPI 8-bit Capstone CPU

This project uses the
[TinyTapeout SKY130 Verilog template](https://github.com/TinyTapeout/ttsky-verilog-template).
Build sources and the TinyTapeout pin wrapper are in `src/`.

1. In the fork, enable Actions if GitHub prompts you. Set **Settings → Pages →
   Source → GitHub Actions** for the viewer. Push the project files, or use
   **Actions → gds → Run workflow** after the workflow is available.
2. Open the GDS run and check the build, precheck, gate-level test, and viewer
   jobs. Use the run summary for the resulting viewer and download the build
   artifacts. The ASIC target is 1×1 tile at 50 MHz (20 ns).

The simulation checks SPI at the TinyTapeout pins, so the same stimulus can be
used against RTL and the powered gate-level netlist. See [the design and
pin-level test instructions](docs/info.md).

The 256-byte version exceeded one tile, and the 16-byte version failed
detailed placement after hold repair. This version uses 8 bytes of data
memory to leave more room for placement and timing repair.

<img width="768" height="1024" alt="7F15FD25-AC50-4BF2-B51D-BAAD64B14B45_1_105_c" src="https://github.com/user-attachments/assets/9c6d6d2d-9dc7-4b60-af16-2cf2f0891961" />
<img width="1024" height="768" alt="83FB515E-4839-4201-A30E-4679CD8C275E_1_105_c" src="https://github.com/user-attachments/assets/450cf870-6fa7-44a9-9c22-34f0ef1badee" />


## Physical design results

The 8-byte design completed place and route on one SKY130 tile at a 20 ns
clock constraint. The die is 161.000 × 111.520 µm. The floorplan reports
9,442.806 µm² of instances in a 16,493.318 µm² core, and global placement
reported 66.398% utilization. GDS generation, precheck, gate-level SPI
simulation, and viewer deployment passed in
[run 46545395572](https://github.com/garrettyy/ttsky-verilog-template/actions/runs/46545395572).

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

### Layout

[Open the routed layout](https://garrettyy.github.io/ttsky-verilog-template/).
Add a viewer capture highlighting the ALU and instruction memory for the
capstone submission.
