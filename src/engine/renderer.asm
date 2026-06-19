; =============================================================================
; File: renderer.asm
; Module: Game Engine
; Project: SerpentASM
;
; Description:
;     Handles GDI double-buffered rendering, brush caching, and cell drawing.
;
; Responsibilities:
;     - Backbuffer creation and synchronization
;     - Grid rendering
;     - Colored cell rasterization with cell margin spacing
;     - Font creation and resource cleanup
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

; -----------------------------------------------------------------------------
; External GDI Win32 API Functions
; -----------------------------------------------------------------------------
extern GetDC
extern ReleaseDC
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

section .text

; -----------------------------------------------------------------------------
; Procedure:
;     Renderer_Init
;
; Description:
;     Creates the compatible DC/Bitmap backbuffer and caches GDI pens/brushes.
;
; Parameters:
;     RCX - Window Handle (HWND)
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX, RDX, R8, R9, R10, R11
; -----------------------------------------------------------------------------
section .data
    g_ErrGetDC:      db "Renderer_Init: GetDC returned NULL.", 0
    g_ErrCreateDC:   db "Renderer_Init: CreateCompatibleDC failed.", 0
    g_ErrCreateBmp:  db "Renderer_Init: CreateCompatibleBitmap failed.", 0
    g_ErrSelect:     db "Renderer_Init: SelectObject failed.", 0
    g_ErrOnPaint:    db "Renderer_OnPaint: BitBlt failed.", 0

section .text

Renderer_Init:
    push rbp
    mov rbp, rsp
    push rbx                    ; Save non-volatile register
    
    ; 14-parameter stack space for CreateFontA (112 bytes) + 8 bytes local window HDC slot
    ; Total = 120 bytes (keeps stack 16-byte aligned: 8 rbp + 8 rbx + 120 = 136 bytes = 16N - 144)
    sub rsp, 120
    
    mov rbx, rcx                ; rbx = HWND
    
    lea rcx, [g_LogBeforeGetDC]
    call File_Log
    
    ; Get window Device Context (HDC)
    mov rcx, rbx                ; Explicitly pass HWND
    call GetDC
    test rax, rax
    jz .err_getdc
    mov [rsp + 112], rax        ; Store window HDC in local stack variable
    
    lea rcx, [g_LogGetDC]
    call File_Log
    
    ; Save width and height in renderer state
    mov dword [g_RendererState + RendererState.width], WINDOW_WIDTH
    mov dword [g_RendererState + RendererState.height], WINDOW_HEIGHT
    
    ; Create compatible Memory DC
    mov rcx, [rsp + 112]        ; Retrieve window HDC
    call CreateCompatibleDC
    test rax, rax
    jz .err_createdc
    mov [g_RendererState + RendererState.hdc_back], rax
    
    lea rcx, [g_LogCompDC]
    call File_Log
    
    ; Create compatible Bitmap
    mov rcx, [rsp + 112]        ; Retrieve window HDC
    mov edx, WINDOW_WIDTH
    mov r8d, WINDOW_HEIGHT
    call CreateCompatibleBitmap
    test rax, rax
    jz .err_createbmp
    mov [g_RendererState + RendererState.hbitmap_back], rax
    
    lea rcx, [g_LogCompBmp]
    call File_Log
    
    ; Select Bitmap into Memory DC
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov rdx, [g_RendererState + RendererState.hbitmap_back]
    call SelectObject
    cmp rax, 0
    je .err_selectobject
    cmp rax, -1                 ; HGDI_ERROR
    je .err_selectobject
    mov [g_RendererState + RendererState.hbitmap_old], rax
    
    lea rcx, [g_LogSelObj]
    call File_Log
    
    ; Release Window DC
    mov rcx, rbx                ; HWND
    mov rdx, [rsp + 112]        ; Retrieve window HDC
    call ReleaseDC
    
    ; Create Solid Brushes
    mov ecx, [g_ColorBg]
    call CreateSolidBrush
    mov [g_hBrushBg], rax
    
    mov ecx, [g_ColorGrid]
    call CreateSolidBrush
    mov [g_hBrushGrid], rax
    
    mov ecx, COLOR_SNAKE_HEAD
    call CreateSolidBrush
    mov [g_hBrushSnakeHead], rax
    
    mov ecx, COLOR_SNAKE_BODY
    call CreateSolidBrush
    mov [g_hBrushSnakeBody], rax
    
    mov ecx, COLOR_FOOD
    call CreateSolidBrush
    mov [g_hBrushFood], rax
    
    lea rcx, [g_LogBrush]
    call File_Log
    
    ; Correct stack args mapping for CreateFontA:
    ; 1st: height (RCX) = 20
    ; 2nd: width (RDX) = 0
    ; 3rd: escapement (R8) = 0
    ; 4th: orientation (R9) = 0
    ; 5th: weight = 400 (FW_NORMAL) -> [rsp + 32]
    ; 6th: italic = 0               -> [rsp + 40]
    ; 7th: underline = 0            -> [rsp + 48]
    ; 8th: strikeout = 0            -> [rsp + 56]
    ; 9th: charset = 0              -> [rsp + 64]
    ; 10th: outprecision = 0        -> [rsp + 72]
    ; 11th: clipprecision = 0       -> [rsp + 80]
    ; 12th: quality = 0             -> [rsp + 88]
    ; 13th: pitchandfamily = 0      -> [rsp + 96]
    ; 14th: facename = g_FontName   -> [rsp + 104]
    mov ecx, FONT_HEIGHT_NORMAL ; nHeight
    xor edx, edx                ; nWidth
    xor r8d, r8d                ; nEscapement
    xor r9d, r9d                ; nOrientation
    mov qword [rsp + 32], 400   ; fnWeight
    mov qword [rsp + 40], 0     ; fdwItalic
    mov qword [rsp + 48], 0     ; fdwUnderline
    mov qword [rsp + 56], 0     ; fdwStrikeOut
    mov qword [rsp + 64], 0     ; fdwCharSet
    mov qword [rsp + 72], 0     ; fdwOutputPrecision
    mov qword [rsp + 80], 0     ; fdwClipPrecision
    mov qword [rsp + 88], 5     ; fdwQuality (CLEARTYPE_QUALITY = 5)
    mov qword [rsp + 96], 0     ; fdwPitchAndFamily
    lea rax, [g_FontName]
    mov [rsp + 104], rax        ; lpszFace
    call CreateFontA
    mov [g_hFontNormal], rax
    
    lea rcx, [g_LogFontNorm]
    call File_Log
    
    ; Create Title Font (Segoe UI, Height 32, Bold)
    mov ecx, FONT_HEIGHT_TITLE  ; nHeight
    xor edx, edx
    xor r8d, r8d
    xor r9d, r9d
    mov qword [rsp + 32], 700   ; fnWeight (FW_BOLD)
    mov qword [rsp + 40], 0
    mov qword [rsp + 48], 0
    mov qword [rsp + 56], 0
    mov qword [rsp + 64], 0
    mov qword [rsp + 72], 0
    mov qword [rsp + 80], 0
    mov qword [rsp + 88], 5
    mov qword [rsp + 96], 0
    lea rax, [g_FontName]
    mov [rsp + 104], rax
    call CreateFontA
    mov [g_hFontTitle], rax
    
    lea rcx, [g_LogFontTitle]
    call File_Log
    
    add rsp, 120
    pop rbx
    pop rbp
    ret

.err_getdc:
    lea rcx, [g_ErrGetDC]
    jmp Show_GDI_Error

.err_createdc:
    lea rcx, [g_ErrCreateDC]
    jmp Show_GDI_Error

.err_createbmp:
    lea rcx, [g_ErrCreateBmp]
    jmp Show_GDI_Error

.err_selectobject:
    lea rcx, [g_ErrSelect]
    jmp Show_GDI_Error

; -----------------------------------------------------------------------------
; Procedure:
;     Renderer_RebuildThemeBrushes
;
; Description:
;     Deletes the background and grid GDI brushes then recreates them from the
;     current g_ColorBg / g_ColorGrid color globals. Call this after
;     Theme_Init to apply a runtime theme change without restarting.
;
; Parameters:
;     None
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX
; -----------------------------------------------------------------------------
Renderer_RebuildThemeBrushes:
    push rbp
    mov rbp, rsp
    sub rsp, 32                 ; Shadow space (1 push = 8, +32 = 40+8 ret=48, 48%16=0 ✓)

    ; Delete old background brush (if non-null)
    mov rcx, [g_hBrushBg]
    test rcx, rcx
    jz .rebuild_grid
    call DeleteObject
    mov qword [g_hBrushBg], 0

.rebuild_grid:
    ; Delete old grid brush
    mov rcx, [g_hBrushGrid]
    test rcx, rcx
    jz .create_new
    call DeleteObject
    mov qword [g_hBrushGrid], 0

.create_new:
    ; Create fresh brushes from current color globals
    mov ecx, [g_ColorBg]
    call CreateSolidBrush
    mov [g_hBrushBg], rax

    mov ecx, [g_ColorGrid]
    call CreateSolidBrush
    mov [g_hBrushGrid], rax

    mov rsp, rbp
    pop rbp
    ret


; -----------------------------------------------------------------------------
; Procedure:
;     Renderer_Clear
;
; Description:
;     Clears the entire backbuffer using the background brush.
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
Renderer_Clear:
    push rbp
    mov rbp, rsp
    sub rsp, 48                 ; RECT (16 bytes) + shadow space
    
    mov dword [rsp + 32 + RECT.left], 0
    mov dword [rsp + 32 + RECT.top], 0
    mov dword [rsp + 32 + RECT.right], WINDOW_WIDTH
    mov dword [rsp + 32 + RECT.bottom], WINDOW_HEIGHT
    
    mov rcx, [g_RendererState + RendererState.hdc_back]
    lea rdx, [rsp + 32]         ; lpRect
    mov r8, [g_hBrushBg]        ; hBrush
    call FillRect
    
    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Renderer_DrawGrid
;
; Description:
;     Draws subtle grid lines partitioning cells on the screen.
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
Renderer_DrawGrid:
    push rbp
    mov rbp, rsp
    push rbx                    ; Save non-volatiles at start to keep alignment
    push rsi
    push r12
    sub rsp, 40                 ; Shadow space + padding (keeps stack aligned to 16N)
    
    ; Create pen for grid
    xor ecx, ecx                ; PS_SOLID (0)
    mov edx, 1                  ; width
    mov r8d, [g_ColorGrid]      ; color
    call CreatePen
    mov rbx, rax                ; rbx = hPenGrid
    
    ; Select Pen into Memory DC
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov rdx, rbx
    call SelectObject
    mov rsi, rax                ; rsi = hPenOld
    
    ; 1. Draw Vertical Lines
    xor r12d, r12d              ; Column counter (0 to GRID_COLS)
.vert_loop:
    cmp r12d, GRID_COLS
    jg .vert_done
    
    ; x_pixel = r12d * CELL_SIZE
    mov eax, r12d
    imul eax, CELL_SIZE
    
    ; MoveToEx(hdc_back, x_pixel, UI_OFFSET_Y, NULL)
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov edx, eax                ; X
    mov r8d, UI_OFFSET_Y        ; Y
    xor r9d, r9d                ; NULL
    call MoveToEx
    
    ; Calculate X again (MoveToEx clobber safety)
    mov eax, r12d
    imul eax, CELL_SIZE
    
    ; LineTo(hdc_back, x_pixel, WINDOW_HEIGHT)
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov edx, eax                ; X
    mov r8d, WINDOW_HEIGHT      ; Y
    call LineTo
    
    inc r12d
    jmp .vert_loop
    
.vert_done:
    ; 2. Draw Horizontal Lines
    xor r12d, r12d              ; Row counter (0 to GRID_ROWS)
.horiz_loop:
    cmp r12d, GRID_ROWS
    jg .horiz_done
    
    ; y_pixel = UI_OFFSET_Y + r12d * CELL_SIZE
    mov eax, r12d
    imul eax, CELL_SIZE
    add eax, UI_OFFSET_Y
    
    ; MoveToEx(hdc_back, 0, y_pixel, NULL)
    mov rcx, [g_RendererState + RendererState.hdc_back]
    xor edx, edx                ; X = 0
    mov r8d, eax                ; Y
    xor r9d, r9d                ; NULL
    call MoveToEx
    
    ; Recalculate Y
    mov eax, r12d
    imul eax, CELL_SIZE
    add eax, UI_OFFSET_Y
    
    ; LineTo(hdc_back, WINDOW_WIDTH, y_pixel)
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov edx, WINDOW_WIDTH       ; X
    mov r8d, eax                ; Y
    call LineTo
    
    inc r12d
    jmp .horiz_loop
    
.horiz_done:
    ; Restore original Pen
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov rdx, rsi
    call SelectObject
    
    ; Delete grid Pen
    mov rcx, rbx
    call DeleteObject
    
    add rsp, 40
    pop r12
    pop rsi
    pop rbx
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Renderer_DrawCell
;
; Description:
;     Draws a filled cell at grid (x, y) with 1px border margins.
;
; Parameters:
;     RCX - Grid column index (0 to GRID_COLS - 1)
;     RDX - Grid row index (0 to GRID_ROWS - 1)
;     R8  - GDI Brush Handle
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX, RDX, R8
; -----------------------------------------------------------------------------
Renderer_DrawCell:
    push rbp
    mov rbp, rsp
    sub rsp, 48                 ; RECT + shadow space
    
    ; Save brush parameter
    mov r9, r8
    
    ; X Pixel: left = X * CELL_SIZE + 1; right = left + CELL_SIZE - 2
    mov rax, rcx
    imul eax, CELL_SIZE
    inc eax                     ; left
    mov [rsp + 32 + RECT.left], eax
    add eax, CELL_SIZE
    sub eax, 2                  ; right
    mov [rsp + 32 + RECT.right], eax
    
    ; Y Pixel: top = UI_OFFSET_Y + Y * CELL_SIZE + 1; bottom = top + CELL_SIZE - 2
    mov rax, rdx
    imul eax, CELL_SIZE
    add eax, UI_OFFSET_Y
    inc eax                     ; top
    mov [rsp + 32 + RECT.top], eax
    add eax, CELL_SIZE
    sub eax, 2                  ; bottom
    mov [rsp + 32 + RECT.bottom], eax
    
    ; Draw
    mov rcx, [g_RendererState + RendererState.hdc_back]
    lea rdx, [rsp + 32]         ; lpRect
    mov r8, r9                  ; hBrush
    call FillRect
    
    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Renderer_OnPaint
;
; Description:
;     Transfers the backbuffer contents to the screen window on repaints.
;
; Parameters:
;     None
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX, RDX, R8, R9
; -----------------------------------------------------------------------------
Renderer_OnPaint:
    push rbp
    mov rbp, rsp
    push rbx                    ; Save non-volatiles
    push rsi
    
    ; Check if backbuffer is initialized (handles early paint messages before Renderer_Init)
    mov rax, [g_RendererState + RendererState.hdc_back]
    test rax, rax
    jz .early_done
    
    ; BitBlt has 9 arguments -> 72 stack space + 8 padding = 80 bytes
    ; 80 + 16 (for rbx/rsi) + 8 (rbp) + 8 (ret) = 112 bytes (aligned)
    sub rsp, 80
    
    mov rbx, rcx                ; rbx = input HDC
    
    test rbx, rbx
    jnz .use_input_hdc
    
    ; If input HDC is NULL (0), acquire window DC
    mov rcx, [g_WindowState + WindowState.hwnd]
    call GetDC
    mov rbx, rax                ; rbx = Window HDC
    mov rsi, 1                  ; rsi = 1 (flag to release DC)
    jmp .perform_blit
    
.use_input_hdc:
    xor rsi, rsi                ; rsi = 0 (flag NOT to release DC)
    
.perform_blit:
    ; Set BitBlt arguments 5-9 on stack
    mov qword [rsp + 32], WINDOW_HEIGHT ; cy (height)
    mov rax, [g_RendererState + RendererState.hdc_back]
    mov [rsp + 40], rax         ; hdcSrc
    mov qword [rsp + 48], 0     ; x1 (src x)
    mov qword [rsp + 56], 0     ; y1 (src y)
    mov qword [rsp + 64], SRCCOPY ; dwRop (0x00CC0020)
    
    ; Set BitBlt register parameters 1-4
    mov rcx, rbx                ; hdcDest
    xor edx, edx                ; xDest
    xor r8d, r8d                ; yDest
    mov r9d, WINDOW_WIDTH       ; cx (width)
    
    call BitBlt
    test eax, eax
    jz .err_bitblt
    
    ; Release DC if we acquired it
    test rsi, rsi
    jz .done
    
    mov rcx, [g_WindowState + WindowState.hwnd]
    mov rdx, rbx                ; Window HDC
    call ReleaseDC
    
.done:
    add rsp, 80
.early_done:
    pop rsi
    pop rbx
    pop rbp
    ret

.err_bitblt:
    lea rcx, [g_ErrOnPaint]
    jmp Show_GDI_Error

; -----------------------------------------------------------------------------
; Procedure:
;     Renderer_Shutdown
;
; Description:
;     Frees backbuffer bitmap, DC, fonts, and cached solid brushes.
;
; Parameters:
;     None
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX, RDX
; -----------------------------------------------------------------------------
Renderer_Shutdown:
    push rbp
    mov rbp, rsp
    sub rsp, 32                 ; Shadow space
    
    ; Restore original bitmap in backbuffer DC
    mov rcx, [g_RendererState + RendererState.hdc_back]
    mov rdx, [g_RendererState + RendererState.hbitmap_old]
    call SelectObject
    
    ; Delete Bitmap and DC
    mov rcx, [g_RendererState + RendererState.hbitmap_back]
    call DeleteObject
    
    mov rcx, [g_RendererState + RendererState.hdc_back]
    call DeleteDC
    
    ; Delete Fonts
    mov rcx, [g_hFontTitle]
    call DeleteObject
    mov rcx, [g_hFontNormal]
    call DeleteObject
    
    ; Delete Brushes
    mov rcx, [g_hBrushBg]
    call DeleteObject
    mov rcx, [g_hBrushGrid]
    call DeleteObject
    mov rcx, [g_hBrushSnakeHead]
    call DeleteObject
    mov rcx, [g_hBrushSnakeBody]
    call DeleteObject
    mov rcx, [g_hBrushFood]
    call DeleteObject
    
    mov rsp, rbp
    pop rbp
    ret

Show_GDI_Error:
    sub rsp, 32
    mov rdx, rcx                ; lpText
    xor rcx, rcx                ; hWnd = NULL
    lea r8, [g_ErrTitle]        ; lpCaption
    mov r9d, 0x00000010         ; uType = MB_ICONERROR | MB_OK
    call MessageBoxA
    add rsp, 32
    mov ecx, 1
    call ExitProcess
