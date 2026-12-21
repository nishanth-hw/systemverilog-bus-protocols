# SystemVerilog Bus Protocols & Verification

Synthesizable RTL designs and self-checking verification environments for industry-standard digital communication and SoC bus protocols.

## Progress Tracker
- [x] **SPI Master** (`protocols/spi_master`) — Parameterized clock divider, all 4 CPOL/CPHA modes, self-checking loopback testbench
- [x] **SPI Slave & Integration** (`protocols/spi_slave`)
- [x] **AMBA APB** (`protocols/amba_apb`)
- [x] **AXI4-Lite** (`protocols/axi4_lite`)
- [x] **APB-to-SPI Bridge** (`protocols/apb-spi-bridge`) — Memory-mapped APB CSR interface driving `spi_master` with `PSLVERR` handling and loopback testbench