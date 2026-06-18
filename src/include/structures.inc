; =============================================================================
; File: structures.inc
; Module: Global Definitions
; Project: SerpentASM
;
; Description:
;     Defines memory layouts and size variables for game and platform structs.
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

%ifndef STRUCTURES_INC
%define STRUCTURES_INC

; -----------------------------------------------------------------------------
; Point Struct (8 bytes)
; -----------------------------------------------------------------------------
struc Point
    .x: resd 1
    .y: resd 1
endstruc

; -----------------------------------------------------------------------------
; SnakeState Struct (8208 bytes)
; -----------------------------------------------------------------------------
struc SnakeState
    .body:              resb Point_size * MAX_SNAKE_LENGTH
    .length:            resd 1
    .direction:         resd 1
    .pending_direction: resd 1
    .grow_pending:      resd 1
endstruc

; -----------------------------------------------------------------------------
; FoodState Struct (12 bytes)
; -----------------------------------------------------------------------------
struc FoodState
    .position:          resb Point_size
    .is_active:         resd 1
endstruc

; -----------------------------------------------------------------------------
; InputState Struct (512 bytes)
; -----------------------------------------------------------------------------
struc InputState
    .keys:              resb 256
    .last_keys:         resb 256
endstruc

; -----------------------------------------------------------------------------
; TimerState Struct (32 bytes)
; -----------------------------------------------------------------------------
struc TimerState
    .frequency:         resq 1
    .last_time:         resq 1
    .accumulator:       resq 1
    .step_ticks:        resq 1
endstruc

; -----------------------------------------------------------------------------
; RendererState Struct (32 bytes)
; -----------------------------------------------------------------------------
struc RendererState
    .hdc_back:          resq 1
    .hbitmap_back:      resq 1
    .hbitmap_old:       resq 1
    .width:             resd 1
    .height:            resd 1
endstruc

; -----------------------------------------------------------------------------
; WindowState Struct (16 bytes)
; -----------------------------------------------------------------------------
struc WindowState
    .hwnd:              resq 1
    .hinstance:         resq 1
endstruc

; -----------------------------------------------------------------------------
; GameState Struct (20 bytes)
; -----------------------------------------------------------------------------
struc GameState
    .state:             resd 1
    .difficulty:        resd 1
    .score:             resd 1
    .high_score:        resd 1
    .is_running:        resd 1
endstruc

; -----------------------------------------------------------------------------
; Win32 API Specific Structs (Required for API interaction)
; -----------------------------------------------------------------------------

; WNDCLASSEXA structure for RegisterClassExA (80 bytes)
struc WNDCLASSEXA
    .cbSize:            resd 1
    .style:             resd 1
    .lpfnWndProc:       resq 1
    .cbClsExtra:        resd 1
    .cbWndExtra:        resd 1
    .hInstance:         resq 1
    .hIcon:             resq 1
    .hCursor:           resq 1
    .hbrBackground:     resq 1
    .lpszMenuName:      resq 1
    .lpszClassName:     resq 1
    .hIconSm:           resq 1
endstruc

; POINT structure for MSG (8 bytes)
struc WIN32_POINT
    .x: resd 1
    .y: resd 1
endstruc

; MSG structure for GetMessage/PeekMessage (48 bytes)
struc MSG
    .hwnd:              resq 1
    .message:           resd 1
    .padding1:          resd 1 ; Alignment padding
    .wParam:            resq 1
    .lParam:            resq 1
    .time:              resd 1
    .pt:                resb WIN32_POINT_size
    .padding2:          resd 1 ; Alignment padding
endstruc

; RECT structure (16 bytes)
struc RECT
    .left:              resd 1
    .top:               resd 1
    .right:             resd 1
    .bottom:            resd 1
endstruc

; PAINTSTRUCT structure (72 bytes)
struc PAINTSTRUCT
    .hdc:               resq 1
    .fErase:            resd 1
    .rcPaint:           resb RECT_size
    .fRestore:          resd 1
    .fIncUpdate:        resd 1
    .rgbReserved:       resb 32
endstruc

%endif ; STRUCTURES_INC
