; =============================================================================
; File: food.asm
; Module: Game Logic
; Project: SerpentASM
;
; Description:
;     Handles food spawning location calculations and drawing.
;
; Responsibilities:
;     - Generate random coordinates on grid (Food_Spawn)
;     - Validate food does not spawn on the snake body (O(N) search)
;     - Draw food cell (Food_Draw)
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

section .text

; -----------------------------------------------------------------------------
; Procedure:
;     Food_Spawn
;
; Description:
;     Generates random grid coordinates for food until a position is found
;     that does not intersect with the snake's body.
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
Food_Spawn:
    push rbp
    mov rbp, rsp
    sub rsp, 32                 ; Shadow space
    
.retry:
    ; 1. Generate X coordinate in range [0, GRID_COLS - 1]
    mov ecx, GRID_COLS
    call Random_Range
    mov r8d, eax                ; r8d = X
    
    ; 2. Generate Y coordinate in range [0, GRID_ROWS - 1]
    mov ecx, GRID_ROWS
    call Random_Range
    mov r9d, eax                ; r9d = Y
    
    ; 3. Perform overlap check with snake segments
    xor r10d, r10d              ; Loop index = 0
    mov ecx, [g_SnakeState + SnakeState.length]
    
.search_loop:
    cmp r10d, ecx
    jge .spawn_confirmed
    
    ; Calculate offset: body + i * 8 (Point_size = 8)
    movsxd r11, r10d
    shl r11, 3                  ; Offset = index * 8
    lea rax, [g_SnakeState + SnakeState.body]
    add rax, r11
    
    ; Load segment coordinates
    mov edx, [rax + Point.x]
    mov eax, [rax + Point.y]
    
    ; Check if they match generated coordinates
    cmp edx, r8d
    jne .continue_loop
    cmp eax, r9d
    je .retry                   ; Intersected! Reroll food position.
    
.continue_loop:
    inc r10d
    jmp .search_loop
    
.spawn_confirmed:
    ; Save position
    mov [g_FoodState + FoodState.position + Point.x], r8d
    mov [g_FoodState + FoodState.position + Point.y], r9d
    mov dword [g_FoodState + FoodState.is_active], 1
    
    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Food_Draw
;
; Description:
;     Draws the active food cell onto the backbuffer GDI context.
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
Food_Draw:
    push rbp
    mov rbp, rsp
    sub rsp, 32                 ; Shadow space
    
    ; Verify food is active
    mov eax, [g_FoodState + FoodState.is_active]
    test eax, eax
    jz .done
    
    ; Call Renderer_DrawCell
    movsxd rcx, dword [g_FoodState + FoodState.position + Point.x]
    movsxd rdx, dword [g_FoodState + FoodState.position + Point.y]
    mov r8, [g_hBrushFood]
    call Renderer_DrawCell
    
.done:
    mov rsp, rbp
    pop rbp
    ret
