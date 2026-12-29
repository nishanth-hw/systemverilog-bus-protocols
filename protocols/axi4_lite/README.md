# AMBA AXI4-Lite Slave (SystemVerilog)

A parameterized, synthesizable AMBA AXI4-Lite slave register block implemented in SystemVerilog, verified with a self-checking testbench in **Icarus Verilog** and inspected in **GTKWave**.

## Overview

This module implements a 4-word memory-mapped register bank (`0x00`–`0x0C`) with independent, decoupled AXI4-Lite channels (`AW`, `W`, `B`, `AR`, `R`), byte-level write strobes (`WSTRB`), and address validation with `OKAY` / `SLVERR` responses.

### Parameters
| Parameter | Default | Description |
|---|---|---|
| `DATA_WIDTH` | `32` | Data bus width in bits |
| `ADDR_WIDTH` | `8` | Address bus width in bits |

### Register Map
| Address | Access | Description |
|---|---|---|
| `0x00` | R/W | Register 0 (`mem[0]`) |
| `0x04` | R/W | Register 1 (`mem[1]`) |
| `0x08` | R/W | Register 2 (`mem[2]`) |
| `0x0C` | R/W | Register 3 (`mem[3]`) |

Accesses outside `0x00`–`0x0C` or not 4-byte aligned return `SLVERR` (`2'b10`).

## Key Design Features
- **Decoupled Write Channels:** Uses holding registers (`AWADDR_reg`, `WDATA_reg`, `WSTRB_reg`) and capture flags (`aw_captured`, `w_captured`) so `AW` and `W` handshakes can arrive independently in any order.
- **Byte-Enable Masking:** Applies `WSTRB` per byte lane for partial-word writes.
- **Backpressure & Handshake Guards:** Uses `!BVALID` (Write) and `!RVALID` (Read) guards to prevent overlapping transactions from overwriting active data or responses.
- **Error Handling:** Validates address range (`<= 8'h0C`) and word alignment (`% 4 == 0`), returning `OKAY` (`2'b00`) or `SLVERR` (`2'b10`).

## Files
- `axi4_lite.sv` — AXI4-Lite slave RTL module
- `axi4_lite_tb.sv` — Self-checking SystemVerilog testbench
- `axi4_lite.vcd` — Generated waveform dump (after simulation)

## Simulation & Verification

Compile, run, and view waveforms using Icarus Verilog (`-g2012`) and GTKWave:

```powershell
iverilog -g2012 -o axi4_lite_sim axi4_lite.sv axi4_lite_tb.sv
vvp axi4_lite_sim
gtkwave axi4_lite.vcd
```

## Synthesis Results (Yosys)

Synthesized with **Yosys 0.72+148** (`synth -top axi4_lite; stat`):

* **Total cells (generic gates):** 577
* **Flip-flops (`$_DFF*` / `$_DFFE*`):** 213 * **Latches (`$_DLATCH*`):** 0
* **Combinational cells:** 364
* **Design check:** 0 problems reported