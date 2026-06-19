; =============================================================================
; File: snake.asm
; Module: Game Logic
; Project: SerpentASM
;
; Description:
;     Manages snake segments, movement, growth, and direction changes.
;
; Responsibilities:
;     - Snake state initialization (Snake_Init)
;     - Movement shifting and head updates (Snake_Move)
;     - Valid direction filter (Snake_ChangeDirection)
;     - Drawing snake segments (Snake_Draw)
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

section .text

; -----------------------------------------------------------------------------
; Procedure:
;     Snake_Init
;
; Description:
;     Resets the snake body to 3 starting segments and sets direction to Right.
;
; Parameters:
;     None
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX
; -----------------------------------------------------------------------------
Snake_Init:
    ; Length = 3
    mov dword [g_SnakeState + SnakeState.length], 3
    
    ; Directions = RIGHT
    mov dword [g_SnakeState + SnakeState.direction], DIR_RIGHT
    mov dword [g_SnakeState + SnakeState.pending_direction], DIR_RIGHT
    
    ; Grow pending = FALSE
    mov dword [g_SnakeState + SnakeState.grow_pending], 0
    
    ; Segment 0: Head (10, 15)
    mov dword [g_SnakeState + SnakeState.body + 0 * Point_size + Point.x], 10
    mov dword [g_SnakeState + SnakeState.body + 0 * Point_size + Point.y], 15
    
    ; Segment 1: Body (9, 15)
    mov dword [g_SnakeState + SnakeState.body + 1 * Point_size + Point.x], 9
    mov dword [g_SnakeState + SnakeState.body + 1 * Point_size + Point.y], 15
    
    ; Segment 2: Tail (8, 15)
    mov dword [g_SnakeState + SnakeState.body + 2 * Point_size + Point.x], 8
    mov dword [g_SnakeState + SnakeState.body + 2 * Point_size + Point.y], 15
    
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Snake_ChangeDirection
;
; Description:
;     Updates the pending direction, rejecting direct 180-degree reverses.
;
; Parameters:
;     RCX - Desired direction (DIR_*)
;
; Returns:
;     None
;
; Clobbers:
;     RAX
; -----------------------------------------------------------------------------
Snake_ChangeDirection:
    mov eax, [g_SnakeState + SnakeState.direction] ; Current direction
    
    cmp ecx, DIR_UP
    je .check_up
    cmp ecx, DIR_RIGHT
    je .check_right
    cmp ecx, DIR_DOWN
    je .check_down
    cmp ecx, DIR_LEFT
    je .check_left
    ret
    
.check_up:
    cmp eax, DIR_DOWN
    je .reject
    jmp .accept
    
.check_right:
    cmp eax, DIR_LEFT
    je .reject
    jmp .accept
    
.check_down:
    cmp eax, DIR_UP
    je .reject
    jmp .accept
    
.check_left:
    cmp eax, DIR_RIGHT
    je .reject
    jmp .accept
    
.accept:
    mov eax, [g_SnakeState + SnakeState.pending_direction]
    cmp eax, ecx
    je .no_sound
    
    mov [g_SnakeState + SnakeState.pending_direction], ecx
    
    ; Play turn sound
    push rcx
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command
    pop rcx
    
.no_sound:
.reject:
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Snake_Move
;
; Description:
;     Shifts the snake segments forward and positions the new head based on active direction.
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
Snake_Move:
    ; Sync direction
    mov eax, [g_SnakeState + SnakeState.pending_direction]
    mov [g_SnakeState + SnakeState.direction], eax
    
    ; Load length
    mov ecx, [g_SnakeState + SnakeState.length]
    
    ; Shift body segments: body[i+1] = body[i] for i = length-1 down to 0
    mov r8d, ecx
    dec r8d                     ; r8d = i = length - 1
    
.shift_loop:
    test r8d, r8d
    js .shift_done
    
    movsxd r9, r8d
    shl r9, 3                   ; Source offset = i * 8
    lea rdx, [g_SnakeState + SnakeState.body]
    add rdx, r9                 ; Source address
    
    mov rax, [rdx]              ; Load X and Y coordinates (8 bytes)
    mov [rdx + 8], rax          ; Write to body[i+1]
    
    dec r8d
    jmp .shift_loop
    
.shift_done:
    ; Calculate new head coordinates based on body[1] (which was body[0] before shift)
    mov r8d, [g_SnakeState + SnakeState.body + 1 * Point_size + Point.x]
    mov r9d, [g_SnakeState + SnakeState.body + 1 * Point_size + Point.y]
    
    mov eax, [g_SnakeState + SnakeState.direction]
    cmp eax, DIR_UP
    je .move_up
    cmp eax, DIR_RIGHT
    je .move_right
    cmp eax, DIR_DOWN
    je .move_down
    cmp eax, DIR_LEFT
    je .move_left
    jmp .wrap_check
    
.move_up:
    dec r9d
    jmp .wrap_check
.move_right:
    inc r8d
    jmp .wrap_check
.move_down:
    inc r9d
    jmp .wrap_check
.move_left:
    dec r8d
    
.wrap_check:
    ; Check if wrap screen is enabled
    mov eax, [g_ConfigWrapScreen]
    test eax, eax
    jz .after_move              ; If 0, do not wrap
    
    ; Wrap X (r8d)
    cmp r8d, 0
    jl .wrap_x_neg
    cmp r8d, GRID_COLS
    jge .wrap_x_pos
    jmp .wrap_y
    
.wrap_x_neg:
    mov r8d, GRID_COLS - 1
    jmp .wrap_y
.wrap_x_pos:
    xor r8d, r8d
    
.wrap_y:
    ; Wrap Y (r9d)
    cmp r9d, 0
    jl .wrap_y_neg
    cmp r9d, GRID_ROWS
    jge .wrap_y_pos
    jmp .after_move
    
.wrap_y_neg:
    mov r9d, GRID_ROWS - 1
    jmp .after_move
.wrap_y_pos:
    xor r9d, r9d

.after_move:
    ; Write new head to body[0]
    mov [g_SnakeState + SnakeState.body + 0 * Point_size + Point.x], r8d
    mov [g_SnakeState + SnakeState.body + 0 * Point_size + Point.y], r9d
    
    ; Handle growth
    mov eax, [g_SnakeState + SnakeState.grow_pending]
    test eax, eax
    jz .move_done
    
    ; If grow_pending is true, increase length (since we already shifted, body[length] has correct coordinates)
    mov eax, [g_SnakeState + SnakeState.length]
    cmp eax, MAX_SNAKE_LENGTH
    jge .clear_grow
    
    inc eax
    mov [g_SnakeState + SnakeState.length], eax
    
.clear_grow:
    mov dword [g_SnakeState + SnakeState.grow_pending], 0
    
.move_done:
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Snake_Draw
;
; Description:
;     Draws the head and body segments of the snake on the backbuffer.
;
; Parameters:
;     None
;
; Returns:
;     None
;
; Clobbers:
;     RAX, RCX, RDX, R8, R9, R10, R11
; -----------------------------------------------------------------------------
Snake_Draw:
    push rbp
    mov rbp, rsp
    push rbx                    ; Save non-volatiles before frame allocation
    push rsi
    sub rsp, 32                 ; Shadow space (keeps stack aligned to 16N - 64)
    
    mov rbx, [g_SnakeState + SnakeState.length]
    
    ; Draw Head (Segment 0)
    movsxd rcx, dword [g_SnakeState + SnakeState.body + 0 * Point_size + Point.x]
    movsxd rdx, dword [g_SnakeState + SnakeState.body + 0 * Point_size + Point.y]
    mov r8, [g_hBrushSnakeHead]
    call Renderer_DrawCell
    
    ; Draw Body (Segments 1 to length - 1)
    mov esi, 1
.draw_loop:
    cmp esi, ebx
    jge .draw_done
    
    movsxd r8, esi
    shl r8, 3                   ; Offset = index * 8
    lea rax, [g_SnakeState + SnakeState.body]
    add rax, r8
    
    movsxd rcx, dword [rax + Point.x]
    movsxd rdx, dword [rax + Point.y]
    mov r8, [g_hBrushSnakeBody]
    call Renderer_DrawCell
    
    inc esi
    jmp .draw_loop
    
.draw_done:
    add rsp, 32
    pop rsi
    pop rbx
    pop rbp
    ret
