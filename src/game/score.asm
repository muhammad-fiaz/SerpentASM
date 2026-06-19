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
    sub rsp, 32
    
    ; Sync high score
    mov eax, [g_GameState + GameState.score]
    mov edx, [g_GameState + GameState.high_score]
    cmp eax, edx
    jle .done                   ; No high score update needed
    
    mov [g_GameState + GameState.high_score], eax ; Update local record
    
    ; Save configuration settings back to config.toml
    call Config_Save
    
.done:
    add rsp, 32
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
