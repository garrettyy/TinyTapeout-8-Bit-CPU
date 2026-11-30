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

For the first physical run, check placement utilization before tuning timing.
A 256×8 byte array with whole-memory reset and asynchronous read may map to
2,048 individually stored bits plus read logic. If placement fails, inspect
the synthesized area and ask whether the course permits reducing the memory
depth before changing the architecture or tile target.

In the physical reports, record setup and hold worst slack, total negative
slack, and violating endpoints for each analyzed corner. Use the actual worst
setup slack, since some WNS summaries are zero for a passing design. As a
first estimate, subtract the worst setup slack in ns from the 20 ns period
and divide 1,000 by the result to estimate MHz. Rerun timing or implementation
at the proposed period to validate it. Check hold separately.

To locate inserted hold buffers, start with the timing-repair logs and the
nets they identify. Trace those through the post-repair netlist or layout and
compare against the earlier stage. In the viewer, look for instance names
associated with `alu_inst` and `imem_inst`. If synthesis flattened the
hierarchy, trace the mapped cells from the ALU and IMEM signal names.

Report total power as internal + switching + leakage, with the units, corner,
core frequency, and assumed activity. Distinguish a default-activity estimate
from one using a representative workload waveform. Record actual results
here after the physical run.
