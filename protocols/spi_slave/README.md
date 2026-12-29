# SPI Slave Controller (SystemVerilog)

A synthesizable, full-duplex 8-bit **Serial Peripheral Interface (SPI) Slave** implemented in SystemVerilog. The module supports all four SPI clock modes (`CPOL`/`CPHA`), synchronizes asynchronous SPI bus signals into the system clock domain, and features a tri-state `MISO` driver for shared multi-slave buses.

---

## Key Features

- **Full SPI Mode Support (Modes 0–3):** Dynamically configures leading/trailing sample and shift edges via `cpol` and `cpha`.
- **Clock-Domain Crossing (CDC) & Edge Detection:** Uses 3-stage shift-register synchronizers (`sclk_sync[2:0]`, `cs_n_sync[2:0]`) and a 2-stage synchronizer (`mosi_sync[1:0]`) on the system `clk` to eliminate metastability and detect clean `sclk` and `cs_n` transitions.
- **3-State FSM (`IDLE` $\rightarrow$ `TRANSFER` $\rightarrow$ `FINISH`):**
  - Captures `tx_data` on the falling edge of `cs_n`.
  - Tracks 16 `sclk` edges (`edge_count` `0`–`15`) per 8-bit frame, with early-abort recovery if `cs_n` de-asserts mid-transfer.
  - Asserts `done` for a single system clock cycle in `FINISH` while latching the received byte onto `rx_data`.
- **Multi-Slave Bus Ready:** Drives `miso` to high-impedance (`1'bz`) whenever `cs_n` is de-asserted so multiple slaves can share a single `MISO` line without bus contention.

---

## Port Interface

| Port | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | `input` | 1 | System clock (oversamples `sclk` and `cs_n`) |
| `rst_n` | `input` | 1 | Active-low asynchronous reset |
| `sclk` | `input` | 1 | Serial clock driven by the SPI Master |
| `mosi` | `input` | 1 | Master Out, Slave In serial data line |
| `cs_n` | `input` | 1 | Active-low Chip Select |
| `cpol` | `input` | 1 | Clock Polarity (`0`: idle low, `1`: idle high) |
| `cpha` | `input` | 1 | Clock Phase (`0`: sample on 1st edge, `1`: sample on 2nd edge) |
| `tx_data` | `input` | 8 | Parallel byte loaded for transmission to the Master |
| `rx_data` | `output` | 8 | Parallel byte received from the Master |
| `done` | `output` | 1 | Single-cycle strobe indicating `rx_data` is valid |
| `miso` | `output` | 1 | Master In, Slave Out serial line (`1'bz` when deselected) |

---

## SPI Mode & Shift Architecture

- **Dynamic Edge Decoding:** `read_mode` and `write_mode` are derived combinationally using `cpol ^ cpha` to select rising vs. falling `sclk` strobes.
- **`CPHA = 1` First-Edge Guard:** In Modes 1 and 3, the first `sclk` edge is a setup edge rather than a shift-out edge. An explicit guard (`!(cpha == 1'b1 && edge_count == 4'd0)`) preserves `tx_shift[7]` on `miso` until after the first sampling edge completes.

---

## Simulation & Verification

The self-checking testbench (`tb_spi_slave.sv`) emulates an SPI Master across all four modes (`100 MHz` system clock, `10 MHz` `sclk`):

| Mode | `(CPOL, CPHA)` | Master $\rightarrow$ Slave (`MOSI`) | Slave $\rightarrow$ Master (`MISO`) | Status |
| :--- | :--- | :--- | :--- | :--- |
| **Mode 0** | `(0, 0)` | `0xA5` | `0x3C` | `PASS` |
| **Mode 1** | `(0, 1)` | `0x5A` | `0xC3` | `PASS` |
| **Mode 2** | `(1, 0)` | `0xF0` | `0x0F` | `PASS` |
| **Mode 3** | `(1, 1)` | `0x96` | `0x69` | `PASS` |

### Run with Icarus Verilog & GTKWave
```bash
iverilog -g2012 -o spi_slave.out spi_slave.sv tb_spi_slave.sv
vvp spi_slave.out
gtkwave spi_slave.vcd
```

## Synthesis Results (Yosys)

Synthesized with **Yosys 0.72+148** (`synth -top spi_slave; stat`):

* **Total cells (generic gates):** 107
* **Flip-flops (`$_DFF*` / `$_DFFE*` / `$_ALDFF*`):** 40 * **Latches (`$_DLATCH*`):** 0
* **Combinational cells:** 67
* **Design check:** 0 problems reported