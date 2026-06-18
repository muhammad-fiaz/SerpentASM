; =============================================================================
; File: difficulty.asm
; Module: Game Logic
; Project: SerpentASM
;
; Description:
;     Manages gameplay difficulty scaling and simulation tick rates.
;
; Responsibilities:
;     - Toggle difficulty setting (EASY, MEDIUM, HARD)
;     - Sync simulation timer ticks-per-second with difficulty state
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

section .text

; -----------------------------------------------------------------------------
; Procedure:
;     Difficulty_Toggle
;
; Description:
;     Cycles game difficulty through Easy -> Medium -> Hard -> Easy,
;     and updates the tick rate.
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
Difficulty_Toggle:
    push rbp
    mov rbp, rsp
    sub rsp, 32                 ; Shadow space
    
    mov eax, [g_GameState + GameState.difficulty]
    
    cmp eax, DIFF_EASY
    je .to_medium
    cmp eax, DIFF_MEDIUM
    je .to_hard
    
    ; If hard, toggle back to easy
    mov dword [g_GameState + GameState.difficulty], DIFF_EASY
    mov ecx, 8                  ; 8 TPS
    call Timer_SetSpeed
    jmp .done
    
.to_medium:
    mov dword [g_GameState + GameState.difficulty], DIFF_MEDIUM
    mov ecx, 12                 ; 12 TPS
    call Timer_SetSpeed
    jmp .done
    
.to_hard:
    mov dword [g_GameState + GameState.difficulty], DIFF_HARD
    mov ecx, 18                 ; 18 TPS
    call Timer_SetSpeed
    
.done:
    mov rsp, rbp
    pop rbp
    ret
