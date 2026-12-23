# SM-8 Computer

SM-8 is an 8-bit computer built bottom-up in SystemVerilog, from NAND gates to a programmable CPU. It runs in simulation: no FPGA or physical hardware is required.

## See it in action

**[Open the live execution demo](https://smehnazcodes.github.io/SM-8-Computer/)** and press **Play**. The browser replays a real SystemVerilog simulation of the [countdown program](hdl/programs/countdown.asm): the CPU loads A with 3, subtracts 1 each time through the loop, branches when the result reaches zero, and halts. Use the slider or **Next** to inspect one rising clock edge at a time.

To try your own input, enter two numbers from 0 to 255 and click **Trace addition**. For `2 + 3`, watch A load `02`, B load `03`, and A capture `05` on cycle 16. Try `255 + 1` to see the 8-bit result wrap to zero with carry set. Custom additions use a browser model of the fixed `LDI A; LDI B; ADD; HALT` program, checked cycle-by-cycle against SystemVerilog; arbitrary assembly programs still run through the local simulator.

**Cycle 16 — the first subtraction.** A changes from `03` to `02`. The zero flag is still clear, so the program will loop again.

![SM-8 at cycle 16, with A at 02, B at 01, and the zero flag clear](docs/countdown-running.png)

**Cycle 61 — the CPU stops.** A has reached `00`, the zero flag is set, and the instruction register holds the HALT opcode (`FF`).

![SM-8 halted at cycle 61, with A at 00 and the zero flag set](docs/countdown-halted.png)

## Run it

1. Install Python 3.10+ and [OSS CAD Suite](https://github.com/YosysHQ/oss-cad-suite-build/releases). The suite provides Icarus Verilog, GTKWave, and Yosys.
2. On Windows, open the suite's `start.bat` to get a Command Prompt with the tools on `PATH`, then change to the repository root.
3. Assemble and simulate the countdown program:

   ```bat
   python hdl/tools/run_sm8.py hdl/programs/countdown.asm
   ```

The countdown halts after 61 cycles with `A=00`, `B=01`, `Z=1`, and `C=1`. Each run replaces the outputs under `hdl/build/run/`.

- **Browser:** Open [the execution viewer](hdl/viewer/index.html) locally. **Play** runs the built-in countdown trace; **Open trace CSV** imports a new `hdl/build/run/trace.csv`. Use **Next** or the slider to inspect one clock cycle at a time.
- **GTKWave:** Run `gtkwave hdl/build/run/program.vcd` to inspect signal transitions.
- **Yosys:** Add `--check-netlist` to the runner command to synthesize the CPU and compare the RTL and netlist cycle traces. The netlist outputs go under `hdl/build/run/netlist/` and can be opened with **Compare CSV** in the viewer. This checks functional behavior for the simulated program, not physical timing.

### Example programs

| Program | What to watch |
| --- | --- |
| [countdown.asm](hdl/programs/countdown.asm) | A counts down from 3 to 0; conditional jumps use the stored zero flag. |
| [first_program.asm](hdl/programs/first_program.asm) | Arithmetic and logic operations; adding 1 to FF wraps to 00 and sets Z and C. |
| [jump_demo.asm](hdl/programs/jump_demo.asm) | An unconditional jump forward and another backward. |
| [memory_demo.asm](hdl/programs/memory_demo.asm) | Stores and loads at RAM addresses FE and FF. |

The [standalone assembler](hdl/tools/sm8asm.py) also works without the simulator:

```bat
python hdl/tools/sm8asm.py hdl/programs/countdown.asm -o countdown.hex
```

## How the CPU works

The [top module](hdl/rtl/sm8_cpu.sv) connects an 8-bit program counter, a 256-byte shared instruction/data RAM, an instruction register, registers A and B, an ALU, and a control state machine. The NAND-derived combinational logic includes the ripple-carry adder and muxes. Clocked flip-flops retain the operands, address, and flags.

Instruction fetch takes two rising edges: RAM reads the address on the first, then the instruction register captures the byte and the PC advances on the second. The decoder identifies the operation; the controller sequences write-back, operand fetches, jumps, and RAM access. The viewer's **Fetch valid** indicator marks an arriving byte, which may be an opcode **or** an operand.

### Instruction set

Opcodes and addresses are bytes. Instructions with an immediate or address operand take two bytes: opcode first, operand second. The assembler accepts decimal, `0x` hexadecimal, and `0b` binary numbers, labels for addresses, and `;` comments.

| Opcode (hex) | Assembly | Effect |
| --- | --- | --- |
| 00 | `NOP` | No change. |
| 10 | `LDI A, value` | Load the immediate byte into A. |
| 11 | `LDI B, value` | Load the immediate byte into B. |
| 20 | `ADD` | `A ← A + B`. |
| 21 | `SUB` | `A ← A − B`. |
| 22 | `AND` | `A ← A & B`. |
| 23 | `OR` | Write bitwise OR of A and B into A. |
| 24 | `XOR` | Write bitwise XOR of A and B into A. |
| 30 | `JMP address` | Jump to an absolute byte address. |
| 31 | `JZ address` | Jump if stored Z is 1. |
| 32 | `JNZ address` | Jump if stored Z is 0. |
| 40 | `LDA address` | Read RAM at the address into A. |
| 41 | `STA address` | Write A to RAM at the address. |
| FF | `HALT` | Stop fetching instructions. |

The five ALU instructions update the stored flags. Z is set when the 8-bit result is zero. C reports unsigned carry for ADD, **no borrow** for SUB, and is cleared for bitwise operations. Other instructions leave those flags unchanged. Reserved opcodes stop execution with an illegal-opcode fault.

## Project layout

- [hdl/rtl/](hdl/rtl/) — synthesizable SystemVerilog, from basic gates to the CPU.
- [hdl/tb/](hdl/tb/) — self-checking unit and integration testbenches and the general simulation harness.
- [hdl/tools/](hdl/tools/) — Python assembler and simulator runner.
- [hdl/programs/](hdl/programs/) — assembly demos.
- [hdl/viewer/](hdl/viewer/) — offline browser trace viewer, no server or build needed.

Build products, generated hex images, netlists, and traces are not checked in. The runner regenerates them.
