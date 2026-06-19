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
    cmp eax, STATE_ABOUT
    je .update_about
    cmp eax, STATE_SETTINGS
    je .update_settings
    jmp .done


; 1. Main Menu State Updates
.update_menu:
    ; 1. Check UP arrow or W key to move selection up
    mov ecx, VK_UP
    call Input_IsKeyPressed
    test eax, eax
    jnz .menu_up
    
    mov ecx, VK_W
    call Input_IsKeyPressed
    test eax, eax
    jnz .menu_up
    jmp .menu_check_down

.menu_up:
    mov eax, [g_MenuSelection]
    dec eax
    cmp eax, 0
    jge .menu_up_done
    mov eax, MENU_MAX_ITEM      ; Wrap around to 5 (max index)
.menu_up_done:
    mov [g_MenuSelection], eax
    
    ; Play select tick sound
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command
    jmp .done

.menu_check_down:
    ; 2. Check DOWN arrow or S key to move selection down
    mov ecx, VK_DOWN
    call Input_IsKeyPressed
    test eax, eax
    jnz .menu_down
    
    mov ecx, VK_S
    call Input_IsKeyPressed
    test eax, eax
    jnz .menu_down
    jmp .menu_check_select

.menu_down:
    mov eax, [g_MenuSelection]
    inc eax
    cmp eax, MENU_MAX_ITEM      ; 5 = highest valid index
    jle .menu_down_done
    xor eax, eax                ; Wrap around to 0
.menu_down_done:
    mov [g_MenuSelection], eax
    
    ; Play select tick sound
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command
    jmp .done

.menu_check_select:
    ; 3. Check ENTER or SPACE to select
    mov ecx, VK_RETURN
    call Input_IsKeyPressed
    test eax, eax
    jnz .menu_select
    
    mov ecx, VK_SPACE
    call Input_IsKeyPressed
    test eax, eax
    jz .menu_check_escape
    
.menu_select:
    ; Execute based on g_MenuSelection
    mov eax, [g_MenuSelection]
    cmp eax, 0
    je .menu_sel_start
    cmp eax, 1
    je .menu_sel_diff
    cmp eax, 2
    je .menu_sel_reset_score
    cmp eax, 3
    je .menu_sel_settings
    cmp eax, 4
    je .menu_sel_about
    cmp eax, 5
    je .menu_sel_exit
    jmp .done

.menu_sel_start:
    call Game_Reset
    mov dword [g_GameState + GameState.state], STATE_PLAYING
    ; BGM is already playing on the menu - no restart needed.
    ; The music continues seamlessly into gameplay.
    jmp .done

.menu_sel_diff:
    call Difficulty_Toggle
    call Config_Save
    
    ; Play click sound
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command
    jmp .done

.menu_sel_reset_score:
    mov dword [g_GameState + GameState.high_score], 0
    call Config_Save
    
    ; Play click sound
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command
    jmp .done

.menu_sel_settings:
    mov dword [g_GameState + GameState.state], STATE_SETTINGS
    mov dword [g_SettingsSelection], 0  ; Reset to top row

    ; Play click sound
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command
    jmp .done

.menu_sel_about:
    mov dword [g_GameState + GameState.state], STATE_ABOUT

    ; Play click sound
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command
    jmp .done

.menu_sel_exit:
    mov dword [g_GameState + GameState.is_running], 0
    jmp .done

.menu_check_escape:
    ; ESCAPE also closes the program
    mov ecx, VK_ESCAPE
    call Input_IsKeyPressed
    test eax, eax
    jz .menu_check_mouse_hover
    
    mov dword [g_GameState + GameState.is_running], 0
    jmp .done

; ---------------------------------------------------------------------------
; Mouse hover: update g_MenuSelection based on cursor Y position.
; ---------------------------------------------------------------------------
.menu_check_mouse_hover:
    mov eax, [g_MouseY]

    ; Item 0 - Start Game
    mov ecx, eax
    sub ecx, MENU_Y_START
    add ecx, MENU_HIT_HALF
    cmp ecx, MENU_HIT_HALF * 2
    jae .mhover_1
    mov dword [g_MenuSelection], 0
    jmp .menu_check_mouse_click

.mhover_1:
    ; Item 1 - Difficulty
    mov ecx, eax
    sub ecx, MENU_Y_DIFF
    add ecx, MENU_HIT_HALF
    cmp ecx, MENU_HIT_HALF * 2
    jae .mhover_2
    mov dword [g_MenuSelection], 1
    jmp .menu_check_mouse_click

.mhover_2:
    ; Item 2 - Reset High Score
    mov ecx, eax
    sub ecx, MENU_Y_RESET
    add ecx, MENU_HIT_HALF
    cmp ecx, MENU_HIT_HALF * 2
    jae .mhover_3
    mov dword [g_MenuSelection], 2
    jmp .menu_check_mouse_click

.mhover_3:
    ; Item 3 - Settings
    mov ecx, eax
    sub ecx, MENU_Y_SETTINGS
    add ecx, MENU_HIT_HALF
    cmp ecx, MENU_HIT_HALF * 2
    jae .mhover_4
    mov dword [g_MenuSelection], 3
    jmp .menu_check_mouse_click

.mhover_4:
    ; Item 4 - About
    mov ecx, eax
    sub ecx, MENU_Y_ABOUT
    add ecx, MENU_HIT_HALF
    cmp ecx, MENU_HIT_HALF * 2
    jae .mhover_5
    mov dword [g_MenuSelection], 4
    jmp .menu_check_mouse_click

.mhover_5:
    ; Item 5 - Exit
    mov ecx, eax
    sub ecx, MENU_Y_EXIT
    add ecx, MENU_HIT_HALF
    cmp ecx, MENU_HIT_HALF * 2
    jae .menu_check_mouse_click
    mov dword [g_MenuSelection], 5

; ---------------------------------------------------------------------------
; Mouse click: execute the hovered item. Atomically clear the flag.
; ---------------------------------------------------------------------------
.menu_check_mouse_click:
    xor eax, eax
    xchg eax, dword [g_MouseClicked]
    test eax, eax
    jz .done

    ; Recalculate which item is clicked using coordinates at moment of click
    mov eax, [g_MouseY]

    ; Item 0 - Start Game
    mov ecx, eax
    sub ecx, MENU_Y_START
    add ecx, MENU_HIT_HALF
    cmp ecx, MENU_HIT_HALF * 2
    jb .menu_sel_start

    ; Item 1 - Difficulty
    mov ecx, eax
    sub ecx, MENU_Y_DIFF
    add ecx, MENU_HIT_HALF
    cmp ecx, MENU_HIT_HALF * 2
    jb .menu_sel_diff

    ; Item 2 - Reset High Score
    mov ecx, eax
    sub ecx, MENU_Y_RESET
    add ecx, MENU_HIT_HALF
    cmp ecx, MENU_HIT_HALF * 2
    jb .menu_sel_reset_score

    ; Item 3 - Settings
    mov ecx, eax
    sub ecx, MENU_Y_SETTINGS
    add ecx, MENU_HIT_HALF
    cmp ecx, MENU_HIT_HALF * 2
    jb .menu_sel_settings

    ; Item 4 - About
    mov ecx, eax
    sub ecx, MENU_Y_ABOUT
    add ecx, MENU_HIT_HALF
    cmp ecx, MENU_HIT_HALF * 2
    jb .menu_sel_about

    ; Item 5 - Exit
    mov ecx, eax
    sub ecx, MENU_Y_EXIT
    add ecx, MENU_HIT_HALF
    cmp ecx, MENU_HIT_HALF * 2
    jb .menu_sel_exit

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

    ; Pause BGM (preserves playback position for seamless resume)
    lea rcx, [g_MciPauseBgm]
    call Play_MCI_Command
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
    
    ; Stop background music
    lea rcx, [g_MciStopBgm]
    call Play_MCI_Command
    
    ; Play game over sound
    lea rcx, [g_MciPlayGameOver]
    call Play_MCI_Command
    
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

    ; Resume BGM from where it was paused (no 'from 0' - no jarring restart)
    lea rcx, [g_MciResumeBgm]
    call Play_MCI_Command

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

    ; Click sound
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command

    ; Resume BGM from paused position back into menu
    lea rcx, [g_MciResumeBgm]
    call Play_MCI_Command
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

    ; New game after death: restart BGM from the beginning
    lea rcx, [g_MciPlayBgm]
    call Play_MCI_Command
    jmp .done
    
.gameover_check_menu:
    ; ESCAPE returns to main menu
    mov ecx, VK_ESCAPE
    call Input_IsKeyPressed
    test eax, eax
    jz .done
    
    mov dword [g_GameState + GameState.state], STATE_MENU

    ; Click sound
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command

    ; Return to menu after death: restart BGM fresh from the beginning
    lea rcx, [g_MciPlayBgm]
    call Play_MCI_Command
    jmp .done

.update_about:
    ; ESC or A returns to main menu
    mov ecx, VK_ESCAPE
    call Input_IsKeyPressed
    test eax, eax
    jnz .about_return

    mov ecx, VK_A
    call Input_IsKeyPressed
    test eax, eax
    jz .done

.about_return:
    mov dword [g_GameState + GameState.state], STATE_MENU

    ; Play click sound
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command
    jmp .done

; ===========================================================================
; 5. Settings State Updates
;    g_SettingsSelection: 0=Sound, 1=Wrap Screen, 2=Theme, 3=Back
; ===========================================================================
.update_settings:
    ; ----- UP arrow / W -----
    mov ecx, VK_UP
    call Input_IsKeyPressed
    test eax, eax
    jnz .sett_up
    mov ecx, VK_W
    call Input_IsKeyPressed
    test eax, eax
    jz .sett_check_down

.sett_up:
    mov eax, [g_SettingsSelection]
    dec eax
    cmp eax, 0
    jge .sett_up_done
    mov eax, 3                  ; Wrap to bottom row (Back)
.sett_up_done:
    mov [g_SettingsSelection], eax
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command
    jmp .done

.sett_check_down:
    ; ----- DOWN arrow / S -----
    mov ecx, VK_DOWN
    call Input_IsKeyPressed
    test eax, eax
    jnz .sett_down
    mov ecx, VK_S
    call Input_IsKeyPressed
    test eax, eax
    jz .sett_check_select

.sett_down:
    mov eax, [g_SettingsSelection]
    inc eax
    cmp eax, 3
    jle .sett_down_done
    xor eax, eax                ; Wrap to top row
.sett_down_done:
    mov [g_SettingsSelection], eax
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command
    jmp .done

.sett_check_select:
    ; ----- ENTER or SPACE: toggle / activate -----
    mov ecx, VK_RETURN
    call Input_IsKeyPressed
    test eax, eax
    jnz .sett_activate
    mov ecx, VK_SPACE
    call Input_IsKeyPressed
    test eax, eax
    jnz .sett_activate
    jmp .sett_check_escape

.sett_activate:
    mov eax, [g_SettingsSelection]
    cmp eax, 0
    je .sett_toggle_sound
    cmp eax, 1
    je .sett_toggle_wrap
    cmp eax, 2
    je .sett_cycle_theme
    ; Row 3 = Back
    jmp .sett_go_back

.sett_toggle_sound:
    ; Flip g_ConfigEnableSound between 0 and 1
    xor dword [g_ConfigEnableSound], 1
    call Config_Save
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command
    jmp .done

.sett_toggle_wrap:
    ; Flip g_ConfigWrapScreen between 0 and 1
    xor dword [g_ConfigWrapScreen], 1
    call Config_Save
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command
    jmp .done

.sett_cycle_theme:
    ; Cycle: dark -> light -> system -> dark
    ; Check first byte of g_ConfigThemeName
    movzx eax, byte [g_ConfigThemeName]
    cmp al, 'd'
    je .sett_theme_to_light
    cmp al, 'l'
    je .sett_theme_to_system
    ; else system/auto -> dark
    jmp .sett_theme_to_dark

.sett_theme_to_light:
    ; Copy "light" into g_ConfigThemeName
    lea rcx, [g_ConfigThemeName]
    lea rdx, [g_StrThemeKeyLight]
    mov r8, 6                   ; "light\0"
    call MemCopy
    jmp .sett_theme_apply

.sett_theme_to_system:
    lea rcx, [g_ConfigThemeName]
    lea rdx, [g_StrThemeKeySystem]
    mov r8, 7                   ; "system\0"
    call MemCopy
    jmp .sett_theme_apply

.sett_theme_to_dark:
    lea rcx, [g_ConfigThemeName]
    lea rdx, [g_StrThemeKeyDark]
    mov r8, 5                   ; "dark\0"
    call MemCopy

.sett_theme_apply:
    ; Re-apply colors from new theme name
    call Theme_Init
    ; Rebuild GDI brushes from new colors
    call Renderer_RebuildThemeBrushes
    ; Update title bar dark/light mode
    call Window_UpdateTitleBarTheme
    ; Persist to config.toml
    call Config_Save
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command
    jmp .done

.sett_go_back:
    mov dword [g_GameState + GameState.state], STATE_MENU
    lea rcx, [g_MciPlayMove]
    call Play_MCI_Command
    jmp .done

.sett_check_escape:
    ; ESC always returns to menu
    mov ecx, VK_ESCAPE
    call Input_IsKeyPressed
    test eax, eax
    jz .sett_check_mouse
    jmp .sett_go_back

; ---------------------------------------------------------------------------
; Settings mouse hover + click
; ---------------------------------------------------------------------------
.sett_check_mouse:
    mov eax, [g_MouseY]

    mov ecx, eax
    sub ecx, SETT_Y_SOUND
    add ecx, SETT_HIT_HALF
    cmp ecx, SETT_HIT_HALF * 2
    jae .sett_mhover_1
    mov dword [g_SettingsSelection], 0
    jmp .sett_mouse_click

.sett_mhover_1:
    mov ecx, eax
    sub ecx, SETT_Y_WRAP
    add ecx, SETT_HIT_HALF
    cmp ecx, SETT_HIT_HALF * 2
    jae .sett_mhover_2
    mov dword [g_SettingsSelection], 1
    jmp .sett_mouse_click

.sett_mhover_2:
    mov ecx, eax
    sub ecx, SETT_Y_THEME
    add ecx, SETT_HIT_HALF
    cmp ecx, SETT_HIT_HALF * 2
    jae .sett_mhover_3
    mov dword [g_SettingsSelection], 2
    jmp .sett_mouse_click

.sett_mhover_3:
    mov ecx, eax
    sub ecx, SETT_Y_BACK
    add ecx, SETT_HIT_HALF
    cmp ecx, SETT_HIT_HALF * 2
    jae .sett_mouse_click
    mov dword [g_SettingsSelection], 3

.sett_mouse_click:
    xor eax, eax
    xchg eax, dword [g_MouseClicked]
    test eax, eax
    jz .done

    ; Recalculate which settings option is clicked using coordinates at moment of click
    mov eax, [g_MouseY]

    ; Sound Toggle
    mov ecx, eax
    sub ecx, SETT_Y_SOUND
    add ecx, SETT_HIT_HALF
    cmp ecx, SETT_HIT_HALF * 2
    jb .sett_toggle_sound

    ; Wrap Toggle
    mov ecx, eax
    sub ecx, SETT_Y_WRAP
    add ecx, SETT_HIT_HALF
    cmp ecx, SETT_HIT_HALF * 2
    jb .sett_toggle_wrap

    ; Theme Toggle
    mov ecx, eax
    sub ecx, SETT_Y_THEME
    add ecx, SETT_HIT_HALF
    cmp ecx, SETT_HIT_HALF * 2
    jb .sett_cycle_theme

    ; Back
    mov ecx, eax
    sub ecx, SETT_Y_BACK
    add ecx, SETT_HIT_HALF
    cmp ecx, SETT_HIT_HALF * 2
    jb .sett_go_back

    jmp .done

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
    cmp eax, STATE_ABOUT
    je .render_about
    cmp eax, STATE_SETTINGS
    je .render_settings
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
    jmp .blit_screen

.render_about:
    call UI_DrawAbout
    jmp .blit_screen

.render_settings:
    call UI_DrawSettings
    jmp .blit_screen

.blit_screen:
    ; Transfer double-buffer composite to the screen
    xor ecx, ecx
    call Renderer_OnPaint

    mov rsp, rbp
    pop rbp
    ret
