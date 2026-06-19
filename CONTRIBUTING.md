# Contributing to SerpentASM

Thank you for your interest in contributing! Below are the guidelines and standards for contributing to **SerpentASM** to keep the assembly codebase stable and well-aligned.

> [!IMPORTANT]
> **SerpentASM is a Windows-native application.** It is built exclusively on the Win32 API (`kernel32.dll`, `user32.dll`, `gdi32.dll`, `winmm.dll`, `advapi32.dll`, `dwmapi.dll`). **All development, testing, and primary verification must be done on Windows.**

> [!TIP]
> **Linux & macOS contributors:** You can develop and cross-compile SerpentASM on Linux or macOS using `mingw-w64` and run the output executable via [Wine](https://www.winehq.org/). However, please verify your changes natively on Windows before opening a Pull Request.
>
> **Linux setup:**
> ```bash
> sudo apt install nasm mingw-w64 wine -y
> ./scripts/build.sh
> wine ./SerpentASM.exe
> ```
> **macOS setup:**
> ```bash
> brew install nasm mingw-w64 wine-stable
> ./scripts/build.sh
> wine ./SerpentASM.exe
> ```

---

## Code of Conduct

By participating in this project, you agree to maintain a respectful, welcoming, and collaborative environment. Please report any unacceptable behavior to the project maintainers.

---

## How Can I Contribute?

### Reporting Bugs

If you find a crash, rendering glitch, or timing anomaly:
1. Check the [Issues](https://github.com/muhammad-fiaz/SerpentASM/issues) list to see if it has already been reported.
2. If not, open a new issue. Include:
   - Your **operating system** (e.g., Windows 11, Ubuntu 24.04 via Wine 9.x).
   - Compiler versions (`nasm -v` and `gcc -v` or `x86_64-w64-mingw32-gcc -v`).
   - Steps to reproduce the bug.
   - The contents of `logs/debug_log.txt` if available.

### Suggesting Enhancements

We welcome ideas to optimize performance, add features (e.g., new difficulty modes, UI screens, audio improvements), or improve compatibility:
1. Open an issue describing the proposed enhancement.
2. Outline the benefits and any architecture changes required.

### Pull Requests (PRs)

1. Fork the repository and create your feature branch: `git checkout -b feature/amazing-feature`.
2. Ensure your code compiles cleanly with **zero warnings and zero errors** using:
   - **Windows (primary):** `.\scripts\build.bat`
   - **Linux/macOS (optional, cross-compile):** `./scripts/build.sh`
3. Compile in both `release` and `debug` mode before submitting.
4. Document any new assembly procedures using the standard procedure comment header (see [Code Formatting](#4-code-formatting)).
5. Commit your changes using descriptive commit messages (see [Commit Message Guidelines](#commit-message-guidelines)).
6. Open a Pull Request targeting the `main` branch.

> [!NOTE]
> Pull Requests that introduce changes only tested via Wine on Linux/macOS will be reviewed but may require additional Windows-native verification before merging.

---

## Branching & Commit Guidelines

### Branch Naming Conventions
- `feature/` for new features or subsystems (e.g., `feature/sound-engine`).
- `bugfix/` for bug fixes and crash resolutions (e.g., `bugfix/wm-paint-blank-screen`).
- `docs/` for purely documentation updates (e.g., `docs/update-contributing`).
- `refactor/` for code restructuring that doesn't change behavior.

### Commit Message Guidelines
We use semantic commit prefixes:
- `feat:` for new features (e.g., `feat: implement high score serialization`).
- `fix:` for bug fixes (e.g., `fix: handle WM_ERASEBKGND to prevent blank screen`).
- `docs:` for documentation modifications.
- `style:` for formatting adjustments (comments, whitespace, indentation).
- `refactor:` for code cleanups without functional alterations.
- `chore:` for build system updates, Docker updates, or CI workflow changes.

---

## Assembly Coding Style & Conventions

Since SerpentASM is written entirely in x86-64 NASM assembly, consistency in register use and stack layout is critical to prevent hard-to-debug memory corruptions and stack violations.

### 1. Register Preservation Rules
Always comply with the **Microsoft Win64 Calling Convention**:
- **Volatile Registers (Scratch):** `RAX`, `RCX`, `RDX`, `R8`, `R9`, `R10`, `R11`. These can be modified freely.
- **Non-Volatile Registers (Preserved):** `RBX`, `RBP`, `RDI`, `RSI`, `R12`, `R13`, `R14`, `R15`.
- **Rule:** If a procedure uses/modifies any non-volatile register, it **MUST** push it onto the stack during the prologue and pop it in reverse order during the epilogue.

### 2. Stack Alignment (CRITICAL)
- The stack pointer `RSP` **must be 16-byte aligned** before executing any `call` instruction to an external API or nested procedure.
- Since a `call` pushes the 8-byte return address, `RSP` is 8-byte aligned at the start of a procedure (`RSP % 16 == 8`).
- You must allocate stack frame size `S` where `S = 16 * k + 8` (e.g., `32 + 8 = 40` bytes, or `112 + 8 = 120` bytes) to restore alignment.
- **Shadow Space:** You must allocate a minimum of **32 bytes** (`sub rsp, 32`) as shadow space before calling any Win32 API functions.
- **Output Parameters:** Do not pass references (like `lpNumberOfBytesRead`) that point inside the shadow space of the called function. Always place them at or above `[rsp + 40]` in your frame.

### 3. Naming Conventions
- **Procedures:** Use `ModuleName_ActionName` (PascalCase, e.g., `Timer_Init`, `Renderer_DrawCell`).
- **Global Variables:** Prefix with `g_` (e.g., `g_GameState`, `g_hBrushBg`).
- **Constants:** Use uppercase snake_case (e.g., `WINDOW_WIDTH`, `COLOR_BG`).
- **Local Labels:** Prefix with a dot (`.`) for local jumps within procedures (e.g., `.loop_run:`, `.done:`).

### 4. Code Formatting
- Code should be clean, using spaces consistently (prefer 4 spaces for indentation of operands).
- Write comments explaining the *intent* of blocks, not just restating the assembly instructions.
- Ensure every new procedure has the standard documentation header:

```assembly
; -----------------------------------------------------------------------------
; Procedure:
;     Module_Function
;
; Description:
;     Brief explanation of what the procedure does.
;
; Parameters:
;     RCX - Description of first parameter
;     RDX - Description of second parameter
;
; Returns:
;     RAX - Description of return value
;
; Clobbers:
;     List of volatile registers modified (e.g., RAX, RCX, RDX)
; -----------------------------------------------------------------------------
```

---

## Testing & Verification

> [!IMPORTANT]
> All final testing **must** be done on **Windows**. Wine-based testing is acceptable for development iteration, but does not substitute for native verification.

1. Run `.\scripts\clean.bat` to clear previous build outputs.
2. Build in debug mode: `.\scripts\build.bat debug`.
3. Launch `SerpentASM.exe` and monitor `logs/debug_log.txt`. Confirm all startup checkpoints are present.
4. Manually test all game states: Main Menu → Start Game → Pause → Resume → Game Over → Menu → About → Exit.
5. Verify code segment compliance: code statements must reside under `section .text`; read-only variables under `section .data` or `section .bss`.

> [!TIP]
> If developing on Linux or macOS, run `wine ./SerpentASM.exe` after each cross-compiled build to catch obvious regressions early. Then confirm on a real Windows machine before submitting your PR.
