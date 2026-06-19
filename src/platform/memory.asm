; =============================================================================
; File: memory.asm
; Module: Platform Core
; Project: SerpentASM
;
; Description:
;     Provides low-level memory utility routines.
;
; Responsibilities:
;     - Memory copy (MemCopy)
;     - Memory set (MemSet)
;
; Copyright (c) 2026 Muhammad Fiaz
; Licensed under the MIT License.
; =============================================================================

; -----------------------------------------------------------------------------
; Procedure:
;     MemCopy
;
; Description:
;     Copies count bytes from source to destination.
;
; Parameters:
;     RCX - Destination pointer (void*)
;     RDX - Source pointer (const void*)
;     R8  - Byte count (size_t)
;
; Returns:
;     RAX - Pointer to destination
;
; Clobbers:
;     None (Non-volatile registers RDI and RSI are preserved)
;
; Complexity:
;     O(n)
;
; Notes:
;     Uses x86-64 block transfer instructions for efficiency.
; -----------------------------------------------------------------------------
MemCopy:
    push rdi
    push rsi
    
    cld                     ; Clear direction flag to ensure forward copy
    mov rdi, rcx            ; Destination
    mov rsi, rdx            ; Source
    mov rcx, r8             ; Length
    
    rep movsb               ; Copy RCX bytes from RSI to RDI
    
    mov rax, rdi            ; Return original destination
    
    pop rsi
    pop rdi
    ret

; -----------------------------------------------------------------------------
; Procedure:
;     MemSet
;
; Description:
;     Fills destination block with character value.
;
; Parameters:
;     RCX - Destination pointer (void*)
;     RDX - Value to set (int, lowest byte used)
;     R8  - Byte count (size_t)
;
; Returns:
;     RAX - Pointer to destination
;
; Clobbers:
;     None (Non-volatile RDI is preserved)
;
; Complexity:
;     O(n)
;
; Notes:
;     Fills memory using high-speed block storage.
; -----------------------------------------------------------------------------
MemSet:
    push rdi
    
    cld                     ; Clear direction flag
    mov rdi, rcx            ; Destination
    mov al, dl              ; Value
    mov rcx, r8             ; Length
    
    rep stosb               ; Set RCX bytes to AL starting at RDI
    
    mov rax, rdi            ; Return destination
    
    pop rdi
    ret
