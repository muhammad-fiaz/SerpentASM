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
extern CreateDirectoryA
extern GetLastError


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
extern MessageBeep
extern LoadImageA
extern DrawIconEx


; --- winmm.dll ---
extern mciSendStringA


; --- advapi32.dll ---
extern RegOpenKeyExA
extern RegQueryValueExA
extern RegCloseKey

; --- dwmapi.dll ---
extern DwmSetWindowAttribute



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
extern printf
extern fflush
extern sprintf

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
%include "src/engine/config.asm"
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
    g_LogHinst:     db "main: GetModuleHandleA done", 13, 10, 0
    g_LogBeforeHinst: db "main: calling GetModuleHandleA", 13, 10, 0
    g_DebugFmtFolder: db "DEBUG: g_LogsFolderName = '%s'", 13, 10, 0
    g_DebugFmtPath:   db "DEBUG: g_LogPathBuffer   = '%s'", 13, 10, 0
    g_StaticLogPath:  db "logs\debug_log.txt", 0
    g_LogM1:          db "main: entry", 13, 10, 0
    g_LogM2:          db "main: Before Config_Load", 13, 10, 0
    g_LogM3:          db "main: Config_Load done", 13, 10, 0
    g_LogM4:          db "main: Before Log_Init", 13, 10, 0
    g_LogM5:          db "main: Log_Init done", 13, 10, 0


section .text
main:
    push rbp
    mov rbp, rsp
    sub rsp, 32
    
    ; Setup static log path for early logging
    lea rcx, [g_LogPathBuffer]
    lea rdx, [g_StaticLogPath]
    mov r8, 19                  ; length of "logs\debug_log.txt" + 1
    call MemCopy
    
    mov dword [g_ConfigEnableLogging], 1
    
    lea rcx, [g_LogM1]
    call File_Log
    
    lea rcx, [g_LogM2]
    call File_Log
    
    ; 1. Load config settings first
    call Config_Load
    
    lea rcx, [g_LogM3]
    call File_Log
    
    lea rcx, [g_LogM4]
    call File_Log
    
    ; 2. Initialize log file path
    call Log_Init
    
    lea rcx, [g_LogM5]
    call File_Log
    
    %ifdef DEBUG
        sub rsp, 32
        lea rcx, [g_DebugFmtFolder]
        lea rdx, [g_LogsFolderName]
        call printf
        
        lea rcx, [g_DebugFmtPath]
        lea rdx, [g_LogPathBuffer]
        call printf
        
        xor ecx, ecx            ; NULL to flush all streams
        call fflush
        add rsp, 32
    %endif
    
    ; 3. Create logs directory if required
    mov eax, [g_ConfigEnableLogging]
    test eax, eax
    jz .no_log_dir
    
    cmp byte [g_LogsFolderName], 0
    je .no_log_dir
    
    lea rcx, [g_LogsFolderName]
    xor rdx, rdx                ; NULL
    call CreateDirectoryA
    
.no_log_dir:
    ; Log start
    lea rcx, [g_LogInit]
    call File_Log
    %ifdef DEBUG
        lea rcx, [g_LogInit]
        call Debug_Log
    %endif

    
    lea rcx, [g_LogBeforeHinst]
    call File_Log
    
    ; 1. Query HINSTANCE
    xor ecx, ecx                ; NULL
    call GetModuleHandleA
    mov [g_WindowState + WindowState.hinstance], rax
    
    lea rcx, [g_LogHinst]
    call File_Log
    
    ; 2. Initialize Window
    call Window_Create
    test rax, rax
    jz .failed_exit
    
    ; Load the 96x96 game logo icon from resources (IDI_ICON = 1)
    sub rsp, 48
    mov rcx, [g_WindowState + WindowState.hinstance]
    mov rdx, 1                  ; IDI_ICON = 1
    mov r8d, 1                  ; IMAGE_ICON = 1
    mov r9d, 96                 ; cx = 96
    mov qword [rsp + 32], 96    ; cy = 96
    mov qword [rsp + 40], 0x8000 ; LR_SHARED = 0x8000
    call LoadImageA
    mov [g_hLogoIcon], rax
    add rsp, 48
    
    ; Log window
    lea rcx, [g_LogWin]
    call File_Log
    %ifdef DEBUG
        lea rcx, [g_LogWin]
        call Debug_Log
    %endif
    
    ; Initialize Sound Subsystem
    call Sound_Init
    
    ; Play background music on main menu
    lea rcx, [g_MciPlayBgm]
    call Play_MCI_Command
    
    ; 3. Initialize Renderer (Backbuffer, Fonts, Brushes)
    mov rcx, [g_WindowState + WindowState.hwnd] ; Load from global state to avoid rax clobber by File_Log
    call Renderer_Init
    
    ; Log renderer
    lea rcx, [g_LogRend]
    call File_Log
    %ifdef DEBUG
        lea rcx, [g_LogRend]
        call Debug_Log
    %endif
    
    ; 4. Initialize Game Variables and Subsystems
    call Game_Init
    
    ; Log game init
    lea rcx, [g_LogGame]
    call File_Log
    %ifdef DEBUG
        lea rcx, [g_LogGame]
        call Debug_Log
    %endif
    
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
    call Sound_Shutdown
    
    ; Exit Process clean (Exit Code 0)
    xor ecx, ecx
    call ExitProcess
    
.failed_exit:
    lea rcx, [g_LogFail]
    call File_Log
    %ifdef DEBUG
        lea rcx, [g_LogFail]
        call Debug_Log
    %endif
    
    mov ecx, 1
    call ExitProcess
    
    add rsp, 32
    pop rbp
    ret
