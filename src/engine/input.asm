; =============================================================================
; File: input.asm
; Module: Game Engine
; Project: SerpentASM
;
; Description:
;     Manages non-blocking, event-driven keyboard state buffer.
;
; Responsibilities:
;     - Key-state caching updates
;     - Press vs down logic validation
;     - Key-state synchronization
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

section .text

; -----------------------------------------------------------------------------
; Procedure:
;     Input_Init
;
; Description:
;     Initializes the input buffer state to zero.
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
Input_Init:
    lea rcx, [g_InputState]
    xor rdx, rdx
    mov r8, InputState_size
    call MemSet                 ; Clear the entire structure
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Input_Update
;
; Description:
;     Synchronizes the current key state with the last frame's key state.
;     Should be called once per frame in the game loop.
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
Input_Update:
    lea rcx, [g_InputState + InputState.last_keys]
    lea rdx, [g_InputState + InputState.keys]
    mov r8, 256
    call MemCopy                ; Copy keys to last_keys
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Input_IsKeyDown
;
; Description:
;     Checks if a key is currently held down in this frame.
;
; Parameters:
;     RCX - Virtual Key Code (VK_*)
;
; Returns:
;     RAX - 1 if down, 0 otherwise
;
; Clobbers:
;     RAX
; -----------------------------------------------------------------------------
Input_IsKeyDown:
    and rcx, 0xFF               ; Bound check index
    lea rax, [g_InputState + InputState.keys]
    movzx eax, byte [rax + rcx] ; Load using RIP-relative base
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Input_IsKeyPressed
;
; Description:
;     Checks if a key transitioned from UP to DOWN (edge-triggered single press).
;
; Parameters:
;     RCX - Virtual Key Code (VK_*)
;
; Returns:
;     RAX - 1 if pressed this frame, 0 otherwise
;
; Clobbers:
;     RAX, RDX
; -----------------------------------------------------------------------------
Input_IsKeyPressed:
    and rcx, 0xFF               ; Bound check index
    
    ; Load current frame state using RIP-relative base
    lea rax, [g_InputState + InputState.keys]
    movzx eax, byte [rax + rcx]
    
    ; Load last frame state using RIP-relative base
    lea rdx, [g_InputState + InputState.last_keys]
    movzx edx, byte [rdx + rcx]
    
    ; Logic: Pressed now AND NOT pressed last frame
    test eax, eax
    jz .not_pressed
    test edx, edx
    jnz .not_pressed
    
    mov eax, 1
    ret
    
.not_pressed:
    xor eax, eax
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Input_SetKeyState
;
; Description:
;     Directly sets the state of a virtual key. Typically called by WndProc.
;
; Parameters:
;     RCX - Virtual Key Code (VK_*)
;     RDX - State value (1 for pressed, 0 for released)
;
; Returns:
;     None
;
; Clobbers:
;     RAX
; -----------------------------------------------------------------------------
Input_SetKeyState:
    and rcx, 0xFF               ; Bound check index
    and rdx, 0x01               ; Clamp to 0 or 1
    lea rax, [g_InputState + InputState.keys]
    mov [rax + rcx], dl         ; Write using RIP-relative base
    ret
