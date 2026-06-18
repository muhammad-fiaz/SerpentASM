; =============================================================================
; File: main.asm
; Module: Entry Point & Master Coordinator
; Project: SerpentASM
;
; Description:
;     The primary assembly source file and single compilation unit.
;     Sets up the execution segments, declares external APIs, includes
;     modular sub-files, and runs the main loop.
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

bits 64
default rel

; -----------------------------------------------------------------------------
; Win32 API Function Declarations (Centrally declared for all sub-modules)
; -----------------------------------------------------------------------------

; --- kernel32.dll ---
extern GetModuleHandleA
extern Sleep
extern ExitProcess
extern GetStdHandle
extern WriteConsoleA
extern CreateFileA
extern ReadFile
extern WriteFile
extern CloseHandle
extern QueryPerformanceCounter
extern QueryPerformanceFrequency
extern SetFilePointer

; --- user32.dll ---
extern RegisterClassExA
extern LoadIconA
extern LoadCursorA
extern AdjustWindowRect
extern CreateWindowExA
extern ShowWindow
extern UpdateWindow
extern PeekMessageA
extern TranslateMessage
extern DispatchMessageA
extern PostQuitMessage
extern DestroyWindow
extern DefWindowProcA
extern BeginPaint
extern EndPaint
extern GetDC
extern ReleaseDC
extern MessageBoxA
extern FrameRect

; --- gdi32.dll ---
extern CreateCompatibleDC
extern CreateCompatibleBitmap
extern SelectObject
extern DeleteDC
extern DeleteObject
extern CreateSolidBrush
extern CreatePen
extern MoveToEx
extern LineTo
extern FillRect
extern CreateFontA
extern BitBlt
extern SetTextColor
extern SetBkMode
extern TextOutA
extern GetTextExtentPoint32A

; -----------------------------------------------------------------------------
; Header Files (Constants, Structures, Macros, Globals)
; -----------------------------------------------------------------------------
%include "src/include/constants.inc"
%include "src/include/structures.inc"
%include "src/include/macros.inc"
%include "src/include/globals.inc"

; -----------------------------------------------------------------------------
; Executable Code Segment
; -----------------------------------------------------------------------------
section .text

; Include Platform and Core Utilities
%include "src/platform/memory.asm"
%include "src/platform/win32.asm"

; Include Engine Layers
%include "src/engine/timer.asm"
%include "src/engine/random.asm"
%include "src/engine/input.asm"
%include "src/engine/window.asm"
%include "src/engine/renderer.asm"
%include "src/engine/ui.asm"

; Include Game Rules and Entities
%include "src/game/difficulty.asm"
%include "src/game/score.asm"
%include "src/game/food.asm"
%include "src/game/snake.asm"
%include "src/game/collision.asm"
%include "src/game/game.asm"

; -----------------------------------------------------------------------------
; Procedure:
;     main
;
; Description:
;     Entry point called by the GCC C runtime startup code.
;
; Parameters:
;     None
;
; Returns:
;     EAX - Process return status.
;
; Clobbers:
;     None (triggers termination of the process space)
; -----------------------------------------------------------------------------
global main

section .data
    g_LogInit: db "Checkpoint 0: Start", 13, 10, 0
    g_LogWin:  db "Checkpoint 1: Window Created", 13, 10, 0
    g_LogRend: db "Checkpoint 2: Renderer Init Done", 13, 10, 0
    g_LogGame: db "Checkpoint 3: Game Init Done", 13, 10, 0
    g_LogLoop: db "Checkpoint 4: Game Loop Iteration", 13, 10, 0
    g_LogFail: db "Checkpoint 5: Window Create Failed", 13, 10, 0
    g_LogGetDC:    db "RendInit: GetDC done", 13, 10, 0
    g_LogBeforeGetDC: db "RendInit: calling GetDC", 13, 10, 0
    g_LogCompDC:   db "RendInit: CreateCompatibleDC done", 13, 10, 0
    g_LogCompBmp:  db "RendInit: CreateCompatibleBitmap done", 13, 10, 0
    g_LogSelObj:   db "RendInit: SelectObject done", 13, 10, 0
    g_LogBrush:    db "RendInit: Brushes created", 13, 10, 0
    g_LogFontNorm: db "RendInit: FontNormal created", 13, 10, 0
    g_LogFontTitle:db "RendInit: FontTitle created", 13, 10, 0
    g_LogBeforeQPF: db "TimerInit: calling QPF", 13, 10, 0
    g_LogQPFDone:   db "TimerInit: QPF done", 13, 10, 0
    g_LogQPCDone:   db "TimerInit: QPC done", 13, 10, 0
    g_LogInputInit: db "GameInit: Input_Init done", 13, 10, 0
    g_LogTimerInit: db "GameInit: Timer_Init done", 13, 10, 0
    g_LogRandInit:  db "GameInit: Random_Init done", 13, 10, 0
    g_LogScoreLoad: db "GameInit: Score_Load done", 13, 10, 0

section .text
main:
    push rbp
    mov rbp, rsp
    sub rsp, 32
    
    ; Log start
    lea rcx, [g_LogInit]
    call File_Log
    
    ; 1. Query HINSTANCE
    xor ecx, ecx                ; NULL
    call GetModuleHandleA
    mov [g_WindowState + WindowState.hinstance], rax
    
    ; 2. Initialize Window
    call Window_Create
    test rax, rax
    jz .failed_exit
    
    ; Log window
    lea rcx, [g_LogWin]
    call File_Log
    
    ; 3. Initialize Renderer (Backbuffer, Fonts, Brushes)
    mov rcx, [g_WindowState + WindowState.hwnd] ; Load from global state to avoid rax clobber by File_Log
    call Renderer_Init
    
    ; Log renderer
    lea rcx, [g_LogRend]
    call File_Log
    
    ; 4. Initialize Game Variables and Subsystems
    call Game_Init
    
    ; Log game init
    lea rcx, [g_LogGame]
    call File_Log
    
    ; Main Application Game Loop
.loop_run:
    mov eax, [g_GameState + GameState.is_running]
    test eax, eax
    jz .loop_shutdown
    
    ; Synchronize input buffers: copy previous keys to last_keys
    call Input_Update
    
    ; Process Windows message queue
    call Window_ProcessMessages
    
    ; Exit if window was closed
    mov eax, [g_GameState + GameState.is_running]
    test eax, eax
    jz .loop_shutdown
    
    ; Perform game tick cycle
    call Timer_Update
    call Game_Update
    call Game_Render
    
    ; Cap CPU cycle usage slightly (1ms sleep)
    mov ecx, 1
    call Sleep
    jmp .loop_run
    
.loop_shutdown:
    ; Save High Score and release graphics memory
    call Score_Save
    call Renderer_Shutdown
    
    ; Exit Process clean (Exit Code 0)
    xor ecx, ecx
    call ExitProcess
    
.failed_exit:
    lea rcx, [g_LogFail]
    call File_Log
    
    mov ecx, 1
    call ExitProcess
    
    add rsp, 32
    pop rbp
    ret
