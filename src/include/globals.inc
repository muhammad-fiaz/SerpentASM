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
    g_StrMenuStart:      db "Start Game", 0
    g_StrMenuResetScore: db "Reset High Score", 0
    g_StrMenuSettings:   db "Settings", 0
    g_StrMenuAbout:      db "About", 0
    g_StrMenuExit:       db "Exit", 0
    g_StrMenuHelp:       db "W/S or Arrows to Navigate  |  Click or ENTER to Select", 0
    g_StrStartPrompt:    db "Press ENTER to Start", 0
    g_StrDiffPrompt:     db "Press D to Toggle Difficulty", 0
    g_StrExitPrompt:     db "Press ESC to Exit", 0

    ; UI Strings - Settings Screen
    g_StrSettingsTitle:  db "SETTINGS", 0
    g_StrSoundOn:        db "Sound:          ON", 0
    g_StrSoundOff:       db "Sound:          OFF", 0
    g_StrWrapOn:         db "Wrap Screen:    ON", 0
    g_StrWrapOff:        db "Wrap Screen:    OFF", 0
    g_StrThemeDark:      db "Theme:          DARK", 0
    g_StrThemeLight:     db "Theme:          LIGHT", 0
    g_StrThemeSystem:    db "Theme:          SYSTEM", 0
    g_StrSettingsBack:   db "Back to Menu", 0
    g_StrSettingsHelp:   db "W/S or Click to navigate  |  ENTER or Click to toggle  |  ESC to go back", 0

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

    ; UI Strings - About Screen
    g_StrAboutPrompt:    db "Press A for About", 0
    g_StrAboutTitle:     db "ABOUT SERPENTASM", 0
    g_StrAboutAuthor:    db "Developer: Muhammad Fiaz", 0
    g_StrAboutGithub:    db "Project: github.com/muhammad-fiaz/SerpentASM", 0
    g_StrAboutWebsite:   db "Website: muhammad-fiaz.github.io", 0
    g_StrAboutLicense:   db "License: MIT License", 0
    g_StrAboutCopyright: db "Copyright (c) 2026", 0
    g_StrAboutBack:      db "Press ESC or A to Return", 0

    ; Fallback error strings for diagnostic boxes
    g_ErrWinClass:       db "Failed to register window class.", 0
    g_ErrWinCreate:      db "Failed to create window.", 0
    g_ErrTitle:          db "SerpentASM Error", 0
    g_LogRegFail:        db "RegisterClassExA failed with error: ", 0
    g_LogCreateFail:     db "CreateWindowExA failed with error: ", 0
    g_LogCrlf:           db 13, 10, 0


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

    ; Configuration State
    alignb 16
    g_ConfigWrapScreen:     resd 1
    alignb 16
    g_ConfigEnableLogging:  resd 1
    alignb 16
    g_ConfigEnableSound:    resd 1
    alignb 16
    g_LogsFolderName:       resb 256
    alignb 16
    g_LogPathBuffer:        resb 512
    alignb 16
    g_ConfigBuffer:         resb 2048
    alignb 16
    g_ConfigThemeName:      resb 64
    alignb 16
    g_ConfigVersion:        resb 64
    alignb 16
    g_ConfigGameName:       resb 128
    alignb 16
    g_WindowTitleBuffer:    resb 256
    alignb 16
    g_ConfigDifficultyName: resb 64
    alignb 16
    g_MenuSelection:        resd 1
    alignb 16
    g_SettingsSelection:    resd 1  ; 0=Sound, 1=Wrap, 2=Theme, 3=Back
    alignb 16
    g_hLogoIcon:            resq 1
    alignb 16
    g_ColorBg:              resd 1
    alignb 16
    g_ColorGrid:            resd 1
    alignb 16
    g_ColorText:            resd 1
    alignb 16
    g_ColorAccent:          resd 1

    ; Mouse Input State
    alignb 16
    g_MouseX:               resd 1  ; Current mouse X position (client coords)
    alignb 16
    g_MouseY:               resd 1  ; Current mouse Y position (client coords)
    alignb 16
    g_MouseClicked:         resd 1  ; Set to 1 on WM_LBUTTONDOWN, cleared by game loop


%endif ; GLOBALS_INC
