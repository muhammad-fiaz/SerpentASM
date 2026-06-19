; =============================================================================
; File: config.asm
; Module: Game Engine
; Project: SerpentASM
;
; Description:
;     Reads and parses config.toml settings at startup, and serializes
;     them back upon updates (such as high score achievements).
;
; Responsibilities:
;     - Load configuration settings from file (Config_Load)
;     - Save configuration settings back to file (Config_Save)
;     - Compare substring keys (String_Compare_N)
;     - Parse value tokens (Parse_Value)
;     - Parse string values (Parse_String_Value)
;     - Parse integer values (Parse_Int)
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

section .text

; -----------------------------------------------------------------------------
; Procedure:
;     Config_Load
;
; Description:
;     Loads the config.toml file, parses its options, and sets global states.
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
Config_Load:
    push rbp
    push rbx
    push rdi
    push rsi
    mov rbp, rsp
    
    ; Total = 104 bytes (keeps RSP aligned: 32 pushes + 104 + 8 ret = 144 == 16N)
    sub rsp, 104
    
    lea rcx, [g_LogC1]
    call File_Log
    
    ; 1. Setup Defaults
    mov dword [g_ConfigWrapScreen], 0
    mov dword [g_ConfigEnableLogging], 1
    mov dword [g_ConfigEnableSound], 1
    
    ; Set default game name
    lea rcx, [g_ConfigGameName]
    lea rdx, [g_DefaultGameName]
    mov r8, 17                  ; "Serpent Rebooted\0" (length 17)
    call MemCopy
    
    ; Set default log folder to "logs"
    lea rcx, [g_LogsFolderName]
    lea rdx, [g_DefaultLogsFolder]
    mov r8, 5                   ; "logs\0" (length 5)
    call MemCopy
    
    ; Set default theme to "system"
    lea rcx, [g_ConfigThemeName]
    lea rdx, [g_DefaultTheme]
    mov r8, 7                   ; "system\0" (length 7)
    call MemCopy
    
    ; Set default version to "1.0.0"
    lea rcx, [g_ConfigVersion]
    lea rdx, [g_DefaultVersion]
    mov r8, 6                   ; "1.0.0\0" (length 6)
    call MemCopy
    
    ; Set default difficulty name to "medium"
    lea rcx, [g_ConfigDifficultyName]
    lea rdx, [g_StrMediumKey]
    mov r8, 7                   ; "medium\0" (length 7)
    call MemCopy
    
    ; Default high score
    mov dword [g_GameState + GameState.high_score], 0
    
    lea rcx, [g_LogC2]
    call File_Log
    
    ; 2. Open File
    lea rcx, [g_ConfigFilename]
    mov edx, 0x80000000         ; GENERIC_READ
    mov r8d, 1                  ; FILE_SHARE_READ
    xor r9d, r9d                ; NULL
    mov qword [rsp + 32], 3     ; OPEN_EXISTING (parameter 5)
    mov qword [rsp + 40], 0x80  ; FILE_ATTRIBUTE_NORMAL (parameter 6)
    mov qword [rsp + 48], 0     ; NULL (parameter 7)
    call CreateFileA
    
    mov rbx, rax                ; rbx = hFile
    
    lea rcx, [g_LogC3]
    call File_Log
    
    cmp rbx, -1                 ; INVALID_HANDLE_VALUE
    je .done
    test rbx, rbx
    jz .done
    
    ; 3. Clear Buffer
    lea rcx, [g_ConfigBuffer]
    xor rdx, rdx
    mov r8, 2048
    call MemSet
    
    lea rcx, [g_LogC4]
    call File_Log
    
    ; 4. Read File Contents
    mov rcx, rbx                ; hFile
    lea rdx, [g_ConfigBuffer]   ; lpBuffer
    mov r8d, 2047               ; nNumberOfBytesToRead
    lea r9, [rsp + 56]          ; lpNumberOfBytesRead (safe stack slot at [rsp+56])
    mov qword [rsp + 32], 0     ; lpOverlapped = NULL (parameter 5 at [rsp+32])
    call ReadFile
    
    lea rcx, [g_LogC5]
    call File_Log
    
    mov rcx, rbx
    call CloseHandle
    
    ; 5. Verify Bytes Read
    mov r8, [rsp + 56]          ; r8 = bytes read
    test r8, r8
    jz .done
    
    ; Set null terminator at end of read data
    lea rax, [g_ConfigBuffer]
    mov byte [rax + r8], 0
    
    lea rcx, [g_LogC6]
    call File_Log
    
    ; 6. Parse loop
    lea rsi, [g_ConfigBuffer]   ; rsi = cursor pointer
    mov rbx, r8                 ; rbx = remaining bytes
    
.parse_loop:
    test rbx, rbx
    jle .done
    mov al, [rsi]
    test al, al
    jz .done
    
    cmp al, '#'                 ; Comment
    je .skip_line
    cmp al, '['                 ; Header
    je .skip_line
    
    ; Check "name" (4 bytes)
    cmp rbx, 4
    jl .check_version
    lea rcx, [rsi]
    lea rdx, [g_StrNameKey]
    mov r8, 4
    call String_Compare_N
    test rax, rax
    jnz .match_name
    
.check_version:
    ; Check "version" (7 bytes)
    cmp rbx, 7
    jl .check_wrap
    lea rcx, [rsi]
    lea rdx, [g_StrVersionKey]
    mov r8, 7
    call String_Compare_N
    test rax, rax
    jnz .match_version
    
.check_wrap:
    ; Check "wrap_screen" (11 bytes)
    cmp rbx, 11
    jl .check_enable_logging
    lea rcx, [rsi]
    lea rdx, [g_StrWrapKey]
    mov r8, 11
    call String_Compare_N
    test rax, rax
    jnz .match_wrap
    
.check_enable_logging:
    ; Check "enable_logging" (14 bytes)
    cmp rbx, 14
    jl .check_log_folder
    lea rcx, [rsi]
    lea rdx, [g_StrLogKey]
    mov r8, 14
    call String_Compare_N
    test rax, rax
    jnz .match_log
    
.check_log_folder:
    ; Check "log_folder" (10 bytes)
    cmp rbx, 10
    jl .check_enable_sound
    lea rcx, [rsi]
    lea rdx, [g_StrFolderKey]
    mov r8, 10
    call String_Compare_N
    test rax, rax
    jnz .match_folder
    
.check_enable_sound:
    ; Check "enable_sound" (12 bytes)
    cmp rbx, 12
    jl .check_difficulty
    lea rcx, [rsi]
    lea rdx, [g_StrSoundKey]
    mov r8, 12
    call String_Compare_N
    test rax, rax
    jnz .match_sound
    
.check_difficulty:
    ; Check "difficulty" (10 bytes)
    cmp rbx, 10
    jl .check_high_score
    lea rcx, [rsi]
    lea rdx, [g_StrDifficultyKey]
    mov r8, 10
    call String_Compare_N
    test rax, rax
    jnz .match_difficulty
    
.check_high_score:
    ; Check "high_score" (10 bytes)
    cmp rbx, 10
    jl .check_theme
    lea rcx, [rsi]
    lea rdx, [g_StrHighScoreKey]
    mov r8, 10
    call String_Compare_N
    test rax, rax
    jnz .match_high_score
    
.check_theme:
    ; Check "theme" (5 bytes)
    cmp rbx, 5
    jl .next_char
    lea rcx, [rsi]
    lea rdx, [g_StrThemeKey]
    mov r8, 5
    call String_Compare_N
    test rax, rax
    jnz .match_theme
    
.next_char:
    inc rsi
    dec rbx
    jmp .parse_loop
    
.skip_line:
    test rbx, rbx
    jle .parse_loop
    mov al, [rsi]
    cmp al, 10                  ; LF
    je .line_skipped
    cmp al, 13                  ; CR
    je .line_skipped
    inc rsi
    dec rbx
    jmp .skip_line
.line_skipped:
    inc rsi
    dec rbx
    test rbx, rbx
    jle .parse_loop
    cmp byte [rsi], 10          ; CR+LF check
    jne .parse_loop
    inc rsi
    dec rbx
    jmp .parse_loop

.match_name:
    add rsi, 4
    sub rbx, 4
    lea rcx, [g_ConfigGameName]
    call Parse_String_Value
    jmp .parse_loop

.match_version:
    add rsi, 7
    sub rbx, 7
    lea rcx, [g_ConfigVersion]
    call Parse_String_Value
    jmp .parse_loop

.match_wrap:
    add rsi, 11
    sub rbx, 11
    call Parse_Value
    mov [g_ConfigWrapScreen], eax
    jmp .parse_loop

.match_log:
    add rsi, 14
    sub rbx, 14
    call Parse_Value
    mov [g_ConfigEnableLogging], eax
    jmp .parse_loop

.match_folder:
    add rsi, 10
    sub rbx, 10
    lea rcx, [g_LogsFolderName]
    call Parse_String_Value
    jmp .parse_loop

.match_sound:
    add rsi, 12
    sub rbx, 12
    call Parse_Value
    mov [g_ConfigEnableSound], eax
    jmp .parse_loop

.match_difficulty:
    add rsi, 10
    sub rbx, 10
    lea rcx, [g_ConfigDifficultyName]
    call Parse_String_Value
    jmp .parse_loop

.match_high_score:
    add rsi, 10
    sub rbx, 10
    call Parse_Int
    mov [g_GameState + GameState.high_score], eax
    jmp .parse_loop

.match_theme:
    add rsi, 5
    sub rbx, 5
    lea rcx, [g_ConfigThemeName]
    call Parse_String_Value
    jmp .parse_loop

.done:
    ; Map difficulty string to integer
    lea rcx, [g_ConfigDifficultyName]
    lea rdx, [g_StrEasyKey]     ; "easy" (4 bytes)
    mov r8, 4
    call String_Compare_N
    test rax, rax
    jnz .set_easy
    
    lea rcx, [g_ConfigDifficultyName]
    lea rdx, [g_StrMediumKey]   ; "medium" (6 bytes)
    mov r8, 6
    call String_Compare_N
    test rax, rax
    jnz .set_medium
    
    lea rcx, [g_ConfigDifficultyName]
    lea rdx, [g_StrHardKey]     ; "hard" (4 bytes)
    mov r8, 4
    call String_Compare_N
    test rax, rax
    jnz .set_hard
    jmp .diff_done
    
.set_easy:
    mov dword [g_GameState + GameState.difficulty], DIFF_EASY
    jmp .diff_done
.set_medium:
    mov dword [g_GameState + GameState.difficulty], DIFF_MEDIUM
    jmp .diff_done
.set_hard:
    mov dword [g_GameState + GameState.difficulty], DIFF_HARD

.diff_done:
    lea rcx, [g_LogC8]
    call File_Log
    
    call Theme_Init
    
    lea rcx, [g_LogC9]
    call File_Log
    
    mov rsp, rbp
    pop rsi
    pop rdi
    pop rbx
    pop rbp
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Config_Save
;
; Description:
;     Saves the current configuration options and high score back to config.toml.
; -----------------------------------------------------------------------------
Config_Save:
    push rbp
    mov rbp, rsp
    push rbx
    push rsi
    push rdi
    
    ; We need to call sprintf (11 arguments).
    ; Stack alignment: 4 pushes (rbp+rbx+rsi+rdi=32) + 8 ret = 40 bytes
    ; sub rsp must make total divisible by 16: 40 + 104 = 144 → 144%16=0 ✓
    ; Stack args layout: [rsp+32..rsp+96] = 9 args (8 bytes each)
    sub rsp, 104
    
    ; Prepare boolean strings for true/false parameters
    ; wrap_screen
    lea rax, [g_StrTrue]
    cmp dword [g_ConfigWrapScreen], 0
    jnz .wrap_ok
    lea rax, [g_StrFalse]
.wrap_ok:
    mov [rsp + 32], rax         ; Parameter 5 (wrap_screen)
    
    ; enable_sound
    lea rax, [g_StrTrue]
    cmp dword [g_ConfigEnableSound], 0
    jnz .sound_ok
    lea rax, [g_StrFalse]
.sound_ok:
    mov [rsp + 40], rax         ; Parameter 6 (enable_sound)
    
    ; difficulty string
    lea rax, [g_StrMediumKey]   ; Default medium
    mov ecx, [g_GameState + GameState.difficulty]
    cmp ecx, DIFF_EASY
    je .diff_easy
    cmp ecx, DIFF_HARD
    je .diff_hard
    jmp .diff_ok
.diff_easy:
    lea rax, [g_StrEasyKey]
    jmp .diff_ok
.diff_hard:
    lea rax, [g_StrHardKey]
.diff_ok:
    mov [rsp + 48], rax         ; Parameter 7 (difficulty)
    
    ; high_score integer
    mov ecx, [g_GameState + GameState.high_score]
    movsxd rax, ecx
    mov [rsp + 56], rax         ; Parameter 8 (high_score)
    
    ; enable_logging
    lea rax, [g_StrTrue]
    cmp dword [g_ConfigEnableLogging], 0
    jnz .log_ok
    lea rax, [g_StrFalse]
.log_ok:
    mov [rsp + 64], rax         ; Parameter 9 (enable_logging)
    
    ; log_folder
    lea rax, [g_LogsFolderName]
    mov [rsp + 72], rax         ; Parameter 10 (log_folder)
    
    ; theme
    lea rax, [g_ConfigThemeName]
    mov [rsp + 80], rax         ; Parameter 11 (theme)
    
    ; First 4 parameters to sprintf:
    lea rcx, [g_ConfigBuffer]   ; Dest buffer
    lea rdx, [g_ConfigFormat]   ; Format string
    lea r8, [g_ConfigGameName]  ; game name
    lea r9, [g_ConfigVersion]   ; version
    call sprintf
    
    ; Now write the formatted buffer to config.toml
    ; 1. Open File
    lea rcx, [g_ConfigFilename]
    mov edx, 0x40000000         ; GENERIC_WRITE
    xor r8d, r8d                ; dwShareMode = 0
    xor r9d, r9d                ; NULL
    mov qword [rsp + 32], 2     ; CREATE_ALWAYS = 2
    mov qword [rsp + 40], 0x80  ; FILE_ATTRIBUTE_NORMAL
    mov qword [rsp + 48], 0     ; NULL
    call CreateFileA
    
    cmp rax, -1                 ; INVALID_HANDLE_VALUE
    je .save_done
    test rax, rax
    jz .save_done
    
    mov rbx, rax                ; rbx = hFile
    
    ; Get length of the formatted string
    lea rcx, [g_ConfigBuffer]
    call StrLen
    mov rsi, rax                ; rsi = length
    
    ; Write File Contents
    sub rsp, 48                 ; 32 shadow + 8 output bytes ptr + 8 alignment = 48 bytes
    mov rcx, rbx                ; hFile
    lea rdx, [g_ConfigBuffer]   ; lpBuffer
    mov r8d, esi                ; nNumberOfBytesToWrite
    lea r9, [rsp + 40]          ; lpNumberOfBytesWritten
    mov qword [rsp + 32], 0     ; lpOverlapped
    call WriteFile
    add rsp, 48
    
    ; Close Handle
    mov rcx, rbx
    call CloseHandle
    
.save_done:
    add rsp, 104                ; Match sub rsp, 104
    pop rdi
    pop rsi
    pop rbx
    pop rbp
    ret

section .data
    g_ConfigFilename:   db "config.toml", 0
    g_StrNameKey:       db "name", 0
    g_StrVersionKey:    db "version", 0
    g_StrWrapKey:       db "wrap_screen", 0
    g_StrLogKey:        db "enable_logging", 0
    g_StrFolderKey:     db "log_folder", 0
    g_StrSoundKey:      db "enable_sound", 0
    g_StrThemeKey:      db "theme", 0
    g_StrDifficultyKey: db "difficulty", 0
    g_StrHighScoreKey:  db "high_score", 0
    
    g_DefaultGameName:  db "Serpent Rebooted", 0
    g_DefaultVersion:   db "1.0.0", 0
    g_DefaultLogsFolder: db "logs", 0
    g_DefaultTheme:     db "system", 0
    
    g_StrEasyKey:       db "easy", 0
    g_StrMediumKey:     db "medium", 0
    g_StrHardKey:       db "hard", 0
    
    g_CfgThemeLight:    db "light", 0
    g_CfgThemeSystem:   db "system", 0
    g_StrThemeAuto:     db "auto", 0

    ; Theme key strings for runtime theme switching (game.asm MemCopy targets)
    g_StrThemeKeyDark:   db "dark", 0
    g_StrThemeKeyLight:  db "light", 0
    g_StrThemeKeySystem: db "system", 0

    g_StrTrue:          db "true", 0
    g_StrFalse:         db "false", 0
    
    g_RegThemeKeyPath:  db "Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", 0
    g_RegThemeValue:    db "AppsUseLightTheme", 0
    
    g_LogC1: db "Config_Load: Start", 13, 10, 0
    g_LogC2: db "Config_Load: Before CreateFileA", 13, 10, 0
    g_LogC3: db "Config_Load: CreateFileA done", 13, 10, 0
    g_LogC4: db "Config_Load: Before ReadFile", 13, 10, 0
    g_LogC5: db "Config_Load: ReadFile done", 13, 10, 0
    g_LogC6: db "Config_Load: Before Parse Loop", 13, 10, 0
    g_LogC7: db "Config_Load: Parse Loop done", 13, 10, 0
    g_LogC8: db "Config_Load: Before Theme_Init", 13, 10, 0
    g_LogC9: db "Config_Load: Theme_Init done", 13, 10, 0
    
    g_ConfigFormat:
        db '# SerpentASM Configuration Settings', 13, 10
        db '# Dynamically serialized and deserialized by the game engine.', 13, 10
        db 13, 10
        db '# The name of the application displayed on the Main Menu and window title bar.', 13, 10
        db 'name = "%s"', 13, 10
        db 13, 10
        db '# The current project/game version.', 13, 10
        db 'version = "%s"', 13, 10
        db 13, 10
        db '[game]', 13, 10
        db '# Enable wrap-around (infinite window borders)', 13, 10
        db '# true = wrap around screen, false = hit wall game over', 13, 10
        db 'wrap_screen = %s', 13, 10
        db 13, 10
        db '# Enable game sound effects (music, ingestion chime, steering click, death audio)', 13, 10
        db '# true = enable sound effects, false = silent execution', 13, 10
        db 'enable_sound = %s', 13, 10
        db 13, 10
        db '# Initial difficulty level of the game.', 13, 10
        db '# Options: "easy", "medium", "hard"', 13, 10
        db 'difficulty = "%s"', 13, 10
        db 13, 10
        db '# Persistent High Score recorded in the game sessions.', 13, 10
        db 'high_score = %d', 13, 10
        db 13, 10
        db '[logging]', 13, 10
        db '# Enable diagnostic file logging to document startup checkpoints and events.', 13, 10
        db 'enable_logging = %s', 13, 10
        db 13, 10
        db '# Folder to store generated log files (relative path from root).', 13, 10
        db '# Will be created dynamically if it does not exist.', 13, 10
        db 'log_folder = "%s"', 13, 10
        db 13, 10
        db '[theme]', 13, 10
        db '# Visual theme color scheme to apply to gameplay grids, scoreboard, and modals.', 13, 10
        db '# Options: "dark" (sleek dark mode), "light" (clean light mode), "system" or "auto" (extracts Windows preference)', 13, 10
        db 'theme = "%s"', 13, 10, 0

section .text

; -----------------------------------------------------------------------------
; Procedure:
;     String_Compare_N
;
; Description:
;     Compares N bytes between two strings.
;
; Parameters:
;     RCX - String 1
;     RDX - String 2
;     R8  - Byte count N
;
; Returns:
;     RAX - 1 if equal, 0 if not equal
; -----------------------------------------------------------------------------
String_Compare_N:
    xor rax, rax
.loop:
    test r8, r8
    jz .equal
    mov r9b, [rcx]
    mov r10b, [rdx]
    cmp r9b, r10b
    jne .not_equal
    inc rcx
    inc rdx
    dec r8
    jmp .loop
.equal:
    mov rax, 1
.not_equal:
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Parse_Value
;
; Description:
;     Parses assignment '=' and the boolean token value.
;     Modifies the cursors RSI and remaining counter RBX.
;
; Returns:
;     EAX - 1 for true, 0 for false
; -----------------------------------------------------------------------------
Parse_Value:
.skip_space_before:
    test rbx, rbx
    jle .fail
    mov al, [rsi]
    cmp al, ' '
    je .next_before
    cmp al, 9                   ; Tab
    je .next_before
    jmp .check_eq
.next_before:
    inc rsi
    dec rbx
    jmp .skip_space_before
    
.check_eq:
    cmp byte [rsi], '='
    jne .fail
    inc rsi
    dec rbx
    
.skip_space_after:
    test rbx, rbx
    jle .fail
    mov al, [rsi]
    cmp al, ' '
    je .next_after
    cmp al, 9
    je .next_after
    jmp .check_val
.next_after:
    inc rsi
    dec rbx
    jmp .skip_space_after
    
.check_val:
    ; Check for "true" (4 bytes)
    cmp rbx, 4
    jl .check_false
    cmp byte [rsi], 't'
    jne .check_false
    cmp byte [rsi+1], 'r'
    jne .check_false
    cmp byte [rsi+2], 'u'
    jne .check_false
    cmp byte [rsi+3], 'e'
    jne .check_false
    add rsi, 4
    sub rbx, 4
    mov eax, 1
    ret
    
.check_false:
    ; Check for "false" (5 bytes)
    cmp rbx, 5
    jl .fail
    cmp byte [rsi], 'f'
    jne .fail
    cmp byte [rsi+1], 'a'
    jne .fail
    cmp byte [rsi+2], 'l'
    jne .fail
    cmp byte [rsi+3], 's'
    jne .fail
    cmp byte [rsi+4], 'e'
    jne .fail
    add rsi, 5
    sub rbx, 5
    xor eax, eax
    ret
    
.fail:
    xor eax, eax
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Parse_String_Value
;
; Description:
;     Parses assignment '=' and a string token value (e.g. "logs" or 'logs').
;     Copies the unquoted string into the destination buffer (RCX).
;     Modifies the cursors RSI and remaining counter RBX.
;
; Parameters:
;     RCX - Destination buffer pointer
; -----------------------------------------------------------------------------
Parse_String_Value:
    push rdi
    mov rdi, rcx                ; rdi = destination buffer
    
.skip_space_before:
    test rbx, rbx
    jle .done
    mov al, [rsi]
    cmp al, ' '
    je .next_before
    cmp al, 9                   ; Tab
    je .next_before
    jmp .check_eq
.next_before:
    inc rsi
    dec rbx
    jmp .skip_space_before
    
.check_eq:
    cmp byte [rsi], '='
    jne .done
    inc rsi
    dec rbx
    
.skip_space_after:
    test rbx, rbx
    jle .done
    mov al, [rsi]
    cmp al, ' '
    je .next_after
    cmp al, 9
    je .next_after
    jmp .check_quote
.next_after:
    inc rsi
    dec rbx
    jmp .skip_space_after
    
.check_quote:
    test rbx, rbx
    jle .done
    mov al, [rsi]
    cmp al, '"'
    je .quoted_double
    cmp al, "'"
    je .quoted_single
    jmp .unquoted
    
.quoted_double:
    inc rsi
    dec rbx
.loop_double:
    test rbx, rbx
    jle .done
    mov al, [rsi]
    cmp al, '"'
    je .end_quote
    cmp al, 10
    je .done                    ; Premature end of line
    cmp al, 13
    je .done
    mov [rdi], al
    inc rdi
    inc rsi
    dec rbx
    jmp .loop_double
.end_quote:
    inc rsi                     ; Skip the closing quote
    dec rbx
    jmp .done

.quoted_single:
    inc rsi
    dec rbx
.loop_single:
    test rbx, rbx
    jle .done
    mov al, [rsi]
    cmp al, "'"
    je .end_quote_s
    cmp al, 10
    je .done
    cmp al, 13
    je .done
    mov [rdi], al
    inc rdi
    inc rsi
    dec rbx
    jmp .loop_single
.end_quote_s:
    inc rsi
    dec rbx
    jmp .done

.unquoted:
.loop_unquoted:
    test rbx, rbx
    jle .done
    mov al, [rsi]
    cmp al, ' '
    je .done
    cmp al, 9
    je .done
    cmp al, 10
    je .done
    cmp al, 13
    je .done
    cmp al, '#'
    je .done
    mov [rdi], al
    inc rdi
    inc rsi
    dec rbx
    jmp .loop_unquoted

.done:
    mov byte [rdi], 0           ; Null terminate
    pop rdi
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Parse_Int
;
; Description:
;     Parses assignment '=' and a decimal integer value.
;     Modifies the cursors RSI and remaining counter RBX.
;
; Returns:
;     EAX - Parsed integer value
; -----------------------------------------------------------------------------
Parse_Int:
.skip_space_before:
    test rbx, rbx
    jle .fail
    mov al, [rsi]
    cmp al, ' '
    je .next_before
    cmp al, 9                   ; Tab
    je .next_before
    jmp .check_eq
.next_before:
    inc rsi
    dec rbx
    jmp .skip_space_before
    
.check_eq:
    cmp byte [rsi], '='
    jne .fail
    inc rsi
    dec rbx
    
.skip_space_after:
    test rbx, rbx
    jle .fail
    mov al, [rsi]
    cmp al, ' '
    je .next_after
    cmp al, 9
    je .next_after
    jmp .parse_digits
.next_after:
    inc rsi
    dec rbx
    jmp .skip_space_after
    
.parse_digits:
    xor ecx, ecx                ; Result
.loop_digits:
    test rbx, rbx
    jle .done
    mov al, [rsi]
    cmp al, '0'
    jl .done
    cmp al, '9'
    jg .done
    
    sub al, '0'
    imul ecx, ecx, 10
    movzx edx, al
    add ecx, edx
    
    inc rsi
    dec rbx
    jmp .loop_digits
    
.done:
    mov eax, ecx
    ret
    
.fail:
    xor eax, eax
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     Theme_Init
;
; Description:
;     Initializes the color palette variables based on g_ConfigThemeName.
; -----------------------------------------------------------------------------
Theme_Init:
    push rbp
    push rbx
    mov rbp, rsp
    sub rsp, 88                 ; 88 bytes frame (keeps stack 16-byte aligned: 8 ret + 16 pushes + 88 sub = 112)
    
    ; Compare g_ConfigThemeName to "system" (6 bytes)
    lea rcx, [g_ConfigThemeName]
    lea rdx, [g_CfgThemeSystem]
    mov r8, 6
    call String_Compare_N
    test rax, rax
    jnz .check_registry_theme
    
    ; Compare g_ConfigThemeName to "auto" (4 bytes)
    lea rcx, [g_ConfigThemeName]
    lea rdx, [g_StrThemeAuto]
    mov r8, 4
    call String_Compare_N
    test rax, rax
    jnz .check_registry_theme
    
    ; Compare g_ConfigThemeName to "light" (5 bytes)
    lea rcx, [g_ConfigThemeName]
    lea rdx, [g_CfgThemeLight]
    mov r8, 5
    call String_Compare_N
    test rax, rax
    jnz .set_light
    
    jmp .set_dark
    
.check_registry_theme:
    ; RegOpenKeyExA(HKEY_CURRENT_USER, lpSubKey, 0, KEY_QUERY_VALUE, &hKey)
    lea rax, [rsp + 48]         ; Pointer to receive HKEY (hKey is at [rsp+48])
    mov [rsp + 32], rax
    mov rcx, 0xffffffff80000001 ; HKEY_CURRENT_USER
    lea rdx, [g_RegThemeKeyPath]
    xor r8d, r8d
    mov r9d, 0x0001            ; KEY_QUERY_VALUE
    call RegOpenKeyExA
    test eax, eax
    jnz .set_dark              ; Fallback to dark theme on registry failure
    
    ; RegQueryValueExA(hKey, lpValueName, NULL, NULL, lpData, lpcbData)
    mov dword [rsp + 60], 4    ; size = 4 (size is at [rsp+60])
    lea rax, [rsp + 56]        ; Pointer to receive value (AppsUseLightTheme is at [rsp+56])
    mov [rsp + 32], rax
    lea rax, [rsp + 60]        ; Pointer to size
    mov [rsp + 40], rax
    
    mov rcx, [rsp + 48]        ; hKey
    lea rdx, [g_RegThemeValue] ; "AppsUseLightTheme"
    xor r8d, r8d
    xor r9d, r9d
    call RegQueryValueExA
    mov ebx, eax               ; Save error status
    
    ; RegCloseKey(hKey)
    mov rcx, [rsp + 48]
    call RegCloseKey
    
    test ebx, ebx
    jnz .set_dark              ; Fallback on failure
    
    ; AppsUseLightTheme: 0 = Dark, 1 = Light
    mov eax, [rsp + 56]
    test eax, eax
    jz .set_dark
    
.set_light:
    mov dword [g_ColorBg], 0x00F5F5F5
    mov dword [g_ColorGrid], 0x00E0E0E0
    mov dword [g_ColorText], 0x001A1A1A
    mov dword [g_ColorAccent], 0x00E04000
    jmp .theme_done
    
.set_dark:
    mov dword [g_ColorBg], 0x00121212
    mov dword [g_ColorGrid], 0x001C1C1C
    mov dword [g_ColorText], 0x00EEEEEE
    mov dword [g_ColorAccent], 0x0000C8FF
    
.theme_done:
    add rsp, 88
    pop rbx
    pop rbp
    ret
