# NPU accelerator with AXI interfaces

A Verilog hardware accelerator exploring matrix multiplication and convolution through a 3 × 3 systolic array. The project combines multiply-accumulate processing elements, a sequencer, an AXI-style control interface and byte-wide streaming interfaces, with testbenches and a small CNN data preparation workflow.

```text
                       control register (load / compute)
                                    │
  8-bit input stream ──► FSM ──► 3 × 3 systolic tile ──► 8-bit output stream
                         │          │
                  weight / input    3 columns × 3 processing elements
                    buffering       20-bit accumulation paths
```

## What the design demonstrates

- **Systolic computation:** nine processing elements organized as three columns, with pipelined operand and partial-sum paths.
- **Sequencing:** an FSM collects nine weight bytes or nine input bytes, schedules computation and emits nine result bytes.
- **Hardware integration:** a control register selects weight loading, while streaming signals carry input and output data.
- **Verification assets:** a matrix testbench and an inference-oriented testbench with saved input vectors.
- **Software-to-hardware exploration:** a CNN notebook and Python scripts for quantized weights, image windows and output visualization.

Each processing element multiplies 8-bit operands and adds into a 20-bit path. The FSM emits the low 8 bits of each result. The RTL treats the operands as unsigned bit vectors, so do not assume signed arithmetic or saturation.

## Interface and current scope

The wrapper exposes AXI4-Lite-style control signals and AXI4-Stream-style data signals. A write to address `0x00` updates the control register; bit 0 selects weight loading when set. Read data returns that register. Reset `rst` is active low.

This is a **prototype interface**, not a full AXI compliance claim: write address and data valid must be asserted together, responses are not held for backpressure, input ready is permanently high, and output ready is not used to stall the FSM. `m_axis_tlast` is asserted whenever output valid is asserted. A system integrating this design needs appropriate protocol handling and further verification.

## Repository layout

```text
rtl/                 Wrapper, FSM, tile, columns and processing elements
sim/                 Matrix, FSM and inference testbenches
sim/data/            Saved weights, image windows and related reference data
software/            Data preparation, FPGA experiment, visualization and CNN notebook
```

Start with [`rtl/npu_axi_wrapper.v`](rtl/npu_axi_wrapper.v) and [`rtl/fsm.v`](rtl/fsm.v). The included FPGA script is an experiment tied to its original hardware setup; inspect its paths and address assumptions before using it. The original Vivado project used Vivado 2019.1 and part `xc7a100tcsg324-1`; generated IP and the machine-specific project are not included, so create a new Vivado project and integrate the RTL as needed.

## Simulate

With Icarus Verilog installed, run the matrix testbench from the repository root:

```bash
iverilog -g2012 -s tb_npu_wrapper_axi -o npu_sim.vvp rtl/*.v sim/tb_npu_wrapper_axi.v
vvp npu_sim.vvp
```

The testbench sends weights and activations of 2 and reports expected results of 12. It prints pass/fail messages; review the output.

For the inference experiment, run from `sim/data` so `$readmemh` can find its input files:

```bash
cd sim/data
iverilog -g2012 -s tb_npu_inference -o npu_inference.vvp ../../rtl/*.v ../tb_npu_inference.v
vvp npu_inference.vvp
```

This testbench reads nine weight bytes and 6,084 image-window bytes, then writes `hardware_output.hex`. It is an exploratory stimulus and capture flow, not an automated end-to-end accuracy proof. The Python visualization expects NumPy and Matplotlib and can be run from `sim/data` as `python ../../software/3_visualize.py`; it compares captured bytes to a software calculation. The notebook uses TensorFlow and additional Python dependencies. Confirm arithmetic interpretation and data ordering before drawing conclusions from comparisons.

## Next steps

Add protocol-compliant handshakes and backpressure, define signed arithmetic and output precision, strengthen self-checking verification, and characterize resource use and timing on a target FPGA.
