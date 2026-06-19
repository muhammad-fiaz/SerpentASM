; =============================================================================
; File: window.asm
; Module: Game Engine
; Project: SerpentASM
;
; Description:
;     Wraps the Win32 window creation, message pump, and event handling.
;
; Responsibilities:
;     - Window class registration (RegisterClassExA)
;     - Window creation (CreateWindowExA) with custom rect adjustment
;     - Non-blocking message pump (PeekMessageA)
;     - WndProc message router (keyboard events, paint validation, exit)
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

; -----------------------------------------------------------------------------
; External Win32 API Functions
; -----------------------------------------------------------------------------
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
extern GetStdHandle
extern WriteConsoleA
extern ExitProcess
extern MessageBoxA
extern DwmSetWindowAttribute

section .text

; -----------------------------------------------------------------------------
; Procedure:
;     Window_Create
;
; Description:
;     Registers the window class and instantiates the main application window.
;
; Parameters:
;     None
;
; Returns:
;     RAX - Window Handle (HWND) on success, 0 on failure.
;
; Clobbers:
;     RAX, RCX, RDX, R8, R9, R10, R11 (Standard Win64 caller-clobbered)
; -----------------------------------------------------------------------------
Window_Create:
    push rbp
    mov rbp, rsp
    
    ; Stack Frame allocation:
    ; - WNDCLASSEXA: 80 bytes
    ; - RECT: 16 bytes
    ; - Shadow space: 32 bytes
    ; - Alignment: 16 bytes
    ; Total = 144 bytes (0x90) (16-byte aligned after push rbp)
    sub rsp, 144
    
    ; Layout mapping:
    ; [rsp + 32]  : RECT (16 bytes)
    ; [rsp + 48]  : WNDCLASSEXA (80 bytes)
    ; [rsp + 128] : Padding (16 bytes)
    
    lea rcx, [g_LogW1]
    call File_Log
    
    ; 1. Register Window Class
    mov dword [rsp + 48 + WNDCLASSEXA.cbSize], 80
    mov dword [rsp + 48 + WNDCLASSEXA.style], CS_HREDRAW | CS_VREDRAW
    lea rax, [WndProc]
    mov [rsp + 48 + WNDCLASSEXA.lpfnWndProc], rax
    mov dword [rsp + 48 + WNDCLASSEXA.cbClsExtra], 0
    mov dword [rsp + 48 + WNDCLASSEXA.cbWndExtra], 0
    mov rax, [g_WindowState + WindowState.hinstance]
    mov [rsp + 48 + WNDCLASSEXA.hInstance], rax
    
    ; Load Custom Application Icon (resource ID 1)
    mov rcx, [g_WindowState + WindowState.hinstance]
    mov rdx, 1                  ; IDI_ICON = 1
    call LoadIconA
    test rax, rax
    jnz .icon_loaded
    
    ; Fallback: Load OEM Application Icon
    xor rcx, rcx                ; NULL for default
    mov rdx, 32512              ; IDI_APPLICATION
    call LoadIconA
    
.icon_loaded:
    mov [rsp + 48 + WNDCLASSEXA.hIcon], rax
    mov [rsp + 48 + WNDCLASSEXA.hIconSm], rax
    
    ; Load OEM Arrow Cursor
    xor rcx, rcx
    mov rdx, 32512              ; IDC_ARROW
    call LoadCursorA
    mov [rsp + 48 + WNDCLASSEXA.hCursor], rax
    
    mov qword [rsp + 48 + WNDCLASSEXA.hbrBackground], 0 ; Clear brush (repaint backbuffer)
    mov qword [rsp + 48 + WNDCLASSEXA.lpszMenuName], 0
    lea rax, [g_ClassName]
    mov [rsp + 48 + WNDCLASSEXA.lpszClassName], rax
    
    lea rcx, [g_LogW2]
    call File_Log
    
    lea rcx, [rsp + 48]         ; lpWndClassEx
    call RegisterClassExA
    test ax, ax
    jz .register_failed
    
    lea rcx, [g_LogW3]
    call File_Log
    
    ; 2. Calculate Window Dimensions from Target Client Area (800x640)
    mov dword [rsp + 32 + RECT.left], 0
    mov dword [rsp + 32 + RECT.top], 0
    mov dword [rsp + 32 + RECT.right], WINDOW_WIDTH
    mov dword [rsp + 32 + RECT.bottom], WINDOW_HEIGHT
    
    lea rcx, [rsp + 32]         ; lpRect
    mov edx, WS_OVERLAPPEDWINDOW ; dwStyle
    xor r8d, r8d                ; bMenu = FALSE
    call AdjustWindowRect
    
    lea rcx, [g_LogW4]
    call File_Log
    
    ; 3. Create Window
    ; Prepare stack for 12-argument CreateWindowExA call
    ; 32 (shadow) + 64 (8 stack args) = 96 bytes (16-byte aligned)
    sub rsp, 96
    
    mov rax, 0x80000000         ; CW_USEDEFAULT
    mov [rsp + 32], rax         ; X
    mov [rsp + 40], rax         ; Y
    
    ; Width = RECT.right - RECT.left (originally RECT was at rsp+32, now at rsp+128)
    mov eax, [rsp + 128 + RECT.right]
    sub eax, [rsp + 128 + RECT.left]
    movsxd rax, eax
    mov [rsp + 48], rax         ; nWidth
    
    ; Height = RECT.bottom - RECT.top
    mov eax, [rsp + 128 + RECT.bottom]
    sub eax, [rsp + 128 + RECT.top]
    movsxd rax, eax
    mov [rsp + 56], rax         ; nHeight
    
    mov qword [rsp + 64], 0     ; hWndParent (NULL)
    mov qword [rsp + 72], 0     ; hMenu (NULL)
    mov rax, [g_WindowState + WindowState.hinstance]
    mov [rsp + 80], rax         ; hInstance
    mov qword [rsp + 88], 0     ; lpParam (NULL)
    
    ; Construct dynamic window title: "GameName - vVersion"
    push r9
    push r8
    push rdx
    push rcx
    sub rsp, 32                 ; 32 bytes shadow space for sprintf
    lea rcx, [g_WindowTitleBuffer]
    lea rdx, [g_TitleFormat]
    lea r8, [g_ConfigGameName]
    lea r9, [g_ConfigVersion]
    call sprintf
    add rsp, 32                 ; Restore shadow space
    pop rcx
    pop rdx
    pop r8
    pop r9
    
    ; Register parameters
    xor ecx, ecx                ; dwExStyle
    lea rdx, [g_ClassName]      ; lpClassName
    lea r8, [g_WindowTitleBuffer] ; lpWindowName
    mov r9d, WS_OVERLAPPEDWINDOW | WS_VISIBLE ; dwStyle
    
    call CreateWindowExA
    add rsp, 96                ; Restore CreateWindowEx stack space
    
    mov [g_WindowState + WindowState.hwnd], rax
    
    mov [rsp + 32], rax
    lea rcx, [g_LogW5]
    call File_Log
    mov rax, [rsp + 32]
    
    test rax, rax
    jz .create_failed
    
    ; Update Title Bar Theme
    call Window_UpdateTitleBarTheme
    
    ; Show & Update
    mov rcx, [g_WindowState + WindowState.hwnd] ; hWnd
    mov edx, SW_SHOWDEFAULT     ; nCmdShow
    call ShowWindow
    
    mov rcx, [g_WindowState + WindowState.hwnd]
    call UpdateWindow
    
    lea rcx, [g_LogW6]
    call File_Log
    
    mov rax, [g_WindowState + WindowState.hwnd]
    jmp .done
    
.register_failed:
    call GetLastError
    mov ecx, eax
    lea rdx, [g_ScoreBuffer]
    call IntToString
    
    lea rcx, [g_LogRegFail]
    call File_Log
    lea rcx, [g_ScoreBuffer]
    call File_Log
    lea rcx, [g_LogCrlf]
    call File_Log

    lea rcx, [g_ErrWinClass]
    jmp .error_msg
    
.create_failed:
    call GetLastError
    mov ecx, eax
    lea rdx, [g_ScoreBuffer]
    call IntToString
    
    lea rcx, [g_LogCreateFail]
    call File_Log
    lea rcx, [g_ScoreBuffer]
    call File_Log
    lea rcx, [g_LogCrlf]
    call File_Log

    lea rcx, [g_ErrWinCreate]
    
.error_msg:
    ; Visual fatal error prompt
    sub rsp, 32
    mov rdx, rcx                ; lpText (2nd parameter)
    xor rcx, rcx                ; hWnd = NULL (1st parameter)
    lea r8, [g_ErrTitle]        ; lpCaption (3rd parameter)
    mov r9d, 0x00000010         ; uType = MB_ICONERROR | MB_OK (4th parameter)
    call MessageBoxA
    add rsp, 32
    xor rax, rax
    
.done:
    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Window_UpdateTitleBarTheme
;
; Description:
;     Applies the dark or light window title bar style to match the theme.
; -----------------------------------------------------------------------------
Window_UpdateTitleBarTheme:
    push rbp
    mov rbp, rsp
    sub rsp, 48                 ; 32 (shadow) + 8 (value) + 8 (alignment) = 48 bytes
    
    mov rcx, [g_WindowState + WindowState.hwnd]
    test rcx, rcx
    jz .done
    
    ; Check if dark theme is active
    ; If g_ColorBg == 0x00121212, it's dark theme
    mov eax, [g_ColorBg]
    cmp eax, 0x00121212
    je .set_dark
    
    ; Light theme
    mov dword [rsp + 32], 0     ; value = FALSE (0)
    jmp .apply
    
.set_dark:
    mov dword [rsp + 32], 1     ; value = TRUE (1)
    
.apply:
    ; DwmSetWindowAttribute(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE, &value, sizeof(value))
    ; rcx is already hwnd
    mov rdx, 20                 ; DWMWA_USE_IMMERSIVE_DARK_MODE (20)
    lea r8, [rsp + 32]          ; &value
    mov r9d, 4                  ; sizeof(DWORD)
    call DwmSetWindowAttribute
    
.done:
    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Window_ProcessMessages
;
; Description:
;     Performs a non-blocking check of the Win32 message queue.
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
Window_ProcessMessages:
    push rbp
    mov rbp, rsp
    
    ; Stack Frame for PeekMessageA (5 args):
    ; - MSG: 48 bytes
    ; - 5th parameter space: 8 bytes (at [rsp + 32])
    ; - Shadow space: 32 bytes
    ; - Padding: 8 bytes
    ; Total = 96 bytes (16-byte aligned)
    sub rsp, 96
    
    ; MSG offset: [rsp + 40]
    ; 5th parameter offset: [rsp + 32]
    
.peek_loop:
    lea rcx, [rsp + 40]         ; lpMsg
    xor rdx, rdx                ; hWnd (NULL)
    xor r8d, r8d                ; wMsgFilterMin = 0
    xor r9d, r9d                ; wMsgFilterMax = 0
    mov qword [rsp + 32], 1     ; wRemoveMsg = PM_REMOVE (1)
    call PeekMessageA
    test eax, eax
    jz .peek_done               ; Queue empty, return
    
    ; Check for WM_QUIT (message is offset 8 in MSG struct)
    mov edx, [rsp + 40 + 8]     ; MSG.message
    cmp edx, 0x0012             ; WM_QUIT
    je .quit_received
    
    lea rcx, [rsp + 40]         ; lpMsg
    call TranslateMessage
    
    lea rcx, [rsp + 40]         ; lpMsg
    call DispatchMessageA
    jmp .peek_loop              ; Check for more messages
    
.quit_received:
    mov dword [g_GameState + GameState.is_running], 0
    
.peek_done:
    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     WndProc
;
; Description:
;     Standard Win32 callback that filters and handles window messages.
;
; Parameters:
;     RCX - hWnd
;     RDX - uMsg
;     R8  - wParam
;     R9  - lParam
;
; Returns:
;     RAX - Message result (LRESULT)
; -----------------------------------------------------------------------------
WndProc:
    push rbx                    ; Save non-volatiles
    push rdi
    push rsi
    push r12
    sub rsp, 40                 ; Align stack (4 pushes = 32 bytes, 32 + 40 = 72, 72 + 8 ret = 80 == 16-byte aligned)
    
    mov rbx, rcx                ; rbx = hWnd
    mov rdi, rdx                ; rdi = uMsg
    mov rsi, r8                 ; rsi = wParam
    mov r12, r9                 ; r12 = lParam
    
    cmp edx, WM_DESTROY
    je .on_destroy
    cmp edx, WM_CLOSE
    je .on_close
    cmp edx, WM_KEYDOWN
    je .on_keydown
    cmp edx, WM_KEYUP
    je .on_keyup
    cmp edx, WM_PAINT
    je .on_paint
    cmp edx, 0x0014             ; WM_ERASEBKGND
    je .on_erasebkgnd
    cmp edx, WM_MOUSEMOVE       ; 0x0200 - track cursor position
    je .on_mousemove
    cmp edx, WM_LBUTTONDOWN     ; 0x0201 - left button click
    je .on_lbuttondown
    cmp edx, 0x03B9             ; MM_MCINOTIFY
    je .on_mci_notify
    
    ; Pass unhandled messages to default window procedure
    mov rcx, rbx
    mov rdx, rdi
    mov r8, rsi
    mov r9, r12
    call DefWindowProcA
    jmp .proc_done

.on_keydown:
    mov rcx, rsi                ; wParam (VK_*)
    mov rdx, 1                  ; Key state (down)
    call Input_SetKeyState
    xor eax, eax
    jmp .proc_done

.on_keyup:
    mov rcx, rsi                ; wParam (VK_*)
    mov rdx, 0                  ; Key state (up)
    call Input_SetKeyState
    xor eax, eax
    jmp .proc_done

.on_paint:
    ; Create PAINTSTRUCT (72 bytes) + Shadow space (32 bytes) + padding (8 bytes) = 112 bytes
    sub rsp, 112
    mov rcx, rbx                ; hWnd
    lea rdx, [rsp + 32]         ; lpPaint
    call BeginPaint
    
    ; Perform refresh draw from double buffer
    mov rcx, rax                ; Pass HDC returned by BeginPaint
    call Renderer_OnPaint
    
    mov rcx, rbx                ; hWnd
    lea rdx, [rsp + 32]         ; lpPaint
    call EndPaint
    add rsp, 112
    xor eax, eax
    jmp .proc_done

.on_close:
    mov rcx, rbx
    call DestroyWindow
    xor eax, eax
    jmp .proc_done

.on_destroy:
    xor ecx, ecx
    call PostQuitMessage
    xor eax, eax
    jmp .proc_done

.on_erasebkgnd:
    mov eax, 1
    jmp .proc_done

; ---------------------------------------------------------------------------
; WM_MOUSEMOVE — track mouse cursor inside the client area.
;   lParam (r12): low 16 bits = clientX, high 16 bits = clientY
;   Both stored as signed DWORD so negative values read correctly.
; ---------------------------------------------------------------------------
.on_mousemove:
    ; Extract X = LOWORD(lParam)
    movsx eax, r12w             ; sign-extend low 16 bits → EAX = clientX
    mov [g_MouseX], eax
    ; Extract Y = HIWORD(lParam)  →  lParam >> 16
    mov rax, r12
    sar rax, 16
    movsx eax, ax
    mov [g_MouseY], eax
    xor eax, eax
    jmp .proc_done

; ---------------------------------------------------------------------------
; WM_LBUTTONDOWN — record a left-click at the current cursor position.
; ---------------------------------------------------------------------------
.on_lbuttondown:
    ; Update position (same as WM_MOUSEMOVE)
    movsx eax, r12w
    mov [g_MouseX], eax
    mov rax, r12
    sar rax, 16
    movsx eax, ax
    mov [g_MouseY], eax
    ; Set click flag — game loop will consume and clear it
    mov dword [g_MouseClicked], 1
    xor eax, eax
    jmp .proc_done

.on_mci_notify:
    cmp rsi, 1                  ; MCI_NOTIFY_SUCCESSFUL = 1
    jne .mci_done

    ; BGM finished - loop it regardless of current screen
    ; (menu, playing, paused, about, settings all keep music going)
    cmp dword [g_ConfigEnableSound], 0
    jz .mci_done

    lea rcx, [g_MciPlayBgm]
    call Play_MCI_Command

.mci_done:
    xor eax, eax
    jmp .proc_done

.proc_done:
    add rsp, 40                 ; Restore aligned stack frame
    pop r12
    pop rsi
    pop rdi
    pop rbx
    ret

section .data
    g_TitleFormat: db "%s - v%s", 0
    g_LogW1:   db "Window_Create: Start", 13, 10, 0
    g_LogW2:   db "Window_Create: Before RegisterClassExA", 13, 10, 0
    g_LogW3:   db "Window_Create: RegisterClassExA done", 13, 10, 0
    g_LogW4:   db "Window_Create: Before CreateWindowExA", 13, 10, 0
    g_LogW5:   db "Window_Create: CreateWindowExA done", 13, 10, 0
    g_LogW6:   db "Window_Create: Window_Create fully done", 13, 10, 0
    g_LogWpNc: db "WndProc: Received WM_NCCREATE", 13, 10, 0
    g_LogWpCr: db "WndProc: Received WM_CREATE", 13, 10, 0
    g_LogWpDef: db "WndProc: calling DefWindowProcA", 13, 10, 0
    g_LogWpDefDone: db "WndProc: DefWindowProcA done", 13, 10, 0
