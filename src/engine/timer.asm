; =============================================================================
; File: timer.asm
; Module: Game Engine
; Project: SerpentASM
;
; Description:
;     Implements high-resolution game loop timing using QPC.
;
; Responsibilities:
;     - High-resolution frequency initialization
;     - Real-time frame delta accumulator tracking
;     - Speed steps tick-count adjustment (difficulty scaling)
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

section .text

; -----------------------------------------------------------------------------
; Procedure:
;     Timer_Init
;
; Description:
;     Initializes the timer state by querying high-resolution frequency
;     and starting tick counts.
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
Timer_Init:
    push rbp
    mov rbp, rsp
    sub rsp, 32                 ; Shadow space (keeps RSP aligned)

    lea rcx, [g_LogBeforeQPF]
    call File_Log

    ; Query counter frequency
    lea rcx, [g_TimerState + TimerState.frequency]
    call QueryPerformanceFrequency
    
    lea rcx, [g_LogQPFDone]
    call File_Log
    
    ; Query current counter value as starting point
    lea rcx, [g_TimerState + TimerState.last_time]
    call QueryPerformanceCounter
    
    lea rcx, [g_LogQPCDone]
    call File_Log
    
    ; Set accumulator to 0
    lea rax, [g_TimerState]
    mov qword [rax + TimerState.accumulator], 0
    
    ; Set initial speed based on loaded difficulty
    mov eax, [g_GameState + GameState.difficulty]
    cmp eax, DIFF_EASY
    je .speed_easy
    cmp eax, DIFF_HARD
    je .speed_hard
    ; Default to Medium (12 TPS)
    mov ecx, 12
    jmp .apply_speed
.speed_easy:
    mov ecx, 8
    jmp .apply_speed
.speed_hard:
    mov ecx, 18
.apply_speed:
    call Timer_SetSpeed

    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Timer_SetSpeed
;
; Description:
;     Calculates the number of CPU ticks required per simulation step.
;
; Parameters:
;     RCX - Target Ticks Per Second (TPS)
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RDX
; -----------------------------------------------------------------------------
Timer_SetSpeed:
    ; step_ticks = frequency / tps
    mov rax, [g_TimerState + TimerState.frequency]
    xor rdx, rdx
    
    ; Prevent division by zero
    test rcx, rcx
    jnz .do_div
    mov ecx, 1                  ; Fallback to 1 TPS
.do_div:
    div rcx
    mov [g_TimerState + TimerState.step_ticks], rax
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Timer_Update
;
; Description:
;     Calculates elapsed time since the last update and adds it to the accumulator.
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
Timer_Update:
    push rbp
    mov rbp, rsp
    sub rsp, 48                 ; Shadow space + alignment, local variables

    ; Get current CPU counter ticks
    lea rcx, [rbp - 8]          ; Target local buffer
    call QueryPerformanceCounter
    mov rax, [rbp - 8]          ; Current counter
    
    ; delta_ticks = current_time - last_time
    mov rdx, [g_TimerState + TimerState.last_time]
    mov r8, rax                 ; Keep current time to write back
    sub rax, rdx                ; RAX = delta_ticks
    
    ; Write current time back to last_time
    mov [g_TimerState + TimerState.last_time], r8
    
    ; Add delta_ticks to accumulator
    mov rdx, [g_TimerState + TimerState.accumulator]
    add rdx, rax
    mov [g_TimerState + TimerState.accumulator], rdx

    mov rsp, rbp
    pop rbp
    ret
