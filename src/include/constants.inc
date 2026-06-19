; =============================================================================
; File: constants.inc
; Module: Global Definitions
; Project: SerpentASM
;
; Description:
;     Centralizes all constants for the Win32 API and the game logic.
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

%ifndef CONSTANTS_INC
%define CONSTANTS_INC

; -----------------------------------------------------------------------------
; Win32 Window Styles & Settings
; -----------------------------------------------------------------------------
CS_VREDRAW          equ 0x0001
CS_HREDRAW          equ 0x0002
CS_OWNDC            equ 0x0020

WS_OVERLAPPED       equ 0x00000000
WS_CAPTION          equ 0x00C00000
WS_SYSMENU          equ 0x00080000
WS_THICKFRAME       equ 0x00040000
WS_MINIMIZEBOX      equ 0x00020000
WS_MAXIMIZEBOX      equ 0x00010000

; WS_OVERLAPPEDWINDOW = WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU | WS_THICKFRAME | WS_MINIMIZEBOX | WS_MAXIMIZEBOX
WS_OVERLAPPEDWINDOW equ 0x00CF0000
WS_VISIBLE          equ 0x10000000

SW_SHOWDEFAULT      equ 10

; -----------------------------------------------------------------------------
; Win32 Messages
; -----------------------------------------------------------------------------
WM_DESTROY          equ 0x0002
WM_CLOSE            equ 0x0010
WM_PAINT            equ 0x000F
WM_KEYDOWN          equ 0x0100
WM_KEYUP            equ 0x0101
WM_SIZE             equ 0x0005
WM_MOUSEMOVE        equ 0x0200      ; Mouse moved over client area
WM_LBUTTONDOWN      equ 0x0201      ; Left mouse button pressed

; -----------------------------------------------------------------------------
; Menu Item Y-coordinate centres (must match ui.asm UI_DrawMenu values)
; Hit zone = [MENU_Y_n - MENU_HIT_HALF, MENU_Y_n + MENU_HIT_HALF]
; -----------------------------------------------------------------------------
MENU_HIT_HALF       equ 18          ; ±18 px hit radius per item
MENU_Y_START        equ 235         ; "Start Game"
MENU_Y_DIFF         equ 280         ; "Difficulty"
MENU_Y_RESET        equ 325         ; "Reset High Score"
MENU_Y_SETTINGS     equ 370         ; "Settings"
MENU_Y_ABOUT        equ 415         ; "About"
MENU_Y_EXIT         equ 460         ; "Exit"
MENU_MAX_ITEM       equ 5           ; Highest valid menu index (0..5)

; Settings screen item Y-centres (must match ui.asm UI_DrawSettings)
SETT_HIT_HALF       equ 18
SETT_Y_SOUND        equ 200         ; Sound ON/OFF
SETT_Y_WRAP         equ 255         ; Wrap Screen ON/OFF
SETT_Y_THEME        equ 310         ; Theme (dark/light/system)
SETT_Y_BACK         equ 395         ; Back to Menu

; -----------------------------------------------------------------------------
; Win32 Virtual Keys
; -----------------------------------------------------------------------------
VK_BACK             equ 0x08
VK_TAB              equ 0x09
VK_RETURN           equ 0x0D
VK_ESCAPE           equ 0x1B
VK_SPACE            equ 0x20
VK_LEFT             equ 0x25
VK_UP               equ 0x26
VK_RIGHT            equ 0x27
VK_DOWN             equ 0x28

VK_W                equ 0x57
VK_A                equ 0x41
VK_S                equ 0x53
VK_D                equ 0x44

; -----------------------------------------------------------------------------
; Win32 GDI & Rendering
; -----------------------------------------------------------------------------
SRCCOPY             equ 0x00CC0020
TRANSPARENT         equ 1
OPAQUE              equ 2

COLOR_WINDOW        equ 5
COLOR_BTNFACE       equ 15

; Default font height
FONT_HEIGHT_TITLE   equ 32
FONT_HEIGHT_NORMAL  equ 20

; -----------------------------------------------------------------------------
; Game Playfield Configurations
; -----------------------------------------------------------------------------
GRID_COLS           equ 40
GRID_ROWS           equ 30
CELL_SIZE           equ 20

UI_OFFSET_Y         equ 40  ; Space at top for scoreboard
WINDOW_WIDTH        equ 800 ; GRID_COLS * CELL_SIZE
WINDOW_HEIGHT       equ 640 ; (GRID_ROWS * CELL_SIZE) + UI_OFFSET_Y

MAX_SNAKE_LENGTH    equ 1024

; -----------------------------------------------------------------------------
; Game States
; -----------------------------------------------------------------------------
STATE_MENU          equ 0
STATE_PLAYING       equ 1
STATE_PAUSED        equ 2
STATE_GAME_OVER     equ 3
STATE_ABOUT         equ 4
STATE_SETTINGS      equ 5

; -----------------------------------------------------------------------------
; Snake Directions
; -----------------------------------------------------------------------------
DIR_UP              equ 0
DIR_RIGHT           equ 1
DIR_DOWN            equ 2
DIR_LEFT            equ 3

; -----------------------------------------------------------------------------
; Difficulty Levels
; -----------------------------------------------------------------------------
DIFF_EASY           equ 0
DIFF_MEDIUM         equ 1
DIFF_HARD           equ 2

; -----------------------------------------------------------------------------
; Beautiful Color Palette (Format: 0x00BBGGRR)
; -----------------------------------------------------------------------------
COLOR_BG            equ 0x00121212  ; Dark Slate (almost black)
COLOR_GRID          equ 0x001C1C1C  ; Dark grey divider lines
COLOR_SNAKE_HEAD    equ 0x0033CC33  ; Bright neon green
COLOR_SNAKE_BODY    equ 0x00228822  ; Forest green
COLOR_FOOD          equ 0x004444FF  ; Bright coral red
COLOR_TEXT          equ 0x00EEEEEE  ; Soft light grey for text
COLOR_ACCENT        equ 0x0000C8FF  ; Electric Cyan / gold highlighter

%endif ; CONSTANTS_INC
