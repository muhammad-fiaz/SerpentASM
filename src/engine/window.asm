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
    
    ; 1. Register Window Class
    mov dword [rsp + 48 + WNDCLASSEXA.cbSize], 80
    mov dword [rsp + 48 + WNDCLASSEXA.style], CS_HREDRAW | CS_VREDRAW | CS_OWNDC
    lea rax, [WndProc]
    mov [rsp + 48 + WNDCLASSEXA.lpfnWndProc], rax
    mov dword [rsp + 48 + WNDCLASSEXA.cbClsExtra], 0
    mov dword [rsp + 48 + WNDCLASSEXA.cbWndExtra], 0
    mov rax, [g_WindowState + WindowState.hinstance]
    mov [rsp + 48 + WNDCLASSEXA.hInstance], rax
    
    ; Load OEM Application Icon
    xor rcx, rcx                ; NULL for default
    mov rdx, 32512              ; IDI_APPLICATION
    call LoadIconA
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
    
    lea rcx, [rsp + 48]         ; lpWndClassEx
    call RegisterClassExA
    test ax, ax
    jz .register_failed
    
    ; 2. Calculate Window Dimensions from Target Client Area (800x640)
    mov dword [rsp + 32 + RECT.left], 0
    mov dword [rsp + 32 + RECT.top], 0
    mov dword [rsp + 32 + RECT.right], WINDOW_WIDTH
    mov dword [rsp + 32 + RECT.bottom], WINDOW_HEIGHT
    
    lea rcx, [rsp + 32]         ; lpRect
    mov edx, WS_OVERLAPPEDWINDOW ; dwStyle
    xor r8d, r8d                ; bMenu = FALSE
    call AdjustWindowRect
    
    ; Width = right - left
    mov r10d, [rsp + 32 + RECT.right]
    sub r10d, [rsp + 32 + RECT.left]
    
    ; Height = bottom - top
    mov r11d, [rsp + 32 + RECT.bottom]
    sub r11d, [rsp + 32 + RECT.top]
    
    ; 3. Create Window
    ; Prepare stack for 12-argument CreateWindowExA call
    ; 32 (shadow) + 64 (8 stack args) = 96 bytes (16-byte aligned)
    sub rsp, 96
    
    mov rax, 0x80000000         ; CW_USEDEFAULT
    mov [rsp + 32], rax         ; X
    mov [rsp + 40], rax         ; Y
    movsxd rax, r10d
    mov [rsp + 48], rax         ; nWidth
    movsxd rax, r11d
    mov [rsp + 56], rax         ; nHeight
    mov qword [rsp + 64], 0     ; hWndParent (NULL)
    mov qword [rsp + 72], 0     ; hMenu (NULL)
    mov rax, [g_WindowState + WindowState.hinstance]
    mov [rsp + 80], rax         ; hInstance
    mov qword [rsp + 88], 0     ; lpParam (NULL)
    
    ; Register parameters
    xor ecx, ecx                ; dwExStyle
    lea rdx, [g_ClassName]      ; lpClassName
    lea r8, [g_WindowTitle]     ; lpWindowName
    mov r9d, WS_OVERLAPPEDWINDOW | WS_VISIBLE ; dwStyle
    
    call CreateWindowExA
    add rsp, 96                ; Restore CreateWindowEx stack space
    
    test rax, rax
    jz .create_failed
    
    mov [g_WindowState + WindowState.hwnd], rax
    
    ; Show & Update
    mov rcx, rax                ; hWnd
    mov edx, SW_SHOWDEFAULT     ; nCmdShow
    call ShowWindow
    
    mov rcx, [g_WindowState + WindowState.hwnd]
    call UpdateWindow
    
    mov rax, [g_WindowState + WindowState.hwnd]
    jmp .done
    
.register_failed:
    lea rcx, [g_ErrWinClass]
    jmp .error_msg
    
.create_failed:
    lea rcx, [g_ErrWinCreate]
    
.error_msg:
    ; Visual fatal error prompt
    sub rsp, 40
    mov rdx, rcx                ; lpText (2nd parameter)
    xor rcx, rcx                ; hWnd = NULL (1st parameter)
    lea r8, [g_ErrTitle]        ; lpCaption (3rd parameter)
    mov r9d, 0x00000010         ; uType = MB_ICONERROR | MB_OK (4th parameter)
    call MessageBoxA
    add rsp, 40
    xor rax, rax
    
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
    sub rsp, 32                 ; Align stack (3 pushes = 24 bytes, 24 + 32 = 56, 56 + 8 ret = 64 == 16-byte aligned)
    
    mov rbx, rcx                ; rbx = hWnd
    mov rdi, rdx                ; rdi = uMsg
    mov rsi, r8                 ; rsi = wParam
    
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
    
    ; Pass unhandled messages to default window procedure
    mov rcx, rbx
    mov rdx, rdi
    mov r8, rsi
    ; r9 is already lParam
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

.proc_done:
    add rsp, 32                 ; Restore aligned stack frame
    pop rsi
    pop rdi
    pop rbx
    ret
