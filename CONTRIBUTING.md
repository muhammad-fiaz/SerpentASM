# Contributing to SerpentASM

First off, thank you for taking the time to contribute! It is people like you who make low-level programming communities so vibrant and educational.

Below is a set of guidelines and standards for contributing to **SerpentASM**. Following these rules ensures that our modular assembly base remains clean, stable, and highly performant.

---

## Code of Conduct

By participating in this project, you agree to maintain a respectful, welcoming, and collaborative environment. Please report any unacceptable behavior to the project maintainers.

---

## How Can I Contribute?

### Reporting Bugs
If you find a crash, rendering glitch, or timing anomaly:
1. Check the [Issues](https://github.com/muhammad-fiaz/SerpentASM/issues) list to see if it has already been reported.
2. If not, open a new issue. Include details about your operating system, compiler version (`nasm -v` and `gcc -v`), steps to reproduce, and attach the `debug_log.txt` if available.

### Suggesting Enhancements
We welcome ideas to optimize performance, add features (e.g., sound effects via Win32 Beep/MCI, new UI screens), or improve compatibility:
1. Open an issue describing the proposed enhancement.
2. Outline the benefits and potential architecture shifts.

### Pull Requests (PRs)
1. Fork the repository and create your feature branch: `git checkout -b feature/amazing-feature`.
2. Ensure your code compiles cleanly with **zero warnings and zero errors** using:
   - `.\scripts\build.bat` (Windows)
   - `./scripts/build.sh` (Linux/macOS)
3. Ensure you compile in both `release` and `debug` mode.
4. Document any new assembly procedures following our file and procedure comment headers.
5. Commit your changes using descriptive commit messages (see [Commit Message Guidelines](#commit-message-guidelines)).
6. Open a Pull Request pointing to the `main` branch.

---

## Branching & Commit Guidelines

### Branch Naming Conventions
- `feature/` for new features or subsystems (e.g., `feature/sound-engine`).
- `bugfix/` for bug fixes and crash resolutions (e.g., `bugfix/timer-NX-crash`).
- `docs/` for purely documentation updates (e.g., `docs/update-contributing`).
- `refactor/` for code restructuring that doesn't change behavior.

### Commit Message Guidelines
We use semantic commit prefixes:
- `feat:` for new features (e.g., `feat: implement high score serialization`).
- `fix:` for bug fixes (e.g., `fix: align stack in WndProc WM_PAINT`).
- `docs:` for documentation modifications.
- `style:` for formatting adjustments (comments, whitespace, indentation).
- `refactor:` for code cleanups without functional alterations.
- `chore:` for build system updates, Docker updates, or dependency shifts.

---

## Assembly Coding Style & Conventions

Since SerpentASM is written entirely in x86-64 NASM assembly, consistency in registry use and layout is critical to prevent hard-to-debug memory corruptions and stack violations.

### 1. Register Preservation Rules
Always comply with the Microsoft Win64 Calling Convention:
- **Volatile Registers (Scratch):** `RAX`, `RCX`, `RDX`, `R8`, `R9`, `R10`, `R11`. These can be modified freely.
- **Non-Volatile Registers (Preserved):** `RBX`, `RBP`, `RDI`, `RSI`, `R12`, `R13`, `R14`, `R15`.
- **Rule:** If a procedure uses/modifies any non-volatile register, it **MUST** push it onto the stack during the prologue and pop it in reverse order during the epilogue.

### 2. Stack Alignment (CRITICAL)
- The stack pointer `RSP` **must be 16-byte aligned** before executing any `call` instruction to a external API or nested procedure.
- Since a `call` pushes the 8-byte return address, `RSP` is 8-byte aligned at the start of a procedure (`RSP % 16 == 8`).
- You must allocate stack frame size `S` where `S = 16 * k + 8` (e.g., `32 + 8 = 40` bytes, or `112 + 8 = 120` bytes) to restore alignment.
- **Shadow Space:** You must allocate a minimum of 32 bytes (`sub rsp, 32`) as shadow space before calling any Win32 API functions.
- **Output Parameters:** Do not pass references (like `lpNumberOfBytesRead`) that point inside the shadow space of the called function. Always place them at or above `[rsp + 40]` in your frame.

### 3. Naming Conventions
- **Procedures:** Use `ModuleName_ActionName` (PascalCase, e.g., `Timer_Init`, `Renderer_DrawCell`).
- **Global Variables:** Prefix with `g_` (e.g., `g_GameState`, `g_hBrushBg`).
- **Constants:** Use uppercase snake_case (e.g., `WINDOW_WIDTH`, `COLOR_BG`).
- **Local Labels:** Prefix with a dot (`.`) for local jumps within procedures (e.g., `.loop_run:`, `.done:`).

### 4. Code Formatting
- Code should be clean, using tabulations or spaces consistently (prefer 4 spaces for indentation).
- Write comments explaining the *intent* of blocks, not just restating the assembly instructions.
- Ensure every procedure has the standard documentation header:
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

1. Run `.\scripts\clean.bat` to clear previous outputs.
2. Build in debug mode: `.\scripts\build.bat debug`.
3. Launch `SerpentASM.exe` and monitor the `debug_log.txt` output. Make sure that all checkpoints match and no unexpected behaviors are introduced.
4. Verify code segment compliance: check that code statements reside under `section .text` and read-only variables are under `section .data` or `section .bss`.
