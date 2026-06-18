<div align="center">

# SerpentASM

### A modern, modular Snake game written in x86-64 NASM Assembly for Windows

[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Windows-blue.svg)](#)
[![Architecture](https://img.shields.io/badge/architecture-x86--64-orange.svg)](#)
[![Language](https://img.shields.io/badge/language-NASM%20Assembly-yellow.svg)](#)
[![Compiler](https://img.shields.io/badge/compiler-MinGW--w64%20GCC-purple.svg)](#)
[![Status](https://img.shields.io/badge/status-active-success.svg)](#)
[![Version](https://img.shields.io/badge/version-1.0.0-informational.svg)](#)

SerpentASM is a production-quality, fully modular Snake game written from scratch in x86-64 Intel syntax Assembly for Windows. Utilizing native Win32 APIs and high-performance GDI double-buffered graphics, the project demonstrates advanced systems programming concepts, cache-friendly data structures, custom PRNG algorithm implementations, and low-level stack control.

</div>

---

## Overview

SerpentASM is a performance-focused implementation of the classic Snake game. Moving away from standard console drawing, SerpentASM renders its visuals to a native window using Windows GDI. By operating directly at the compiler level and linking with MinGW-w64 GCC, the code avoids the overhead of runtime translation layers, serving as a demonstration of high-performance native Windows software.

---

## Features

*   **Custom Win32 Windowing:** Registers window classes and instantiates custom windows directly in assembly.
*   **Double-Buffered GDI Graphics:** Custom backbuffer implementation prevents screen flicker and ensures fluid 60 FPS redraws.
*   **Fixed Timestep Loop:** Uses high-resolution CPU performance counters to decouple rendering speeds from gameplay updates.
*   **Persistent High Scores:** Saves and loads high scores locally from `highscore.dat` using Windows File APIs.
*   **Scale-Free Layouts:** Uses coordinate adjustment wrappers to ensure responsive client space sizing regardless of OS theme framing.
*   **Debounced Steering Inputs:** Direction adjustments are stored in input buffers and updated only at simulation steps, eliminating quick-turning self-collisions.
*   **Dynamic Difficulties:** Play through Easy, Medium, and Hard difficulty levels.
*   **Premium Visuals:** Features custom typography and a curated modern dark-mode palette.

---

## Architecture

The project is structured following strict software engineering principles:
*   **Separation of Concerns:** Separate layers handle platform-dependent calls, rendering pipelines, inputs, timers, and game logic.
*   **Data-Oriented Design:** Statically allocated structures keep snake coordinate arrays contiguous in cache, minimizing RAM search times.
*   **Standard Calling Convention Compliance:** Strictly adheres to the official Microsoft x64 Calling Convention.

### 1. Register Classification & Preservations
In compliance with the Microsoft x64 Calling Convention, procedures must classify registers as volatile (scratch) or non-volatile (preserved):

| Register | Classification | Role in SerpentASM |
|---|---|---|
| **RAX** | Volatile | Return value / Arithmetic scratch |
| **RCX** | Volatile | 1st Parameter |
| **RDX** | Volatile | 2nd Parameter / Division remainder |
| **R8** | Volatile | 3rd Parameter |
| **R9** | Volatile | 4th Parameter |
| **R10, R11** | Volatile | Scratch registers |
| **RBX** | Non-Volatile | Must be preserved (e.g. used for window handles) |
| **RDI, RSI** | Non-Volatile | Must be preserved (used in `MemSet` and `MemCopy`) |
| **RSP** | Non-Volatile | Stack Pointer (must maintain alignment) |
| **RBP** | Non-Volatile | Base pointer / stack frame anchor |
| **R12 - R15** | Non-Volatile | Must be preserved if modified |

If a procedure modifies a Non-Volatile register (e.g., `RBX`, `RDI`, `RSI`), it **MUST** push it onto the stack in the prologue and pop it in the epilogue.

### 2. Stack Alignment & Calling Convention
Any call to an external Win32 API function (or internal procedures that call other functions) must:
1.  **Reserve Shadow Space:** Allocate at least 32 bytes (0x20) of stack space immediately below the return address.
2.  **Ensure 16-Byte Alignment:** The stack pointer `RSP` must be aligned to a 16-byte boundary before the `call` instruction is executed.
    *   Since calling a procedure pushes an 8-byte return address, the stack is offset by 8 bytes upon entering a function (`RSP % 16 == 8`).
    *   A function prologue can align this by allocating `S` bytes where `S` is of the form `16 * k + 8` (e.g., `sub rsp, 40` (0x28) or `sub rsp, 104` (0x68)).

#### Argument Passing
*   Arguments 1-4: passed in `RCX`, `RDX`, `R8`, `R9`.
*   Arguments 5+: pushed on the stack at `[rsp + 32]`, `[rsp + 40]`, `[rsp + 48]`, etc.

### 3. Data Structures
The state memory is statically defined in `globals.inc`. Data is organized to avoid pointer indirection and maximize cache locality:

```
[GameState]     - 20 Bytes (Status, difficulty, scores)
[SnakeState]    - 8208 Bytes (Length, direction, and contiguous array of 1024 Points)
[FoodState]     - 12 Bytes (Position Point and active flag)
[InputState]    - 512 Bytes (Active key arrays and previous key arrays for debounce)
[TimerState]    - 32 Bytes (QPC frequencies and accumulator ticks)
```

By keeping the snake body as a contiguous array of 8-byte structures (`Point: x (4 bytes), y (4 bytes)`), shifting coordinates during movement loops is executed as a series of high-speed 64-bit memory loads and stores.


---

## Screenshots Placeholder

*Screenshots demonstrating the Main Menu, active Gameplay grid, and Game Over popups will be placed here.*

---

## Project Structure

```
SerpentASM/
│
├── src/
│   ├── main.asm                 # Master entry point and single compilation unit
│   │
│   ├── game/
│   │   ├── game.asm             # Coordinates state machine and update cycles
│   │   ├── snake.asm            # Snake motion, direction updates, and segment arrays
│   │   ├── food.asm             # Randomized food spawning and overlap prevention
│   │   ├── collision.asm        # Wall, self, and food collision checks
│   │   ├── score.asm            # Score arithmetic and high score file persistence
│   │   └── difficulty.asm       # Tick rates difficulty mapping
│   │
│   ├── engine/
│   │   ├── renderer.asm         # GDI Double-buffering, pens, brushes, and grids
│   │   ├── input.asm            # Event-driven keyboard buffering and debouncers
│   │   ├── timer.asm            # High-resolution performance timer (QPC)
│   │   ├── random.asm           # Lightweight XorShift64 PRNG coordinates solver
│   │   ├── window.asm           # Window class registration and WndProc routing
│   │   └── ui.asm               # Centered typography and modal overlays
│   │
│   ├── platform/
│   │   ├── win32.asm            # Console-based logs and string utilities
│   │   └── memory.asm           # Optimized byte-level MemCopy and MemSet
│   │
│   └── include/
│       ├── constants.inc        # Windows message codes and coordinate bounds
│       ├── macros.inc           # Assertions and compiler debugging macros
│       ├── structures.inc       # Struct memory layouts (GameState, SnakeState, etc.)
│       └── globals.inc          # Statically allocated global variables
│
├── build/                       # Output folder for compiler object files
├── scripts/                     # Shell and batch scripts for building/cleaning

│   ├── build.bat                # Compiles and links SerpentASM (Windows CMD)
│   ├── clean.bat                # Removes temporary build files (Windows CMD)
│   ├── build.sh                 # Compiles and links SerpentASM (Linux/macOS/Bash)
│   └── clean.sh                 # Removes temporary build files (Linux/macOS/Bash)
├── Dockerfile                   # Docker support for containerized build and execution
├── LICENSE                      # MIT License terms
└── README.md                    # Main repository document
```

---

## Installation & Build Instructions

### 1. Clone the Repository
To get started, clone the repository to your local machine:
```bash
git clone https://github.com/muhammad-fiaz/SerpentASM.git
cd SerpentASM
```

### 2. Install Prerequisites

#### Windows
*   **Assembler:** Install [NASM](https://www.nasm.us/) and add its installation folder to your system `PATH`.
*   **Compiler/Linker:** Install [MinGW-w64 GCC](https://www.mingw-w64.org/) and add its `bin` folder to your system `PATH`.

#### Linux (Debian / Ubuntu)
Install the assembler, MinGW-w64 cross-compiler toolchain, and Wine:
```bash
sudo apt update
sudo apt install nasm mingw-w64 wine -y
```

#### macOS
Install the tools using [Homebrew](https://brew.sh/):
```bash
brew install nasm mingw-w64 wine-stable
```

---

## Compiling & Running

### Windows (Native Command Prompt)
To assemble, link, and run native release builds:
```cmd
.\scripts\build.bat
SerpentASM.exe
```
To run cleanups:
```cmd
.\scripts\clean.bat
```

### Windows (Git Bash / WSL / MSYS2)
```bash
chmod +x scripts/build.sh scripts/clean.sh
./scripts/build.sh
./SerpentASM.exe
```

### Linux & macOS (Cross-Compilation with Wine)
Since SerpentASM is built directly on native Windows APIs (Win32 & GDI), it must be cross-compiled on Unix hosts and executed using the Wine compatibility layer:
```bash
# Set execution permissions
chmod +x scripts/build.sh scripts/clean.sh

# Assemble and cross-link using x86_64-w64-mingw32-gcc
./scripts/build.sh

# Run using Wine
wine ./SerpentASM.exe
```
To run cleanups on Unix:
```bash
./scripts/clean.sh
```

### Docker Support (Platform Independent)

To build and run SerpentASM in an isolated Docker container using Wine:

#### 1. Build the Docker Image
```bash
docker build -t serpentasm .
```

#### 2. Run the Game
* **Linux (with X11 forwarding):**
  ```bash
  docker run -it --rm \
    -e DISPLAY=$DISPLAY \
    -v /tmp/.X11-unix:/tmp/.X11-unix \
    serpentasm
  ```
* **macOS (with XQuartz forwarding):**
  1. Open XQuartz, go to Preferences -> Security and check "Allow connections from network clients".
  2. Run the following command in terminal to authorize connection:
     ```bash
     xhost + localhost
     ```
  3. Run the container:
     ```bash
     docker run -it --rm \
       -e DISPLAY=docker.for.mac.host.internal:0 \
       serpentasm
     ```
* **Windows (using WSL / WSLg):**
  ```bash
  docker run -it --rm \
    -e DISPLAY=$DISPLAY \
    -v /tmp/.X11-unix:/tmp/.X11-unix \
    serpentasm
  ```

### Debug Build (All Shells)
To build with diagnostic console logging and safety assertions enabled:
*   **Windows CMD:** `.\scripts\build.bat debug`
*   **Bash / Unix:** `./scripts/build.sh debug`

---

## Controls

*   **W / Arrow Up:** Move UP
*   **S / Arrow Down:** Move DOWN
*   **A / Arrow Left:** Move LEFT
*   **D / Arrow Right:** Move RIGHT / Toggle difficulty (Main Menu)
*   **ENTER:** Start Game / Restart (Game Over Screen)
*   **SPACE:** Pause / Resume
*   **ESCAPE:** Pause / Exit to Menu / Exit Game (Main Menu)

---

## Design Goals

1.  **Zero External Dependencies:** Built solely on native Windows DLLs (`kernel32.dll`, `user32.dll`, `gdi32.dll`) without relying on heavy frameworks like SDL, OpenGL, or C standard runtimes.
2.  **No Allocation Spikes:** Memory for segments, text strings, and drawing buffers is statically allocated in `.bss` and `.data` blocks, eliminating the latency of dynamic heap allocation.
3.  **Modern Aesthetics:** Uses clean slate dark themes, bright neon greens for characters, and coral reds for interactive objects.

---

## Rendering Pipeline

To eliminate flickering, SerpentASM processes draw commands through a GDI-compliant double-buffering pipeline:
```
  [GDI Commands]  -->  [Draw to hdc_back Memory DC]  -->  [Blit to Screen]
 (Clear, Grid, Snake,                                    (BitBlt transfer
   Food, Dashboard)                                       during paint frame)
```
A memory device context (`hdc_back`) is generated at start alongside a target compatible bitmap. All entities draw to this virtual canvas. When complete, a single call to `BitBlt` transfers the buffer to the physical window DC, resulting in a flicker-free visual experience.

---

## Timing System

Simulation frames are governed by a deterministic, accumulator-driven game loop:
1.  **QPC Sampling:** Calls `QueryPerformanceCounter` to calculate delta ticks between frames.
2.  **Accrual:** Adds delta ticks to the timer state accumulator.
3.  **Simulation Step:** If the accumulator exceeds the required ticks-per-step (determined by the difficulty setting), a simulation step is triggered.
4.  **Decoupled Rendering:** Updates happen at 8–18 ticks per second, while rendering redraws run at 60 FPS, ensuring smooth visuals.

---



## Contributing

Contributions are welcome! If you have optimizations or suggestions, please feel free to fork the repository and open a Pull Request.

---

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for more details.
