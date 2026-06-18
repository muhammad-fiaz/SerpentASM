; =============================================================================
; File: win32.asm
; Module: Platform Core
; Project: SerpentASM
;
; Description:
;     Provides wrappers and debug diagnostics using the Win32 API.
;
; Responsibilities:
;     - String length calculation
;     - Console-based debug output logging
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

; -----------------------------------------------------------------------------
; Procedure:
;     StrLen
;
; Description:
;     Calculates the length of a null-terminated ASCII string.
;
; Parameters:
;     RCX - Pointer to null-terminated string (const char*)
;
; Returns:
;     RAX - String length (size_t)
;
; Clobbers:
;     RAX
;
; Complexity:
;     O(n)
; -----------------------------------------------------------------------------
StrLen:
    xor rax, rax
.loop:
    cmp byte [rcx + rax], 0
    je .done
    inc rax
    jmp .loop
.done:
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Debug_Log
;
; Description:
;     Outputs a diagnostic log string to the console stdout in DEBUG mode.
;
; Parameters:
;     RCX - Pointer to null-terminated diagnostic string (const char*)
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX, RDX, R8, R9, R10, R11 (Standard volatile set)
;
; Notes:
;     Only executes functional operations if DEBUG is defined.
; -----------------------------------------------------------------------------
Debug_Log:
    %ifdef DEBUG
        push rbp
        mov rbp, rsp
        push rbx
        push rsi
        
        ; Align stack: 32 bytes from pushes (rbp, rbx, rsi, ret) + 48 frame = 80 bytes (aligned)
        sub rsp, 48
        
        mov rsi, rcx            ; rsi = string pointer
        
        ; Find length of the string
        call StrLen
        mov rbx, rax            ; rbx = string length
        
        ; Get standard output handle
        mov ecx, -11            ; STD_OUTPUT_HANDLE
        call GetStdHandle
        
        test rax, rax
        jz .log_done
        
        ; WriteConsoleA
        mov rcx, rax            ; hConsoleOutput
        mov rdx, rsi            ; lpBuffer
        mov r8, rbx             ; nNumberOfCharsToWrite
        lea r9, [rsp + 40]      ; lpNumberOfCharsWritten (safe, outside shadow space)
        mov qword [rsp + 32], 0 ; lpReserved
        call WriteConsoleA
        
    .log_done:
        add rsp, 48
        pop rsi
        pop rbx
        pop rbp
    %endif
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     File_Log
;
; Description:
;     Appends a diagnostic string to debug_log.txt.
;
; Parameters:
;     RCX - Pointer to null-terminated diagnostic string (const char*)
; -----------------------------------------------------------------------------
File_Log:
    push rbp
    mov rbp, rsp
    push rbx
    push rsi
    sub rsp, 80                 ; Allocate stack frame for CreateFileA (80 bytes to keep 16-byte aligned)
    
    mov rsi, rcx                ; Save string pointer in rsi
    
    ; Create/Open debug_log.txt
    lea rcx, [g_LogFilename]
    mov edx, 0x40000000         ; GENERIC_WRITE
    mov r8d, 1                  ; FILE_SHARE_READ
    xor r9d, r9d                ; NULL
    mov qword [rsp + 32], 4     ; OPEN_ALWAYS
    mov qword [rsp + 40], 0x80  ; FILE_ATTRIBUTE_NORMAL
    mov qword [rsp + 48], 0     ; NULL
    call CreateFileA
    
    cmp rax, -1
    je .done
    test rax, rax
    jz .done
    
    mov rbx, rax                ; rbx = hFile
    
    ; Set file pointer to end of file (to append)
    mov rcx, rbx
    xor edx, edx
    xor r8d, r8d
    mov r9d, 2                  ; FILE_END
    call SetFilePointer
    
    ; Get string length
    mov rcx, rsi
    call StrLen
    
    ; Write string to file
    sub rsp, 48
    mov rcx, rbx                ; hFile
    mov rdx, rsi                ; lpBuffer
    mov r8d, eax                ; nNumberOfBytesToWrite
    lea r9, [rsp + 40]          ; lpNumberOfBytesWritten
    mov qword [rsp + 32], 0     ; lpOverlapped
    call WriteFile
    add rsp, 48
    
    ; Close Handle
    mov rcx, rbx
    call CloseHandle
    
.done:
    add rsp, 80
    pop rsi
    pop rbx
    pop rbp
    ret

section .data
    g_LogFilename: db "debug_log.txt", 0

