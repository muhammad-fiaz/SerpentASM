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
;     - Console-based debug output logging (supporting redirected output)
;     - Appends log files dynamically
;     - Play toggleable sound effects via MCI (winmm.dll)
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

section .text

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
;     Outputs a diagnostic log string to standard output, supporting redirection.
;
; Parameters:
;     RCX - Pointer to null-terminated diagnostic string (const char*)
; -----------------------------------------------------------------------------
Debug_Log:
    %ifdef DEBUG
        push rbx
        push rsi
        sub rsp, 56                 ; 56 bytes frame (keeps stack 16-byte aligned: 8 ret + 16 pushes + 56 sub = 80)
        
        mov rsi, rcx            ; rsi = string pointer
        
        ; Find length of the string
        call StrLen
        mov rbx, rax            ; rbx = string length
        
        ; Get standard output handle
        mov ecx, -11            ; STD_OUTPUT_HANDLE
        call GetStdHandle
        
        test rax, rax
        jz .log_done
        
        ; WriteFile (supports redirected consoles and capture logs)
        mov rcx, rax            ; hFile
        mov rdx, rsi            ; lpBuffer
        mov r8d, ebx            ; nNumberOfBytesToWrite
        lea r9, [rsp + 40]      ; lpNumberOfBytesWritten (safe stack slot at [rsp+40])
        mov qword [rsp + 32], 0 ; lpOverlapped = NULL (parameter 5 at [rsp+32])
        call WriteFile
        
    .log_done:
        add rsp, 56
        pop rsi
        pop rbx
    %endif
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Log_Init
;
; Description:
;     Constructs the dynamic log file path g_LogPathBuffer from g_LogsFolderName.
;
; Parameters:
;     None
; -----------------------------------------------------------------------------
Log_Init:
    push rbp
    push rbx
    push rdi
    push rsi
    mov rbp, rsp
    sub rsp, 40                 ; 16-byte aligned frame: 4 pushes (32) + 40 + 8 = 80 (aligned)

    ; Clear path buffer
    lea rcx, [g_LogPathBuffer]
    xor rdx, rdx
    mov r8, 512
    call MemSet

    ; Check if g_LogsFolderName is empty
    cmp byte [g_LogsFolderName], 0
    je .no_folder

    ; Copy folder name to path buffer
    lea rcx, [g_LogsFolderName]
    call StrLen
    mov rbx, rax                ; rbx = length of folder name

    lea rcx, [g_LogPathBuffer]
    lea rdx, [g_LogsFolderName]
    mov r8, rbx
    call MemCopy

    ; Check if last character is already a backslash or slash
    dec rbx
    js .append_slash
    lea rdi, [g_LogPathBuffer]
    mov al, [rdi + rbx]
    cmp al, '\'
    je .append_filename
    cmp al, '/'
    je .append_filename

.append_slash:
    inc rbx
    lea rdi, [g_LogPathBuffer]
    mov byte [rdi + rbx], '\'

.append_filename:
    inc rbx
    ; Append "debug_log.txt"
    lea rcx, [g_LogPathBuffer]
    add rcx, rbx                ; offset destination
    lea rdx, [g_LogFilename]    ; "debug_log.txt"
    mov r8, 14                  ; includes null terminator
    call MemCopy
    jmp .done

.no_folder:
    ; Copy "debug_log.txt" directly to path buffer
    lea rcx, [g_LogPathBuffer]
    lea rdx, [g_LogFilename]
    mov r8, 14
    call MemCopy

.done:
    mov rsp, rbp
    pop rsi
    pop rdi
    pop rbx
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     File_Log
;
; Description:
;     Appends a diagnostic string to the path specified in g_LogPathBuffer.
;
; Parameters:
;     RCX - Pointer to null-terminated diagnostic string (const char*)
; -----------------------------------------------------------------------------
File_Log:
    cmp dword [g_ConfigEnableLogging], 0
    je .early_ret

    push rbp
    push rbx
    push rsi
    mov rbp, rsp
    sub rsp, 96                 ; 16-byte aligned frame: 3 pushes (24) + 96 + 8 = 128 (aligned)
    
    mov rsi, rcx                ; Save string pointer in rsi
    
    ; Open log file using path buffer
    lea rcx, [g_LogPathBuffer]
    mov edx, 0x40000000         ; GENERIC_WRITE
    mov r8d, 1                  ; FILE_SHARE_READ
    xor r9d, r9d                ; NULL
    mov qword [rsp + 32], 4     ; OPEN_ALWAYS
    mov qword [rsp + 40], 0x80  ; FILE_ATTRIBUTE_NORMAL
    mov qword [rsp + 48], 0     ; NULL
    call CreateFileA
    
    cmp rax, -1                 ; INVALID_HANDLE_VALUE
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
    mov rcx, rbx                ; hFile
    mov rdx, rsi                ; lpBuffer
    mov r8d, eax                ; nNumberOfBytesToWrite
    lea r9, [rsp + 56]          ; lpNumberOfBytesWritten (safe location on stack)
    mov qword [rsp + 32], 0     ; lpOverlapped
    call WriteFile
    
    ; Close Handle
    mov rcx, rbx
    call CloseHandle
    
.done:
    mov rsp, rbp
    pop rsi
    pop rbx
    pop rbp
.early_ret:
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Play_Beep
;
; Description:
;     Invokes MessageBeep with system chime if enable_sound config setting is true.
;
; Parameters:
;     RCX - Beep type flag (e.g. MB_OK, MB_ICONASTERISK, MB_ICONHAND)
; -----------------------------------------------------------------------------
Play_Beep:
    cmp dword [g_ConfigEnableSound], 0
    je .done
    
    push rbp
    mov rbp, rsp
    sub rsp, 32                 ; shadow space
    call MessageBeep
    mov rsp, rbp
    pop rbp
.done:
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Play_MCI_Command
;
; Description:
;     Sends an MCI command string via mciSendStringA.
;     Checks g_ConfigEnableSound and ignores play commands if sound is disabled.
;
; Parameters:
;     RCX - Pointer to null-terminated command string
; -----------------------------------------------------------------------------
Play_MCI_Command:
    ; Check if command starts with "play " (length 5)
    cmp byte [rcx], 'p'
    jne .execute
    cmp byte [rcx+1], 'l'
    jne .execute
    cmp byte [rcx+2], 'a'
    jne .execute
    cmp byte [rcx+3], 'y'
    jne .execute
    cmp byte [rcx+4], ' '
    jne .execute
    
    ; Starts with "play ". Check sound configuration.
    cmp dword [g_ConfigEnableSound], 0
    jz .done
    
.execute:
    push rbp
    mov rbp, rsp
    sub rsp, 32                 ; 16-byte aligned frame (8 push + 32 = 40 = 16m + 8 offset from 16k+8)
    
    xor rdx, rdx                ; lpstrReturnString = NULL
    xor r8d, r8d                ; uReturnLength = 0
    mov r9, [g_WindowState + WindowState.hwnd] ; hwndCallback = Window Handle
    call mciSendStringA
    
    mov rsp, rbp
    pop rbp
.done:
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Sound_Init
;
; Description:
;     Opens all game sound assets and background music using MCI.
; -----------------------------------------------------------------------------
Sound_Init:
    push rbp
    mov rbp, rsp
    sub rsp, 32                 ; shadow space
    
    lea rcx, [g_MciOpenBgm]
    call Play_MCI_Command
    
    lea rcx, [g_MciOpenFood]
    call Play_MCI_Command
    
    lea rcx, [g_MciOpenGameOver]
    call Play_MCI_Command
    
    lea rcx, [g_MciOpenMove]
    call Play_MCI_Command
    
    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Sound_Shutdown
;
; Description:
;     Closes all game sound assets.
; -----------------------------------------------------------------------------
Sound_Shutdown:
    push rbp
    mov rbp, rsp
    sub rsp, 32                 ; shadow space
    
    lea rcx, [g_MciCloseBgm]
    call Play_MCI_Command
    
    lea rcx, [g_MciCloseFood]
    call Play_MCI_Command
    
    lea rcx, [g_MciCloseGameOver]
    call Play_MCI_Command
    
    lea rcx, [g_MciCloseMove]
    call Play_MCI_Command
    
    mov rsp, rbp
    pop rbp
    ret

section .data
    g_LogFilename: db "debug_log.txt", 0
    
    ; MCI Commands
    g_MciOpenBgm:        db "open sound/music.mp3 type mpegvideo alias bgm", 0
    g_MciOpenFood:       db "open sound/food.mp3 type mpegvideo alias sfx_food", 0
    g_MciOpenGameOver:   db "open sound/gameover.mp3 type mpegvideo alias sfx_gameover", 0
    g_MciOpenMove:       db "open sound/move.mp3 type mpegvideo alias sfx_move", 0
    
    g_MciCloseBgm:       db "close bgm", 0
    g_MciCloseFood:      db "close sfx_food", 0
    g_MciCloseGameOver:  db "close sfx_gameover", 0
    g_MciCloseMove:      db "close sfx_move", 0
    
    g_MciPlayBgm:        db "play bgm from 0 notify", 0
    g_MciResumeBgm:      db "play bgm notify", 0
    g_MciStopBgm:        db "stop bgm", 0
    g_MciPauseBgm:       db "pause bgm", 0

    g_MciPlayFood:       db "play sfx_food from 0", 0
    g_MciPlayGameOver:   db "play sfx_gameover from 0", 0
    g_MciPlayMove:       db "play sfx_move from 0", 0
