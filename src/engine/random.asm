; =============================================================================
; File: random.asm
; Module: Game Engine
; Project: SerpentASM
;
; Description:
;     Implements a lightweight XorShift64 PRNG.
;
; Responsibilities:
;     - Seed generation using QueryPerformanceCounter
;     - Next value generation (XorShift64 algorithm)
;     - Range scaling for coordinates (0 to grid boundary)
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

section .data
    g_RandState:        dq 0x243F6A8885A308D3 ; Default Pi-fraction starting seed

section .text

; -----------------------------------------------------------------------------
; Procedure:
;     Random_Init
;
; Description:
;     Seeds the PRNG state using the system QueryPerformanceCounter.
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
Random_Init:
    push rbp
    mov rbp, rsp
    sub rsp, 48                 ; Shadow space + local buffer space (keeps RSP aligned)

    lea rcx, [rbp - 8]          ; Local buffer (which is rsp + 40, outside shadow space)
    call QueryPerformanceCounter
    mov rax, [rbp - 8]          ; Load count value
    
    ; XorShift state cannot be 0. If 0, fallback to default seed
    test rax, rax
    jnz .seed_ok
    mov rax, 0x243F6A8885A308D3
.seed_ok:
    mov [g_RandState], rax

    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Random_Next
;
; Description:
;     Computes the next 64-bit random integer using XorShift64.
;
; Parameters:
;     None
;
; Returns:
;     RAX - 64-bit unsigned pseudo-random integer
;
; Clobbers:
;     RAX, RDX
; -----------------------------------------------------------------------------
Random_Next:
    mov rax, [g_RandState]      ; Load current state
    
    ; x ^= x << 13
    mov rdx, rax
    shl rdx, 13
    xor rax, rdx
    
    ; x ^= x >> 7
    mov rdx, rax
    shr rdx, 7
    xor rax, rdx
    
    ; x ^= x << 17
    mov rdx, rax
    shl rdx, 17
    xor rax, rdx
    
    mov [g_RandState], rax      ; Save new state
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Random_Range
;
; Description:
;     Generates a random integer in the range [0, Max - 1].
;
; Parameters:
;     RCX - Max boundary (exclusive upper limit)
;
; Returns:
;     RAX - Random integer in [0, Max - 1]
;
; Clobbers:
;     RAX, RDX
; -----------------------------------------------------------------------------
Random_Range:
    push rcx
    call Random_Next            ; Get random number in RAX
    pop rcx
    
    test rcx, rcx
    jnz .range_ok
    xor rax, rax                ; Return 0 if max is 0
    ret
    
.range_ok:
    xor rdx, rdx                ; Clear remainder register
    div rcx                     ; Divide RDX:RAX by RCX (Max)
    mov rax, rdx                ; Return remainder (RAX = random % Max)
    ret
