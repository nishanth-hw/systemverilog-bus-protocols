# Parameterized SPI Master (SystemVerilog)

Synthesizable 8-bit SPI Master supporting all four clock polarity/phase modes (`CPOL` / `CPHA`) and runtime-configurable clock division.

## Verification Output

```text
[PASS] MODE:(0,0) Div=100  | Sent : 8'ha5 | Received : 8'ha5
[PASS] MODE:(0,1) Div=1    | Sent : 8'h3c | Received : 8'h3c
[PASS] MODE:(1,0) Div=1000 | Sent : 8'hf0 | Received : 8'hf0
[PASS] MODE:(1,1) Div=10   | Sent : 8'h5a | Received : 8'h5a
```

## Simulation Waveform

![SPI Master Waveform](spi_master_waveform.png)

## Synthesis Results (Yosys)

Synthesized with **Yosys 0.72+148** (`synth -top spi_master; stat`):

* **Total cells (generic gates):** 159
* **Flip-flops (`$_DFF*` / `$_DFFE*`):** 41 * **Latches (`$_DLATCH*`):** 0
* **Combinational cells:** 118
* **Design check:** 0 problems reported