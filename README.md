# FPGA Conway's Game of Life

A hardware implementation of Conway's Game of Life on the Digilent Nexys 4 FPGA board, displayed on a VGA monitor. A 16×16 board of cells evolves at 4 generations per second. You can choose from 16 built-in starting patterns and 4 display colours using the on-board switches.

## Hardware Demo
*Live demonstration of the Game of Life running on the Nexys 4 board, with the output shown on a VGA monitor:*  
![Game of Life Demo](demo_game_of_life.gif)

*Hardware setup: Nexys 4 connected to a VGA monitor, with the cells shown in blue (`color_sel = 10`):*  
<img src="setup_photo.jpg" alt="Hardware Setup" width="450">

## Tech Stack
- **Language:** Verilog
- **Hardware:** Digilent Nexys 4 (Artix-7), VGA monitor
- **Tools:** Xilinx Vivado

## Key Features
- **Fully parallel Game of Life engine:** All 256 cells compute their next state at the same time, in a single clock cycle.
- **Toroidal board:** Edges wrap around, so a glider leaving the right side comes back on the left.
- **VGA output:** 640×480 @ 60 Hz. Each cell is drawn as a 40×30 pixel block.
- **16 seed patterns:** Spaceships, oscillators and methuselahs are stored in a ROM and selected with the switches.
- **Selectable colour:** Red, green, blue or white live cells.
- **Safe input handling:** Two-flip-flop synchronizers on all switch inputs, plus edge detection that reloads the board automatically when a new pattern is selected.
- **Single clock domain:** Every module runs on the 100 MHz system clock and uses clock enables (25 MHz pixel tick, 4 Hz generation tick) instead of derived clocks.

## Controls
| Input | Board | Function |
|---|---|---|
| `sel[3:0]` | SW0–SW3 | Select the seed pattern (0–15). Changing it restarts the game with the new pattern. |
| `color_sel[1:0]` | SW4–SW5 | Cell colour: `00` red, `01` green, `10` blue, `11` white |
| `load_sw` | SW6 | ON: hold the board on the selected seed. OFF: run the simulation. |
| `rst` | BTNC (center button) | Reset the VGA timing and reload the seed |

## Hardware Architecture

```mermaid
flowchart LR
    SW["Switches<br/>sel, load_sw"] --> SYNC["Synchronizers +<br/>change detection<br/>(top_life)"]
    SYNC -- sel --> ROM["seed_rom<br/>16 patterns"]
    SYNC -- load --> LIFE
    ROM -- "grid_out [255:0]" --> LIFE["life<br/>16×16 engine"]
    CE4["clk_enable4Hz<br/>4 Hz tick"] -- ce --> LIFE
    CE25["clk_enable4M<br/>25 MHz tick"] -- ce --> VSYNC["vga_sync<br/>800×525 counters"]
    LIFE -- "q [255:0]" --> REN["vga_renderer"]
    VSYNC -- "h_count, v_count,<br/>video_on" --> REN
    CSW["Switches<br/>color_sel"] --> REN
    REN -- "RGB 4:4:4" --> VGA["VGA monitor"]
    VSYNC -- "hsync, vsync" --> VGA
```

### RTL Schematic
Elaborated design from Vivado. On the left are the switch synchronizers, the `seed_changed` edge detector and the `load` OR gate. The six submodules sit on the right:
![RTL Schematic](rtl_schematic.png)

| Module | Description |
|---|---|
| `top_life.v` | Top level. Connects all modules and synchronizes the switch inputs. |
| `clk_enable4M.v` | Divides 100 MHz by 4 to produce a one-cycle 25 MHz pixel-tick enable. |
| `clk_enable4Hz.v` | Produces a one-cycle 4 Hz enable that advances the game one generation. |
| `vga_sync.v` | Horizontal and vertical counters, sync pulses and the visible-area signal for 640×480 @ 60 Hz. |
| `vga_renderer.v` | Maps each pixel to a grid cell (`h/40`, `v/30`) and outputs its colour. |
| `seed_rom.v` | Combinational ROM holding 16 starting patterns, 256 bits each. |
| `life.v` | Stores the board and applies the rules (birth on 3 neighbours, survival on 2 or 3) to all cells in parallel. |
| `top_life.xdc` | Pin and clock constraints for the Nexys 4. |

### VGA Timing (640×480 @ 60 Hz, 25 MHz pixel tick)
| | Visible | Front porch | Sync | Back porch | Total |
|---|---|---|---|---|---|
| Horizontal (pixels) | 640 | 16 | 96 | 48 | 800 |
| Vertical (lines) | 480 | 10 | 2 | 33 | 525 |

## Seed Patterns
![Seed Patterns](seed_patterns.svg)

Behaviour on the 16×16 wrap-around board:

| `sel` | Pattern | Type | Behaviour |
|---|---|---|---|
| 0 | Blinker | Oscillator | Period 2 |
| 1 | Glider | Spaceship | Travels diagonally and returns to its start after 64 generations |
| 2 | Lightweight spaceship | Spaceship | Travels horizontally, wrapping every 32 generations |
| 3 | Middleweight spaceship | Spaceship | Travels horizontally, wrapping every 32 generations |
| 4 | Heavyweight spaceship | Spaceship | Travels horizontally, wrapping every 32 generations |
| 5 | Four gliders | Spaceships | Four gliders moving in formation |
| 6 | Oscillator mix | Oscillators | Toad, beacon, blinker and others (period 2) |
| 7 | Clock | Oscillator | Period 2 |
| 8 | Octagon 2 | Oscillator | Period 5 |
| 9 | Figure eight | Oscillator | Period 8 |
| 10 | Kok's galaxy | Oscillator | Period 8 |
| 11 | Tumbler | Oscillator | Period 14 |
| 12 | Pulsar | Oscillator | Period 3 |
| 13 | R-pentomino | Methuselah | Chaotic, settles into a blinker after 67 generations |
| 14 | Diehard | Methuselah | Disappears completely after 130 generations |
| 15 | Acorn | Methuselah | Chaotic, dies out after 85 generations on this board |

## Simulation & Verification
The design was functionally verified in the Vivado Simulator with two self-checking testbenches. Each one prints `PASS`/`FAIL` for every check and a final summary.

**1. Game of Life engine (`tb_life.v`)**
Drives `life` and `seed_rom` directly. The 4 Hz enable is replaced by single-cycle `ce` pulses, so each generation takes one clock instead of 250 ms.
- Reset loads the selected seed, and the board holds steady while `ce = 0`.
- The blinker alternates horizontal/vertical with period 2.
- `load` has priority over `ce`.
- The glider moves one cell diagonally every 4 generations, wraps around the torus, and returns to its start after 64 generations.
- Diehard is still alive at generation 129 and empty at generation 130.
- Every oscillator seed (6–12) is still alive after 100 generations.

*Waveform of the glider walking across the board. The testbench shows the 256-bit board as 16 row signals in binary, so each `1` is a live cell. Every `ce` pulse advances one generation, and the glider in rows 2–5 moves one cell down and to the right every 4 generations:*
![Life Waveform](life_tb.png)

**2. VGA timing (`tb_vga_sync.v`)**
Runs `clk_enable4M` and `vga_sync` for two full frames and measures the real sync waveforms:

| Check | Expected | Result |
|---|---|---|
| Pixel tick period | 40 ns (25 MHz) | ✅ |
| `hsync` period / low width | 32 µs / 3.84 µs | ✅ |
| `vsync` period / low width | 16.8 ms / 64 µs | ✅ |
| Frame rate | 59.52 Hz | ✅ |
| Visible pixels per frame | 640 × 480 = 307,200 | ✅ |
| Counter wrap | h = 799, v = 524 | ✅ |

*Waveform of the first two lines. `h_count` (shown as analog) ramps from 0 to 799 once per 32 µs line, and `video_on` drops after the 640 visible pixels. The marker and cursor measure the `hsync` pulse from 26.275 µs to 30.115 µs: 3.84 µs, i.e. 96 pixels × 40 ns. `v_count` steps to the next line when `h_count` wraps:*
![VGA Waveform](vga_sync_tb.png)

To run a testbench in Vivado, add it under **Simulation Sources**, right-click it and choose **Set as Top**, then click **Run Simulation → Run Behavioral Simulation** and **Run All**. The results appear in the Tcl Console.

## How to Run
1. Open a new RTL project in Xilinx Vivado.
2. Import all the `.v` design files and the `top_life.xdc` constraint file. Add the `tb_*.v` files as simulation sources.
3. Set `top_life` as the Top Module.
4. Run Synthesis, Implementation, and Generate Bitstream.
5. Connect a VGA monitor to the Nexys 4 and program the FPGA board.
6. Choose a pattern with SW0–SW3, turn SW6 off and watch it evolve.

## AI Usage
Artificial Intelligence tools were utilized during this project:
- **Documentation:** Helped structure this README, generate the seed pattern gallery, and verify the behaviour of each seed pattern in a software model.
- **Testbench Generation:** Assisted in writing the self-checking testbenches for the Game of Life engine and the VGA timing.
