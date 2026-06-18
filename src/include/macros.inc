; =============================================================================
; File: macros.inc
; Module: Global Definitions
; Project: SerpentASM
;
; Description:
;     Provides macros for debugging assertions and stack frame helpers.
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

%ifndef MACROS_INC
%define MACROS_INC

; -----------------------------------------------------------------------------
; Assert Pointer is Not Null (Debug Mode Only)
; -----------------------------------------------------------------------------
%macro ASSERT_NOT_NULL 2
    %ifdef DEBUG
        test %1, %1
        jnz %%assert_ok
        
        ; Assertion failed - display error message and exit
        sub rsp, 32             ; Shadow space
        xor rcx, rcx            ; HWND (NULL)
        lea rdx, [%2]           ; lpText
        lea r8, [g_ErrTitle]    ; lpCaption
        mov r9d, 0x00000010     ; uType (MB_ICONHAND / MB_OK)
        call MessageBoxA
        
        mov ecx, 1              ; Exit code
        call ExitProcess
        add rsp, 32             ; (unreachable but for completeness)
    %%assert_ok:
    %endif
%endmacro

; -----------------------------------------------------------------------------
; Assert Condition is True (Debug Mode Only)
; -----------------------------------------------------------------------------
%macro ASSERT_TRUE 3
    %ifdef DEBUG
        cmp %1, %2
        je %%assert_ok
        
        sub rsp, 32
        xor rcx, rcx
        lea rdx, [%3]
        lea r8, [g_ErrTitle]
        mov r9d, 0x00000010
        call MessageBoxA
        
        mov ecx, 1
        call ExitProcess
        add rsp, 32
    %%assert_ok:
    %endif
%endmacro

%endif ; MACROS_INC
