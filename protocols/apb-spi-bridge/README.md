# APB-to-SPI Bridge

Synthesizable SystemVerilog APB-to-SPI bridge module that exposes a memory-mapped Control and Status Register (CSR) interface over AMBA APB to drive an external `spi_master` peripheral.

## Files
- `apb_spi_bridge.sv` — APB CSR interface, error handling (`PSLVERR`), and `spi_master` instantiation
- `tb_apb_spi_bridge.sv` — Self-contained loopback testbench (`assign miso = mosi;`)
- `waveform.png` — GTKWave simulation trace verifying APB writes/reads, SPI transfer, and `PSLVERR`

## Register Map
| Address | Name | Access | Description |
| :--- | :--- | :--- | :--- |
| `0x00` | `CTRL` | R/W | `[0]` enable, `[1]` cpol, `[2]` cpha, `[3]` start (W1P), `[15:8]` clock_div |
| `0x04` | `STATUS` | R/W1C | `[0]` busy (RO), `[1]` done_flag (W1C) |
| `0x08` | `TX_DATA` | R/W | `[7:0]` transmit byte |
| `0x0C` | `RX_DATA` | RO | `[7:0]` received byte (writes trigger `PSLVERR`) |

## Error Handling (`PSLVERR`)
- Unaligned accesses (`PADDR[1:0] != 2'b00`)
- Out-of-range addresses (`PADDR > 8'h0C`)
- Write attempts to read-only `RX_DATA` (`0x0C`)

## Simulation (Icarus Verilog + GTKWave)
Requires `spi_master.sv` from [`protocols/spi_master/`](../spi_master/) at compile time.

From the repository root (`systemverilog-bus-protocols`):
```bash
iverilog -g2012 -o sim.out protocols/spi_master/spi_master.sv protocols/apb-spi-bridge/apb_spi_bridge.sv protocols/apb-spi-bridge/tb_apb_spi_bridge.sv
vvp sim.out
gtkwave tb_apb_spi_bridge.vcd
```

## Synthesis Results (Yosys)

Synthesized with **Yosys 0.72+148** (`synth -top apb_spi_bridge; stat`), including the instantiated `spi_master` submodule:

* **Total cells (full hierarchy):** 305 (146 local bridge + 159 `spi_master`)
* **Flip-flops (`$_DFF*` / `$_DFFE*`):** 69 (28 local bridge + 41 `spi_master`) * **Latches (`$_DLATCH*`):** 0
* **Combinational cells:** 236
* **Design check:** 0 problems reported