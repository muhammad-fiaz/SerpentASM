; =============================================================================
; File: collision.asm
; Module: Game Logic
; Project: SerpentASM
;
; Description:
;     Implements collision detection for walls, self-intersection, and food.
;
; Responsibilities:
;     - Check head bounds against playfield walls (Collision_CheckWall)
;     - Check head overlap with body segments (Collision_CheckSelf)
;     - Handle head overlap with food (Collision_CheckFood)
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

section .text

; -----------------------------------------------------------------------------
; Procedure:
;     Collision_CheckWall
;
; Description:
;     Determines if the snake's head has collided with any of the screen walls.
;
; Parameters:
;     None
;
; Returns:
;     RAX - 1 if wall collision occurred, 0 otherwise.
;
; Clobbers:
;     RAX, RCX
; -----------------------------------------------------------------------------
Collision_CheckWall:
    mov ecx, [g_SnakeState + SnakeState.body + 0 * Point_size + Point.x]
    mov eax, [g_SnakeState + SnakeState.body + 0 * Point_size + Point.y]
    
    ; Bounds check X (0 to GRID_COLS - 1)
    test ecx, ecx
    js .collision
    cmp ecx, GRID_COLS
    jge .collision
    
    ; Bounds check Y (0 to GRID_ROWS - 1)
    test eax, eax
    js .collision
    cmp eax, GRID_ROWS
    jge .collision
    
    xor eax, eax                ; No collision
    ret
    
.collision:
    mov eax, 1                  ; Collision detected
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Collision_CheckSelf
;
; Description:
;     Determines if the snake's head has collided with any of its body segments.
;
; Parameters:
;     None
;
; Returns:
;     RAX - 1 if self-collision occurred, 0 otherwise.
;
; Clobbers:
;     RAX, RCX, RDX, R8
; -----------------------------------------------------------------------------
Collision_CheckSelf:
    mov ecx, [g_SnakeState + SnakeState.body + 0 * Point_size + Point.x]
    mov edx, [g_SnakeState + SnakeState.body + 0 * Point_size + Point.y]
    
    mov r8d, 1                  ; Start checking from index 1 (first body segment)
    mov eax, [g_SnakeState + SnakeState.length]
    
.check_loop:
    cmp r8d, eax
    jge .no_collision
    
    ; Calculate segment address
    movsxd r9, r8d
    shl r9, 3                   ; Offset = index * 8
    lea rax, [g_SnakeState + SnakeState.body]
    add rax, r9
    
    ; Load segment X and Y
    mov r10d, [rax + Point.x]
    mov r11d, [rax + Point.y]
    
    cmp ecx, r10d
    jne .next_seg
    cmp edx, r11d
    je .collision               ; Head matches body segment coordinate
    
.next_seg:
    inc r8d
    mov eax, [g_SnakeState + SnakeState.length] ; Reload length for loop check
    jmp .check_loop
    
.no_collision:
    xor eax, eax
    ret
    
.collision:
    mov eax, 1
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Collision_CheckFood
;
; Description:
;     Checks if the snake head is on the food. If so, triggers score increment,
;     sets growth pending, and spawns new food.
;
; Parameters:
;     None
;
; Returns:
;     RAX - 1 if food was eaten, 0 otherwise.
;
; Clobbers:
;     RAX, RCX, RDX, R8, R9, R10, R11
; -----------------------------------------------------------------------------
Collision_CheckFood:
    push rbp
    mov rbp, rsp
    sub rsp, 32                 ; Shadow space
    
    ; Verify food is active
    mov eax, [g_FoodState + FoodState.is_active]
    test eax, eax
    jz .no_collision
    
    mov ecx, [g_SnakeState + SnakeState.body + 0 * Point_size + Point.x]
    mov edx, [g_SnakeState + SnakeState.body + 0 * Point_size + Point.y]
    
    mov r8d, [g_FoodState + FoodState.position + Point.x]
    mov r9d, [g_FoodState + FoodState.position + Point.y]
    
    cmp ecx, r8d
    jne .no_collision
    cmp edx, r9d
    jne .no_collision
    
    ; Collision! Eaten food.
    mov dword [g_FoodState + FoodState.is_active], 0
    mov dword [g_SnakeState + SnakeState.grow_pending], 1
    
    ; Play eating sound (MCI mp3)
    lea rcx, [g_MciPlayFood]
    call Play_MCI_Command
    
    ; Add score
    call Score_Add
    
    ; Spawn new food
    call Food_Spawn
    
    mov eax, 1
    jmp .done
    
.no_collision:
    xor eax, eax
    
.done:
    mov rsp, rbp
    pop rbp
    ret
