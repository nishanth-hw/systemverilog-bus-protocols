# AMBA APB Slave

Parameterized 32-bit AMBA APB slave peripheral with four word-aligned registers and zero wait states.

## Register Map
| Address | Register | Access |
| :--- | :--- | :--- |
| `0x00` | `register[0]` | R/W |
| `0x04` | `register[1]` | R/W |
| `0x08` | `register[2]` | R/W |
| `0x0C` | `register[3]` | R/W |

## Features
- **Zero Wait States:** `PREADY` stays high after reset (`PRESETn = 1`).
- **Error Detection:** `PSLVERR` asserts during `ACCESS` (`PSEL && PENABLE`) when `PADDR > 8'h0C` or `PADDR % 4 != 0`.

## Simulation
```bash
iverilog -g2012 -o apb_sim apb_slave.sv tb_apb_slave.sv
vvp apb_sim
gtkwave apb_slave.vcd
```

## Synthesis Results (Yosys)

Synthesized with **Yosys 0.72+148** (`synth -top apb_slave; stat`):

* **Total cells (generic gates):** 407
* **Flip-flops (`$_DFFE_PN0P_`):** 128 * **Latches (`$_DLATCH*`):** 0
* **Combinational cells:** 279
* **Design check:** 0 problems reported