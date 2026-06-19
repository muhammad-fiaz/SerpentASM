; =============================================================================
; File: ui.asm
; Module: Game Engine
; Project: SerpentASM
;
; Description:
;     Implements user interface rendering, text layout, and formatting.
;
; Responsibilities:
;     - C-string formatting for scoreboards (IntToString)
;     - Dynamic horizontal text centering
;     - Main menu, pause modal, and game over modal layouts
;     - Status bar HUD drawing
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

; -----------------------------------------------------------------------------
; External GDI Text Win32 APIs
; -----------------------------------------------------------------------------
extern SetTextColor
extern SetBkMode
extern TextOutA
extern GetTextExtentPoint32A
extern FrameRect

section .text

; -----------------------------------------------------------------------------
; Procedure:
;     IntToString
;
; Description:
;     Converts an unsigned 32-bit integer to a null-terminated ASCII string.
;
; Parameters:
;     RCX - Value to convert (uint32_t)
;     RDX - Output buffer pointer (char*)
;
; Returns:
;     RAX - Length of the formatted string (size_t)
;
; Clobbers:
;     RAX, RCX, RDX, R8, R9
; -----------------------------------------------------------------------------
IntToString:
    push rdi
    mov r8, rdx                 ; Keep output buffer
    mov eax, ecx                ; EAX = value
    xor r9d, r9d                ; Digit counter
    
    test eax, eax
    jnz .non_zero
    
    ; Write "0" for zero value
    mov byte [r8], '0'
    mov byte [r8 + 1], 0
    mov rax, 1
    pop rdi
    ret
    
.non_zero:
    mov ecx, 10                 ; Base 10 divisor
.loop_div:
    xor edx, edx
    div ecx                     ; RDX = remainder, RAX = quotient
    push rdx                    ; Save digit on stack
    inc r9d
    test eax, eax
    jnz .loop_div
    
    mov rdi, r8                 ; Destination pointer
    mov r8d, r9d                ; Save count for length return
.loop_write:
    pop rax
    add al, '0'                 ; Convert to ASCII
    stosb
    dec r9d
    jnz .loop_write
    
    mov byte [rdi], 0           ; Null terminator
    mov rax, r8
    pop rdi
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     UI_DrawTextCentered
;
; Description:
;     Draws an aligned, centered string horizontally on the screen backbuffer.
;
; Parameters:
;     RCX - Y coordinate of text (int)
;     RDX - Pointer to null-terminated string (const char*)
;     R8  - GDI Font Handle (HFONT)
;     R9  - Text color (COLORREF)
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX, RDX, R8, R9, R10, R11
; -----------------------------------------------------------------------------
UI_DrawTextCentered:
    push rbp
    mov rbp, rsp
    push rbx                    ; Save non-volatiles first
    push rdi
    push rsi
    
    ; Stack Frame:
    ; - Shadow space: 32 bytes
    ; - SIZE structure: 8 bytes (cx, cy) at [rsp + 32]
    ; - String length variable: 8 bytes at [rsp + 40]
    ; - Padding: 8 bytes
    ; Total allocation = 56 bytes (0x38) (16-byte aligned: 32 pushes + 56 + 8 ret = 96)
    sub rsp, 56
    
    mov rbx, rcx                ; rbx = Target Y coordinate
    mov rdi, rdx                ; rdi = String pointer
    mov rsi, r8                 ; rsi = Font handle
    mov [rsp + 48], r9d         ; Save color on stack to prevent GDI clobbers
    
    ; 1. Calculate string length
    mov rcx, rdi
    call StrLen
    mov [rsp + 40], rax         ; Save string length on stack
    
    ; 2. Configure DC text properties
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov rdx, rsi                ; Font
    call SelectObject
    mov rsi, rax                ; Save old font in rsi
    
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov edx, [rsp + 48]         ; Retrieve color from stack
    call SetTextColor
    
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov edx, TRANSPARENT
    call SetBkMode
    
    ; 3. Measure text extents to find center X
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov rdx, rdi                ; lpString
    mov r8d, [rsp + 40]         ; cch
    lea r9, [rsp + 32]          ; lpSize (SIZE is at rsp+32)
    call GetTextExtentPoint32A
    
    ; x = (WINDOW_WIDTH - size.cx) / 2
    mov eax, WINDOW_WIDTH
    sub eax, [rsp + 32]         ; size.cx is at [rsp+32]
    sar eax, 1                  ; Divide by 2
    
    ; 4. Draw string
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov edx, eax                ; X
    mov r8d, ebx                ; Y
    mov r9, rdi                 ; lpString
    mov rax, [rsp + 40]         ; Load length
    mov [rsp + 32], rax         ; length (5th arg on stack)
    call TextOutA
    
    ; 5. Restore Font
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov rdx, rsi                ; Old Font
    call SelectObject
    
    add rsp, 56                 ; Restore aligned stack frame
    pop rsi
    pop rdi
    pop rbx
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     UI_DrawMenu
;
; Description:
;     Draws the Main Menu screen overlay.
;
; Parameters:
;     None
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX, RDX, R8, R9, R10, R11
; -----------------------------------------------------------------------------
; -----------------------------------------------------------------------------
; Procedure:
;     UI_DrawLogo
;
; Description:
;     Draws the 96x96 game logo icon centered on the screen backbuffer.
; -----------------------------------------------------------------------------
UI_DrawLogo:
    push rbp
    mov rbp, rsp
    sub rsp, 80                 ; 32 (shadow) + 40 (5 stack args) + 8 (alignment) = 80 bytes
    
    mov r9, [g_hLogoIcon]       ; hIcon
    test r9, r9
    jz .logo_done
    
    mov rcx, [g_RendererState + RendererState.hdc_back] ; hdc
    mov edx, 352                ; x = (800 - 96) / 2
    mov r8d, 40                 ; y
    
    mov qword [rsp + 32], 96    ; cxWidth = 96
    mov qword [rsp + 40], 96    ; cyWidth = 96
    mov qword [rsp + 48], 0     ; istepIfAniCur = 0
    mov qword [rsp + 56], 0     ; hbrFlickerFreeDraw = NULL
    mov qword [rsp + 64], 3     ; diFlags = DI_NORMAL (3)
    call DrawIconEx
    
.logo_done:
    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     UI_DrawMenu
;
; Description:
;     Draws the Main Menu screen overlay.
; -----------------------------------------------------------------------------
UI_DrawMenu:
    push rbp
    mov rbp, rsp
    push rbx                    ; Save non-volatiles
    push rdi
    push rsi
    ; Stack alignment: 4 pushes (rbp+rbx+rdi+rsi) = 32 bytes + 8 ret = 40 bytes
    ; sub rsp must add to make total divisible by 16: 40 + 40 = 80 → 80%16 = 0 ✓
    sub rsp, 40

    call Renderer_Clear

    ; Draw Game Logo
    call UI_DrawLogo

    ; Title (Game Name loaded dynamically from config.toml)
    mov ecx, 140                ; Y
    lea rdx, [g_ConfigGameName]
    mov r8, [g_hFontTitle]
    mov r9d, COLOR_SNAKE_HEAD
    call UI_DrawTextCentered

    ; Version right below title
    lea rdi, [g_HighScoreBuffer] ; Use high score buffer as temp workspace
    mov rbx, rdi
    mov byte [rdi], 'v'
    inc rdi
    lea rsi, [g_ConfigVersion]
.copy_ver_menu:
    lodsb
    stosb
    test al, al
    jnz .copy_ver_menu

    mov ecx, 192                ; Y
    mov rdx, rbx                ; "v1.0.0"
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    call UI_DrawTextCentered

    ; 0. Start Game
    mov ecx, MENU_Y_START       ; Y = 235
    lea rdx, [g_StrMenuStart]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    cmp dword [g_MenuSelection], 0
    jne .draw_start
    mov r9d, [g_ColorAccent]
.draw_start:
    call UI_DrawTextCentered

    ; 1. Difficulty (cycles Easy/Medium/Hard inline on menu)
    mov ecx, MENU_Y_DIFF        ; Y = 280
    mov eax, [g_GameState + GameState.difficulty]
    cmp eax, DIFF_EASY
    je .menu_diff_easy
    cmp eax, DIFF_MEDIUM
    je .menu_diff_medium
    lea rdx, [g_StrHard]
    jmp .menu_diff_color
.menu_diff_easy:
    lea rdx, [g_StrEasy]
    jmp .menu_diff_color
.menu_diff_medium:
    lea rdx, [g_StrMedium]
.menu_diff_color:
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    cmp dword [g_MenuSelection], 1
    jne .draw_diff
    mov r9d, [g_ColorAccent]
.draw_diff:
    call UI_DrawTextCentered

    ; 2. Reset High Score
    mov ecx, MENU_Y_RESET       ; Y = 325
    lea rdx, [g_StrMenuResetScore]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    cmp dword [g_MenuSelection], 2
    jne .draw_reset
    mov r9d, [g_ColorAccent]
.draw_reset:
    call UI_DrawTextCentered

    ; 3. Settings
    mov ecx, MENU_Y_SETTINGS    ; Y = 370
    lea rdx, [g_StrMenuSettings]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    cmp dword [g_MenuSelection], 3
    jne .draw_settings
    mov r9d, [g_ColorAccent]
.draw_settings:
    call UI_DrawTextCentered

    ; 4. About
    mov ecx, MENU_Y_ABOUT       ; Y = 415
    lea rdx, [g_StrMenuAbout]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    cmp dword [g_MenuSelection], 4
    jne .draw_about
    mov r9d, [g_ColorAccent]
.draw_about:
    call UI_DrawTextCentered

    ; 5. Exit
    mov ecx, MENU_Y_EXIT        ; Y = 460
    lea rdx, [g_StrMenuExit]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    cmp dword [g_MenuSelection], 5
    jne .draw_exit
    mov r9d, [g_ColorAccent]
.draw_exit:
    call UI_DrawTextCentered

    ; Help Prompt at the bottom
    mov ecx, 535                ; Y
    lea rdx, [g_StrMenuHelp]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    call UI_DrawTextCentered

    add rsp, 40                 ; Match sub rsp, 40 above
    pop rsi
    pop rdi
    pop rbx
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     UI_DrawModalBox
;
; Description:
;     Draws a nice dark container overlay block in the center of the grid.
;
; Parameters:
;     None
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX, RDX, R8
; -----------------------------------------------------------------------------
UI_DrawModalBox:
    push rbp
    mov rbp, rsp
    sub rsp, 48                 ; RECT + shadow
    
    mov dword [rsp + 32 + RECT.left], 150
    mov dword [rsp + 32 + RECT.top], 160
    mov dword [rsp + 32 + RECT.right], 650
    mov dword [rsp + 32 + RECT.bottom], 440
    
    ; Fill container area with dark bg brush
    mov rcx, [g_RendererState + RendererState.hdc_back]
    lea rdx, [rsp + 32]
    mov r8, [g_hBrushBg]
    call FillRect
    
    ; Draw a border outline
    mov rcx, [g_RendererState + RendererState.hdc_back]
    lea rdx, [rsp + 32]
    mov r8, [g_hBrushGrid]
    call FrameRect
    
    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     UI_DrawPaused
;
; Description:
;     Draws the Pause Overlay screen modal.
;
; Parameters:
;     None
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX, RDX, R8, R9, R10, R11
; -----------------------------------------------------------------------------
UI_DrawPaused:
    push rbp
    mov rbp, rsp
    sub rsp, 32
    
    call UI_DrawModalBox
    
    ; Paused Title
    mov ecx, 190                ; Y
    lea rdx, [g_StrPaused]
    mov r8, [g_hFontTitle]
    mov r9d, [g_ColorAccent]
    call UI_DrawTextCentered
    
    ; Resume Prompt
    mov ecx, 270                ; Y
    lea rdx, [g_StrResumePrompt]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    call UI_DrawTextCentered
    
    ; Menu Return Prompt
    mov ecx, 330                ; Y
    lea rdx, [g_StrMenuPrompt]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    call UI_DrawTextCentered
    
    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     UI_DrawGameOver
;
; Description:
;     Draws the Game Over overlay screen modal with final score details.
;
; Parameters:
;     None
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX, RDX, R8, R9, R10, R11
; -----------------------------------------------------------------------------
UI_DrawGameOver:
    push rbp
    mov rbp, rsp
    push rbx                    ; Save non-volatiles
    push rdi
    
    ; Stack Frame:
    ; - Shadow space: 32 bytes
    ; Total = 32 bytes (keeps stack 16-byte aligned: 8 rbp + 16 pushes + 32 + 8 ret = 64)
    sub rsp, 32
    
    call UI_DrawModalBox
    
    ; Title
    mov ecx, 190                ; Y
    lea rdx, [g_StrGameOver]
    mov r8, [g_hFontTitle]
    mov r9d, COLOR_FOOD         ; Red
    call UI_DrawTextCentered
    
    ; Final score conversion
    mov ecx, [g_GameState + GameState.score]
    lea rdx, [g_ScoreBuffer]
    call IntToString
    
    ; Draw score centered
    lea rdi, [g_HighScoreBuffer] ; Use high score buffer as a temp format buffer
    mov rbx, rdi
    
    ; Copy "YOUR SCORE: " (12 bytes)
    mov dword [rdi], "YOUR"
    mov dword [rdi+4], " SCO"
    mov dword [rdi+8], "RE: "
    add rdi, 12
    
    ; Format score digit
    mov ecx, [g_GameState + GameState.score]
    mov rdx, rdi
    call IntToString
    
    mov ecx, 270                ; Y
    mov rdx, rbx                ; Full string
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorAccent]
    call UI_DrawTextCentered
    
    ; Restart Prompt
    mov ecx, 320                ; Y
    lea rdx, [g_StrRestartPrompt]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    call UI_DrawTextCentered
    
    ; Menu Return Prompt
    mov ecx, 370                ; Y
    lea rdx, [g_StrMenuPrompt]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    call UI_DrawTextCentered
    
    add rsp, 32
    pop rdi
    pop rbx
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     UI_DrawHUD
;
; Description:
;     Draws the top status dashboard containing score, high score, and difficulty.
;
; Parameters:
;     None
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX, RDX, R8, R9, R10, R11
; -----------------------------------------------------------------------------
UI_DrawHUD:
    push rbp
    mov rbp, rsp
    push rbx                    ; Push non-volatiles first
    push rdi
    push rsi                    ; Preserve rsi too (clobbered during loop copy)
    
    ; Stack space for local variables & parameters:
    ; - Shadow space: 32 bytes
    ; - SIZE structure: 8 bytes (at [rsp + 32])
    ; - Local variable for old Pen: 8 bytes (at [rsp + 40])
    ; - Local variable for old Font: 8 bytes (at [rsp + 48])
    ; - Local variable for string length: 8 bytes (at [rsp + 56])
    ; - Padding/Alignment: 8 bytes
    ; Total = 72 bytes (keeps stack 16-byte aligned: 32 pushes + 72 + 8 ret = 112)
    sub rsp, 72
    
    ; 1. Draw top divider line
    xor ecx, ecx                ; PS_SOLID
    mov edx, 1
    mov r8d, [g_ColorGrid]
    call CreatePen
    mov rbx, rax                ; rbx = hPen
    
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov rdx, rbx
    call SelectObject
    mov [rsp + 40], rax         ; Save old pen in stack slot
    
    mov rcx, [g_RendererState + RendererState.hdc_back]
    xor edx, edx                ; X = 0
    mov r8d, UI_OFFSET_Y - 1    ; Y
    xor r9d, r9d
    call MoveToEx
    
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov edx, WINDOW_WIDTH       ; X
    mov r8d, UI_OFFSET_Y - 1    ; Y
    call LineTo
    
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov rdx, [rsp + 40]         ; Retrieve old pen
    call SelectObject
    
    mov rcx, rbx
    call DeleteObject           ; Delete divider pen
    
    ; 2. Format Score: SCORE: XX
    ; Format score digit
    mov ecx, [g_GameState + GameState.score]
    lea rdx, [g_ScoreBuffer]
    call IntToString
    
    ; WriteSCORE text
    ; First set font & text attributes
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov rdx, [g_hFontNormal]
    call SelectObject
    mov [rsp + 48], rax         ; Save old font in stack slot
    
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov edx, [g_ColorText]
    call SetTextColor
    
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov edx, TRANSPARENT
    call SetBkMode
    
    ; Concat label: SCORE prefix + buffer
    lea rdi, [g_HighScoreBuffer] ; Use high score buffer as temporary format workspace again
    mov rsi, rdi
    
    ; Copy "SCORE: " (7 bytes)
    mov dword [rdi], "SCOR"
    mov word [rdi+4], "E:"
    mov byte [rdi+6], " "
    add rdi, 7
    
    ; Copy digits
    lea rsi, [g_ScoreBuffer]
.copy_score_loop:
    lodsb
    stosb
    test al, al
    jnz .copy_score_loop
    
    ; Get length of "SCORE: XX"
    lea rcx, [g_HighScoreBuffer]
    call StrLen
    mov r11, rax
    
    ; Draw SCORE: XX
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov edx, 20                 ; X
    mov r8d, 10                 ; Y
    lea r9, [g_HighScoreBuffer] ; String
    mov [rsp + 32], r11         ; Length
    call TextOutA
    
    ; 3. Format High Score: HIGH: XX
    mov ecx, [g_GameState + GameState.high_score]
    lea rdx, [g_ScoreBuffer]
    call IntToString
    
    lea rdi, [g_HighScoreBuffer]
    mov rsi, rdi
    
    ; Copy "HIGH: " (6 bytes)
    mov dword [rdi], "HIGH"
    mov word [rdi+4], ": "
    add rdi, 6
    
    lea rsi, [g_ScoreBuffer]
.copy_high_loop:
    lodsb
    stosb
    test al, al
    jnz .copy_high_loop
    
    lea rcx, [g_HighScoreBuffer]
    call StrLen
    mov r11, rax
    
    ; Draw HIGH: XX at top right (X = 640)
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov edx, 660                ; X
    mov r8d, 10                 ; Y
    lea r9, [g_HighScoreBuffer] ; String
    mov [rsp + 32], r11         ; Length
    call TextOutA
    
    ; 4. Draw Current Difficulty centered
    mov eax, [g_GameState + GameState.difficulty]
    cmp eax, DIFF_EASY
    je .hud_easy
    cmp eax, DIFF_MEDIUM
    je .hud_medium
    lea rbx, [g_StrHard]
    jmp .hud_draw_diff
.hud_easy:
    lea rbx, [g_StrEasy]
    jmp .hud_draw_diff
.hud_medium:
    lea rbx, [g_StrMedium]
.hud_draw_diff:
    mov rcx, rbx
    call StrLen
    mov [rsp + 56], rax         ; Save string length
    
    ; Centering calculation
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov rdx, rbx                ; lpString
    mov r8d, eax                ; cch
    lea r9, [rsp + 32]          ; lpSize
    call GetTextExtentPoint32A
    
    mov eax, WINDOW_WIDTH
    sub eax, [rsp + 32]         ; size.cx
    sar eax, 1
    
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov edx, eax                ; Centered X
    mov r8d, 10                 ; Y
    mov r9, rbx                 ; lpString
    mov rax, [rsp + 56]         ; Retrieve string length
    mov [rsp + 32], rax         ; Length
    call TextOutA
    
    ; Restore original font
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov rdx, [rsp + 48]         ; Retrieve old font
    call SelectObject
    
    add rsp, 72                 ; Restore aligned stack frame
    pop rsi
    pop rdi
    pop rbx
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     UI_DrawAbout
;
; Description:
;     Renders the About Screen containing developer information and license.
;
; Parameters:
;     None
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX, RDX, R8, R9, R10, R11
; -----------------------------------------------------------------------------
UI_DrawAbout:
    push rbp
    mov rbp, rsp
    push rbx                    ; Save non-volatiles
    push rdi
    push rsi
    ; Stack alignment: 4 pushes (rbp+rbx+rdi+rsi) = 32 bytes + 8 ret = 40 bytes
    ; sub rsp must add to make total divisible by 16: 40 + 40 = 80 → 80%16 = 0 ✓
    sub rsp, 40
    
    call Renderer_Clear
    
    ; About Screen Title
    mov ecx, 110                ; Y
    lea rdx, [g_StrAboutTitle]
    mov r8, [g_hFontTitle]
    mov r9d, [g_ColorAccent]
    call UI_DrawTextCentered
    
    ; Format Version: Version: [g_ConfigVersion]
    lea rdi, [g_HighScoreBuffer] ; Use high score buffer as temporary format workspace
    mov rbx, rdi
    
    ; Copy "Version: " (9 bytes)
    mov dword [rdi], "Vers"
    mov dword [rdi+4], "ion:"
    mov byte [rdi+8], " "
    add rdi, 9
    
    ; Copy version string
    lea rsi, [g_ConfigVersion]
.copy_ver:
    lodsb
    stosb
    test al, al
    jnz .copy_ver
    
    ; Draw Version
    mov ecx, 160                ; Y
    mov rdx, rbx                ; Formatted string
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    call UI_DrawTextCentered
    
    ; Developer Name
    mov ecx, 210                ; Y
    lea rdx, [g_StrAboutAuthor]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    call UI_DrawTextCentered
    
    ; GitHub Project URL
    mov ecx, 260                ; Y
    lea rdx, [g_StrAboutGithub]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    call UI_DrawTextCentered
    
    ; Website URL
    mov ecx, 310                ; Y
    lea rdx, [g_StrAboutWebsite]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    call UI_DrawTextCentered
    
    ; License details
    mov ecx, 360                ; Y
    lea rdx, [g_StrAboutLicense]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    call UI_DrawTextCentered
    
    ; Copyright details
    mov ecx, 410                ; Y
    lea rdx, [g_StrAboutCopyright]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    call UI_DrawTextCentered
    
    ; Exit instructions
    mov ecx, 480                ; Y
    lea rdx, [g_StrAboutBack]
    mov r8, [g_hFontNormal]
    mov r9d, COLOR_SNAKE_HEAD
    call UI_DrawTextCentered
    
    add rsp, 40                 ; Match sub rsp, 40 above
    pop rsi
    pop rdi
    pop rbx
    pop rbp
    ret

; =============================================================================
; Procedure:
;     UI_DrawSettings
;
; Description:
;     Renders the full-screen Settings overlay. Shows current state of:
;       Row 0 - Sound       (ON / OFF  from g_ConfigEnableSound)
;       Row 1 - Wrap Screen (ON / OFF  from g_ConfigWrapScreen)
;       Row 2 - Theme       (DARK / LIGHT / SYSTEM from g_ConfigThemeName)
;       Row 3 - Back to Menu
;     The selected row is drawn with g_ColorAccent; others with g_ColorText.
;
; Stack alignment:
;     push rbp+rbx+rdi+rsi = 32  |  sub rsp, 40  |  ret = 8  |  Total = 80
;     80 % 16 = 0  ✓
; =============================================================================
UI_DrawSettings:
    push rbp
    mov rbp, rsp
    push rbx
    push rdi
    push rsi
    sub rsp, 40

    call Renderer_Clear

    ; ---- Title ---------------------------------------------------------------
    mov ecx, 110
    lea rdx, [g_StrSettingsTitle]
    mov r8, [g_hFontTitle]
    mov r9d, [g_ColorAccent]
    call UI_DrawTextCentered

    ; =========================================================================
    ; Row 0 - Sound  (g_ConfigEnableSound: 0=off, 1=on)
    ; =========================================================================
    mov ecx, SETT_Y_SOUND       ; Y = 200
    cmp dword [g_ConfigEnableSound], 0
    je .sett_sound_off
    lea rdx, [g_StrSoundOn]
    jmp .sett_sound_color
.sett_sound_off:
    lea rdx, [g_StrSoundOff]
.sett_sound_color:
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    cmp dword [g_SettingsSelection], 0
    jne .draw_sett_sound
    mov r9d, [g_ColorAccent]
.draw_sett_sound:
    call UI_DrawTextCentered

    ; =========================================================================
    ; Row 1 - Wrap Screen  (g_ConfigWrapScreen: 0=off, 1=on)
    ; =========================================================================
    mov ecx, SETT_Y_WRAP        ; Y = 255
    cmp dword [g_ConfigWrapScreen], 0
    je .sett_wrap_off
    lea rdx, [g_StrWrapOn]
    jmp .sett_wrap_color
.sett_wrap_off:
    lea rdx, [g_StrWrapOff]
.sett_wrap_color:
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    cmp dword [g_SettingsSelection], 1
    jne .draw_sett_wrap
    mov r9d, [g_ColorAccent]
.draw_sett_wrap:
    call UI_DrawTextCentered

    ; =========================================================================
    ; Row 2 - Theme  (check first byte of g_ConfigThemeName)
    ; 'd'=dark, 'l'=light, anything else=system/auto
    ; =========================================================================
    mov ecx, SETT_Y_THEME       ; Y = 310
    movzx eax, byte [g_ConfigThemeName]
    cmp al, 'l'
    je .sett_theme_light
    cmp al, 'd'
    je .sett_theme_dark
    lea rdx, [g_StrThemeSystem] ; default: system/auto
    jmp .sett_theme_color
.sett_theme_dark:
    lea rdx, [g_StrThemeDark]
    jmp .sett_theme_color
.sett_theme_light:
    lea rdx, [g_StrThemeLight]
.sett_theme_color:
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    cmp dword [g_SettingsSelection], 2
    jne .draw_sett_theme
    mov r9d, [g_ColorAccent]
.draw_sett_theme:
    call UI_DrawTextCentered

    ; =========================================================================
    ; Row 3 - Back to Menu
    ; =========================================================================
    mov ecx, SETT_Y_BACK        ; Y = 395
    lea rdx, [g_StrSettingsBack]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    cmp dword [g_SettingsSelection], 3
    jne .draw_sett_back
    mov r9d, [g_ColorAccent]
.draw_sett_back:
    call UI_DrawTextCentered

    ; ---- Help text at bottom ------------------------------------------------
    mov ecx, 530
    lea rdx, [g_StrSettingsHelp]
    mov r8, [g_hFontNormal]
    mov r9d, [g_ColorText]
    call UI_DrawTextCentered

    add rsp, 40
    pop rsi
    pop rdi
    pop rbx
    pop rbp
    ret

