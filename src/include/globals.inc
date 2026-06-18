; =============================================================================
; File: globals.inc
; Module: Global Definitions
; Project: SerpentASM
;
; Description:
;     Declares all static variables and read-only data segments.
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

%ifndef GLOBALS_INC
%define GLOBALS_INC

; -----------------------------------------------------------------------------
; Read-Only Constants and Strings
; -----------------------------------------------------------------------------
section .data
    g_ClassName:         db "SerpentASMClass", 0
    g_WindowTitle:       db "SerpentASM - x86-64 Assembly Snake", 0
    g_ScoreFile:         db "highscore.dat", 0

    ; Font configuration
    g_FontName:          db "Segoe UI", 0

    ; UI Strings - Main Menu
    g_StrTitle:          db "SERPENT ASM", 0
    g_StrStartPrompt:    db "Press ENTER to Start", 0
    g_StrDiffPrompt:     db "Press D to Toggle Difficulty", 0
    g_StrExitPrompt:     db "Press ESC to Exit", 0

    ; UI Strings - Pause Screen
    g_StrPaused:         db "GAME PAUSED", 0
    g_StrResumePrompt:   db "Press SPACE to Resume", 0
    g_StrMenuPrompt:     db "Press ESC for Main Menu", 0

    ; UI Strings - Game Over Screen
    g_StrGameOver:       db "GAME OVER", 0
    g_StrRestartPrompt:  db "Press ENTER to Restart", 0

    ; Difficulty Labels
    g_StrEasy:           db "Difficulty: EASY", 0
    g_StrMedium:         db "Difficulty: MEDIUM", 0
    g_StrHard:           db "Difficulty: HARD", 0

    ; Score Board Labels
    g_StrScorePrefix:    db "SCORE: ", 0
    g_StrHighScorePrefix:db "HIGH: ", 0

    ; Fallback error strings for diagnostic boxes
    g_ErrWinClass:       db "Failed to register window class.", 0
    g_ErrWinCreate:      db "Failed to create window.", 0
    g_ErrTitle:          db "SerpentASM Error", 0

; -----------------------------------------------------------------------------
; Uninitialized State Variables
; -----------------------------------------------------------------------------
section .bss
    ; Game State Structs
    alignb 16
    g_GameState:         resb GameState_size
    alignb 16
    g_SnakeState:        resb SnakeState_size
    alignb 16
    g_FoodState:         resb FoodState_size
    alignb 16
    g_InputState:        resb InputState_size
    alignb 16
    g_TimerState:        resb TimerState_size
    alignb 16
    g_RendererState:     resb RendererState_size
    alignb 16
    g_WindowState:       resb WindowState_size

    ; GDI Brush and Font Handles
    alignb 16
    g_hFontTitle:        resq 1
    alignb 16
    g_hFontNormal:       resq 1
    alignb 16
    g_hBrushBg:          resq 1
    alignb 16
    g_hBrushGrid:        resq 1
    alignb 16
    g_hBrushSnakeHead:   resq 1
    alignb 16
    g_hBrushSnakeBody:   resq 1
    alignb 16
    g_hBrushFood:        resq 1

    ; String Buffers for UI Printing
    alignb 16
    g_ScoreBuffer:       resb 64
    alignb 16
    g_HighScoreBuffer:   resb 64

%endif ; GLOBALS_INC
