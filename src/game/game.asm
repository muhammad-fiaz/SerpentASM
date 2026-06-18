; =============================================================================
; File: game.asm
; Module: Game Logic
; Project: SerpentASM
;
; Description:
;     Coordinates game state machine, frame updates, inputs, and render logic.
;
; Responsibilities:
;     - Game initialization and session resets
;     - Input routing and difficulty settings adjustment
;     - Physics update execution under QPC accumulator limits
;     - GDI rendering multiplexing based on current state
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

section .text

; -----------------------------------------------------------------------------
; Procedure:
;     Game_Init
;
; Description:
;     Initializes the global game variables, timer, PRNG, and loads high score.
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
Game_Init:
    push rbp
    mov rbp, rsp
    sub rsp, 32                 ; Shadow space
    
    ; Setup default states
    mov dword [g_GameState + GameState.state], STATE_MENU
    mov dword [g_GameState + GameState.difficulty], DIFF_MEDIUM
    mov dword [g_GameState + GameState.score], 0
    mov dword [g_GameState + GameState.is_running], 1
    
    ; Initialize engine modules
    call Input_Init
    lea rcx, [g_LogInputInit]
    call File_Log
    
    call Timer_Init
    lea rcx, [g_LogTimerInit]
    call File_Log
    
    call Random_Init
    lea rcx, [g_LogRandInit]
    call File_Log
    
    ; Load persistent high score
    call Score_Load
    lea rcx, [g_LogScoreLoad]
    call File_Log
    
    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Game_Reset
;
; Description:
;     Resets the game state variables and entities for a new match.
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
Game_Reset:
    push rbp
    mov rbp, rsp
    sub rsp, 32
    
    ; Reset score
    mov dword [g_GameState + GameState.score], 0
    
    ; Reset timer accumulator to prevent fast-forward catches
    mov rax, [g_TimerState + TimerState.frequency]
    lea rcx, [g_TimerState + TimerState.last_time]
    call QueryPerformanceCounter
    mov qword [g_TimerState + TimerState.accumulator], 0
    
    ; Initialize snake segments and spawn food
    call Snake_Init
    call Food_Spawn
    
    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Game_Update
;
; Description:
;     Processes input, runs the physics timestep loop, and checks collisions.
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
Game_Update:
    push rbp
    mov rbp, rsp
    sub rsp, 32
    
    ; Fetch current game state
    mov eax, [g_GameState + GameState.state]
    
    cmp eax, STATE_MENU
    je .update_menu
    cmp eax, STATE_PLAYING
    je .update_playing
    cmp eax, STATE_PAUSED
    je .update_paused
    cmp eax, STATE_GAME_OVER
    je .update_game_over
    jmp .done

; 1. Main Menu State Updates
.update_menu:
    ; ENTER starts the game
    mov ecx, VK_RETURN
    call Input_IsKeyPressed
    test eax, eax
    jz .menu_check_diff
    
    call Game_Reset
    mov dword [g_GameState + GameState.state], STATE_PLAYING
    jmp .done
    
.menu_check_diff:
    ; 'D' toggles difficulty speed
    mov ecx, VK_D
    call Input_IsKeyPressed
    test eax, eax
    jz .menu_check_exit
    
    call Difficulty_Toggle
    jmp .done
    
.menu_check_exit:
    ; ESCAPE closes the program
    mov ecx, VK_ESCAPE
    call Input_IsKeyPressed
    test eax, eax
    jz .done
    
    mov dword [g_GameState + GameState.is_running], 0
    jmp .done

; 2. Playing State Updates
.update_playing:
    ; Direction Check - UP
    mov ecx, VK_UP
    call Input_IsKeyDown
    test eax, eax
    jnz .steer_up
    mov ecx, VK_W
    call Input_IsKeyDown
    test eax, eax
    jnz .steer_up
    jmp .check_right

.steer_up:
    mov ecx, DIR_UP
    call Snake_ChangeDirection
    jmp .check_pause
    
.check_right:
    ; Direction Check - RIGHT
    mov ecx, VK_RIGHT
    call Input_IsKeyDown
    test eax, eax
    jnz .steer_right
    mov ecx, VK_D
    call Input_IsKeyDown
    test eax, eax
    jnz .steer_right
    jmp .check_down

.steer_right:
    mov ecx, DIR_RIGHT
    call Snake_ChangeDirection
    jmp .check_pause
    
.check_down:
    ; Direction Check - DOWN
    mov ecx, VK_DOWN
    call Input_IsKeyDown
    test eax, eax
    jnz .steer_down
    mov ecx, VK_S
    call Input_IsKeyDown
    test eax, eax
    jnz .steer_down
    jmp .check_left

.steer_down:
    mov ecx, DIR_DOWN
    call Snake_ChangeDirection
    jmp .check_pause
    
.check_left:
    ; Direction Check - LEFT
    mov ecx, VK_LEFT
    call Input_IsKeyDown
    test eax, eax
    jnz .steer_left
    mov ecx, VK_A
    call Input_IsKeyDown
    test eax, eax
    jnz .steer_left
    jmp .check_pause

.steer_left:
    mov ecx, DIR_LEFT
    call Snake_ChangeDirection
    
.check_pause:
    ; ESCAPE or SPACE pauses game
    mov ecx, VK_ESCAPE
    call Input_IsKeyPressed
    test eax, eax
    jnz .pause_game
    mov ecx, VK_SPACE
    call Input_IsKeyPressed
    test eax, eax
    jz .run_physics
    
.pause_game:
    mov dword [g_GameState + GameState.state], STATE_PAUSED
    jmp .done
    
.run_physics:
    ; Check if enough timer ticks accumulated to run simulation step
    mov rax, [g_TimerState + TimerState.accumulator]
    mov rdx, [g_TimerState + TimerState.step_ticks]
    
.timestep_loop:
    cmp rax, rdx
    jl .timestep_done
    
    ; Save remaining accumulator across calls
    mov [g_TimerState + TimerState.accumulator], rax
    
    ; 1. Move Snake
    call Snake_Move
    
    ; 2. Check collisions
    call Collision_CheckWall
    test eax, eax
    jnz .handle_death
    
    call Collision_CheckSelf
    test eax, eax
    jnz .handle_death
    
    call Collision_CheckFood
    
    ; Load accumulator and step ticks for next loop check
    mov rax, [g_TimerState + TimerState.accumulator]
    mov rdx, [g_TimerState + TimerState.step_ticks]
    sub rax, rdx                ; accumulator -= step_ticks
    jmp .timestep_loop
    
.handle_death:
    mov dword [g_GameState + GameState.state], STATE_GAME_OVER
    call Score_Save
    xor rax, rax                ; Clear accumulator
    
.timestep_done:
    mov [g_TimerState + TimerState.accumulator], rax
    jmp .done

; 3. Paused State Updates
.update_paused:
    ; SPACE resumes the game
    mov ecx, VK_SPACE
    call Input_IsKeyPressed
    test eax, eax
    jz .paused_check_menu
    
    mov dword [g_GameState + GameState.state], STATE_PLAYING
    
    ; Reset timer to prevent physics catches
    lea rcx, [g_TimerState + TimerState.last_time]
    call QueryPerformanceCounter
    mov qword [g_TimerState + TimerState.accumulator], 0
    jmp .done
    
.paused_check_menu:
    ; ESCAPE returns to menu
    mov ecx, VK_ESCAPE
    call Input_IsKeyPressed
    test eax, eax
    jz .done
    
    mov dword [g_GameState + GameState.state], STATE_MENU
    jmp .done

; 4. Game Over State Updates
.update_game_over:
    ; ENTER restarts game
    mov ecx, VK_RETURN
    call Input_IsKeyPressed
    test eax, eax
    jz .gameover_check_menu
    
    call Game_Reset
    mov dword [g_GameState + GameState.state], STATE_PLAYING
    jmp .done
    
.gameover_check_menu:
    ; ESCAPE returns to main menu
    mov ecx, VK_ESCAPE
    call Input_IsKeyPressed
    test eax, eax
    jz .done
    
    mov dword [g_GameState + GameState.state], STATE_MENU

.done:
    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Game_Render
;
; Description:
;     Multiplexes rendering calls according to the active game state,
;     and transfers the composite backbuffer to the screen window.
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
Game_Render:
    push rbp
    mov rbp, rsp
    sub rsp, 32
    
    mov eax, [g_GameState + GameState.state]
    
    cmp eax, STATE_MENU
    je .render_menu
    cmp eax, STATE_PLAYING
    je .render_playing
    cmp eax, STATE_PAUSED
    je .render_paused
    cmp eax, STATE_GAME_OVER
    je .render_game_over
    jmp .blit_screen

.render_menu:
    call UI_DrawMenu
    jmp .blit_screen
    
.render_playing:
    call Renderer_Clear
    call Renderer_DrawGrid
    call Snake_Draw
    call Food_Draw
    call UI_DrawHUD
    jmp .blit_screen
    
.render_paused:
    call Renderer_Clear
    call Renderer_DrawGrid
    call Snake_Draw
    call Food_Draw
    call UI_DrawHUD
    call UI_DrawPaused
    jmp .blit_screen
    
.render_game_over:
    call Renderer_Clear
    call Renderer_DrawGrid
    call Snake_Draw
    call Food_Draw
    call UI_DrawHUD
    call UI_DrawGameOver
    
.blit_screen:
    ; Transfer double-buffer composite to the screen
    xor ecx, ecx                ; Pass NULL to indicate we want Renderer_OnPaint to get DC
    call Renderer_OnPaint
    
    mov rsp, rbp
    pop rbp
    ret
