; =============================================================================
; File: score.asm
; Module: Game Logic
; Project: SerpentASM
;
; Description:
;     Manages score increments, memory synchronization, and persistent high scores.
;
; Responsibilities:
;     - Score updates based on difficulty setting
;     - High score load from binary file (Score_Load)
;     - High score save to binary file (Score_Save)
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

; -----------------------------------------------------------------------------
; External Win32 File APIs
; -----------------------------------------------------------------------------
extern CreateFileA
extern ReadFile
extern WriteFile
extern CloseHandle

section .text

; -----------------------------------------------------------------------------
; Procedure:
;     Score_Load
;
; Description:
;     Attempts to read the high score from highscore.dat. If not found, sets it to 0.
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
Score_Load:
    push rbp
    mov rbp, rsp
    push rbx                    ; Save non-volatile register
    
    ; CreateFileA requires 7 parameters
    ; Stack: 32 (shadow) + 24 (3 stack args) + 16 (alignment) = 72 bytes
    sub rsp, 72
    
    lea rcx, [g_ScoreFile]      ; lpFileName
    mov edx, 0x80000000         ; dwDesiredAccess (GENERIC_READ)
    mov r8d, 1                  ; dwShareMode (FILE_SHARE_READ)
    xor r9d, r9d                ; lpSecurityAttributes = NULL
    mov qword [rsp + 32], 3     ; dwCreationDisposition (OPEN_EXISTING = 3)
    mov qword [rsp + 40], 0x80  ; dwFlagsAndAttributes (FILE_ATTRIBUTE_NORMAL)
    mov qword [rsp + 48], 0     ; hTemplateFile = NULL
    call CreateFileA
    
    ; Check file handle validity (INVALID_HANDLE_VALUE = -1)
    cmp rax, -1
    je .file_error
    test rax, rax
    jz .file_error
    
    mov rbx, rax                ; rbx = hFile
    
    ; Read 4 bytes high score integer from file
    sub rsp, 48                 ; ReadFile has 5 args (keeps stack 16-byte aligned)
    mov rcx, rbx                ; hFile
    lea rdx, [g_GameState + GameState.high_score] ; lpBuffer
    mov r8d, 4                  ; nNumberOfBytesToRead
    lea r9, [rsp + 40]          ; lpNumberOfBytesRead (outside shadow space)
    mov qword [rsp + 32], 0     ; lpOverlapped = NULL (5th parameter at rsp + 32)
    call ReadFile
    add rsp, 48
    
    ; Close Handle
    mov rcx, rbx
    call CloseHandle
    jmp .done
    
.file_error:
    mov dword [g_GameState + GameState.high_score], 0
    
.done:
    add rsp, 72
    pop rbx
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Score_Save
;
; Description:
;     Writes the current high score to highscore.dat if a record has been broken.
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
Score_Save:
    push rbp
    mov rbp, rsp
    push rbx
    
    ; Sync high score
    mov eax, [g_GameState + GameState.score]
    mov edx, [g_GameState + GameState.high_score]
    cmp eax, edx
    jle .done                   ; No high score update needed
    
    mov [g_GameState + GameState.high_score], eax ; Update local record
    
    ; Open/Create file for writing
    sub rsp, 72
    lea rcx, [g_ScoreFile]      ; lpFileName
    mov edx, 0x40000000         ; dwDesiredAccess (GENERIC_WRITE)
    xor r8d, r8d                ; dwShareMode = 0
    xor r9d, r9d                ; lpSecurityAttributes = NULL
    mov qword [rsp + 32], 2     ; dwCreationDisposition (CREATE_ALWAYS = 2)
    mov qword [rsp + 40], 0x80  ; dwFlagsAndAttributes (FILE_ATTRIBUTE_NORMAL)
    mov qword [rsp + 48], 0     ; hTemplateFile = NULL
    call CreateFileA
    
    cmp rax, -1
    je .cleanup_exit
    test rax, rax
    jz .cleanup_exit
    
    mov rbx, rax                ; rbx = hFile
    
    ; Write 4 bytes high score to file
    sub rsp, 48
    mov rcx, rbx                ; hFile
    lea rdx, [g_GameState + GameState.high_score] ; lpBuffer
    mov r8d, 4                  ; nNumberOfBytesToWrite
    lea r9, [rsp + 40]          ; lpNumberOfBytesWritten (outside shadow space)
    mov qword [rsp + 32], 0     ; lpOverlapped = NULL (5th parameter at rsp + 32)
    call WriteFile
    add rsp, 48
    
    ; Close Handle
    mov rcx, rbx
    call CloseHandle
    
.cleanup_exit:
    add rsp, 72
    
.done:
    pop rbx
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Score_Add
;
; Description:
;     Increments the current score based on the active difficulty setting.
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
Score_Add:
    mov eax, [g_GameState + GameState.difficulty]
    
    mov ecx, 10                 ; Easy: +10
    cmp eax, DIFF_EASY
    je .apply_add
    
    mov ecx, 20                 ; Medium: +20
    cmp eax, DIFF_MEDIUM
    je .apply_add
    
    mov ecx, 30                 ; Hard: +30
    
.apply_add:
    mov edx, [g_GameState + GameState.score]
    add edx, ecx
    mov [g_GameState + GameState.score], edx
    
    ; Dynamic memory high score sync
    mov eax, [g_GameState + GameState.high_score]
    cmp edx, eax
    jle .add_done
    mov [g_GameState + GameState.high_score], edx
    
.add_done:
    ret
