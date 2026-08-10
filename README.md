# Single-Cycle MIPS Processor on Zynq-7000

A 32-bit single-cycle MIPS processor implemented in Verilog/SystemVerilog and integrated with the programmable logic of a Zynq-7000 FPGA platform. The processor implements a practical subset of the MIPS instruction set and extends the conventional single-cycle datapath with memory-mapped GPIO for physical switches, push buttons, LEDs, and a seven-segment display.

This repository is an archival/documentation version of the original Digital Systems / Computer Architecture project.

---

## Overview

The project starts from the classical single-cycle MIPS datapath and implements the controller, datapath, ALU, register file, instruction memory, and data memory in RTL.

For FPGA deployment, the processor is extended with an address decoder that maps selected addresses in the processor's load/store address space to physical board peripherals. As a result, normal MIPS `lw` and `sw` instructions can interact with switches, buttons, LEDs, and the seven-segment display without adding dedicated I/O instructions.

The top-level wrapper connects the processor to the Zynq-7000 board I/O and uses the supplied XDC constraints for physical pin mapping.

## Key Features

- 32-bit single-cycle processor architecture
- Verilog/SystemVerilog RTL implementation
- MIPS R-type and I-type instruction subset
- 32 × 32-bit register file with register `$0` hard-wired to zero
- Separate instruction and data memories
- Arithmetic, logical, comparison, load/store, and branch operations
- Sign-extended and zero-extended immediate operands
- `beq` and `bne` branch support
- Memory-mapped GPIO
- DIP-switch and push-button inputs
- LED and seven-segment display outputs
- Zynq-7000 FPGA pin constraints
- Machine-code demo programs supplied as `.hex` files
- 50 MHz PL clock constraint

---

## Architecture

The processor follows a conventional single-cycle organization:

![single cycle MIPS datapath](docs/single_cycle_datapath.png)

The FPGA version adds the address decoder and GPIO registers around the normal load/store datapath. This preserves the processor programming model: software communicates with hardware peripherals using ordinary memory operations.

---

## Supported Instructions

The current controller implements the following instruction subset.

### R-Type

| Instruction | Operation |
|---|---|
| `add` | Signed addition |
| `addu` | Unsigned addition |
| `sub` | Signed subtraction |
| `subu` | Unsigned subtraction |
| `and` | Bitwise AND |
| `or` | Bitwise OR |
| `xor` | Bitwise XOR |
| `nor` | Bitwise NOR |
| `slt` | Signed set-less-than |
| `sltu` | Unsigned set-less-than |

### I-Type / Memory / Branch

| Instruction | Operation |
|---|---|
| `addi` | Add immediate |
| `addiu` | Add immediate unsigned |
| `slti` | Signed set-less-than immediate |
| `sltiu` | Unsigned set-less-than immediate |
| `andi` | AND immediate |
| `ori` | OR immediate |
| `xori` | XOR immediate |
| `lui` | Load upper immediate |
| `lw` | Load word |
| `sw` | Store word |
| `beq` | Branch if equal |
| `bne` | Branch if not equal |

This gives a total of **22 implemented instruction encodings**.

> The design is an educational MIPS subset rather than a complete MIPS ISA implementation. For example, jump instructions, exception handling, multiplication/division, and coprocessor functionality are not included. Signed arithmetic overflow exceptions are also not implemented.

---

## Datapath Operation

### Instruction Fetch

The 32-bit program counter addresses instruction memory. Under normal sequential execution:

```text
PC_next = PC + 4
```

For a taken branch:

```text
PC_next = PC + 4 + (SignExt(immediate) << 2)
```

### Register File

The register file contains 31 stored 32-bit registers, while register `$0` is generated as constant zero.

Two registers can be read combinationally and one register can be written on the rising edge of the clock.

### Immediate Generation

The controller selects between sign extension and zero extension depending on the instruction.

Sign extension is used for instructions such as:

```text
lw
sw
addi
slti
branches
```

Zero extension is used for logical immediate instructions such as:

```text
andi
ori
xori
```

### ALU

The ALU supports:

```text
ADD
SUB
SLT
SLTU
AND
OR
NOR
XOR
LUI
```

The zero output of the ALU is also used by the branch controller to implement `beq` and `bne`.

### Memory Access

The processor uses separate instruction and data memories. Both memories contain 1024 32-bit words and use:

```verilog
address[11:2]
```

as the word index, corresponding to a 4 KiB addressable word-memory region.

---

## Memory-Mapped I/O

The FPGA version adds an address decoder between the processor and the physical peripherals.

Loads from selected addresses return GPIO inputs instead of data-memory contents. Stores to selected addresses update GPIO output registers instead of writing data memory.

### I/O Memory Map

| Address | Hex | Access | Peripheral | Width |
|---:|---:|---|---|---:|
| 4076 | `0xFEC` | Read | Lower DIP switches | 4 bits |
| 4080 | `0xFF0` | Read | Upper DIP switches | 4 bits |
| 4084 | `0xFF4` | Read | Push buttons | 5 bits |
| 4088 | `0xFF8` | Write | LEDs | 15 bits |
| 4092 | `0xFFC` | Write | Seven-segment interface | 12 bits |

All other load/store addresses are routed to normal data memory.

Conceptually:

```text
lw from 0xFEC  -> read DIP[3:0]
lw from 0xFF0  -> read DIP[7:4]
lw from 0xFF4  -> read push buttons

sw to   0xFF8  -> update LEDs
sw to   0xFFC  -> update seven-segment outputs
```

This implementation demonstrates a standard embedded-system technique: **memory-mapped I/O**.

---

## Zynq-7000 Board Integration

The `wrapper_microcontroller` module adapts the processor's generic GPIO signals to physical board I/O.

### Inputs

The wrapper provides:

- 8 DIP switches
- 4 main-board push buttons
- 2 additional push-button inputs
- reset input
- 50 MHz programmable-logic clock

The eight DIP switches are divided into two 4-bit processor input ports:

```text
A_dip_lsb = dip[3:0]
B_dip_msb = dip[7:4]
```

Five buttons are exposed to the processor through the memory-mapped button register.

### Outputs

The processor produces:

```text
D_led  = 15-bit LED output register
E_7seg = 12-bit seven-segment output register
```

The 15 LED bits are distributed between the main-board LEDs and extension-board LEDs.

The 12-bit seven-segment interface controls:

- four digit-select lines
- seven segment lines
- the colon output

The wrapper also performs the required polarity conversion for active-low board signals.

---

## Demo Programs

Three machine-code programs are included:

```text
zynq1.hex
zynq2.hex
zynq3.hex
```

They demonstrate the processor and memory-mapped peripherals at increasing levels of complexity.

### `zynq1.hex`

A compact GPIO example that:

1. loads the two DIP-switch input values,
2. adds them,
3. writes the result to the LED-mapped address,
4. repeats continuously.

In MIPS-like form, the main loop is equivalent to:

```asm
lw    $2, 0xFEC($0)
lw    $3, 0xFF0($0)
addu  $4, $2, $3
sw    $4, 0xFF8($0)
beq   $0, $0, loop
```

This is a useful minimal demonstration of processor-to-peripheral communication.

### `zynq2.hex`

Exercises the DIP-switch inputs and seven-segment output using a lookup-style display program.

### `zynq3.hex`

A more complete seven-segment demonstration and the program currently selected by the supplied FPGA instruction-memory wrapper:

```verilog
$readmemh("zynq3.hex", mem_data);
```

---

## Project Files

| File | Purpose |
|---|---|
| `single_cycle_mips_zynq.sv` | FPGA-integrated single-cycle MIPS core with memory-mapped I/O |
| `single_cycle_mips_zynq.v` | Base single-cycle processor implementation |
| `building_blocks.v` | Register file and asynchronous data memory |
| `wrapper_microcontroller.v` | Zynq board-level wrapper and initialized instruction memory |
| `const.xdc` | FPGA I/O and 50 MHz clock constraints |
| `zynq1.hex` | GPIO demonstration program |
| `zynq2.hex` | Seven-segment demonstration program |
| `zynq3.hex` | Extended seven-segment demonstration program |
| `gpio_simple.v` | Reference/example GPIO address-decoder logic |
| `gpio_main.v` | Original GPIO integration template/reference |

---


## Building the FPGA Design

The project can be reconstructed in Xilinx Vivado.

### 1. Create a Project

Create a new RTL project for the appropriate Zynq-7000 device or board.

### 2. Add RTL Sources

Add:

```text
rtl/core/building_blocks.v
rtl/fpga/single_cycle_mips_mmio.sv
rtl/fpga/wrapper_microcontroller.v
```

Set:

```text
wrapper_microcontroller
```

as the top-level module.

### 3. Add the Program Memory File

Add the desired `.hex` program to the project.

The supplied wrapper currently initializes instruction memory with:

```verilog
$readmemh("zynq3.hex", mem_data);
```

For a cleaner reusable project, this filename can be parameterized or updated to match the selected demonstration program.

### 4. Add Constraints

Add:

```text
constraints/const.xdc
```

The supplied constraint file maps the switches, buttons, LEDs, and seven-segment display and defines a 20 ns clock period:

```tcl
create_clock -period 20.000 [get_ports clk]
```

which corresponds to:

```text
50 MHz
```

### 5. Synthesize and Implement

Run:

```text
Synthesis
    ↓
Implementation
    ↓
Generate Bitstream
```

Program the Zynq-7000 FPGA and use the board switches/buttons to interact with the machine-code program loaded into instruction memory.

---

## Suggested Hardware Demonstration

A simple demonstration sequence for the repository is:

```text
DIP switches
      │
      ▼
memory-mapped LW
      │
      ▼
MIPS program
      │
      ▼
ALU operation
      │
      ▼
memory-mapped SW
      │
      ├────────> LEDs
      │
      └────────> 7-Segment Display
```

For example, `zynq1.hex` continuously reads both 4-bit DIP-switch groups, adds the two values inside the MIPS processor, and writes the result to the LEDs.

A short video or GIF of this behavior is an effective demonstration because it connects the RTL implementation directly to observable FPGA hardware behavior.

---

## Design Scope and Limitations

This project implements a teaching-oriented single-cycle processor and intentionally omits several features found in complete commercial processors:

- no pipelining
- no hazard detection or forwarding
- no instruction or data cache
- no jump / jump-and-link / jump-register support
- no multiply/divide unit
- no exception or interrupt system
- no signed-overflow trap handling
- no operating-system or boot environment
- no AXI connection to the Zynq processing system

The project uses the Zynq device primarily as an FPGA fabric target; the custom processor executes in the programmable logic.

---

## Project Context

This project was developed as a Digital Systems / Computer Architecture exercise to explore CPU microarchitecture, RTL design, machine-code execution, memory-mapped I/O, and FPGA deployment.

Rather than stopping at simulation of the processor core, the design connects the custom single-cycle CPU to real FPGA peripherals, allowing MIPS programs to directly read switches and buttons and drive LEDs and a seven-segment display.
