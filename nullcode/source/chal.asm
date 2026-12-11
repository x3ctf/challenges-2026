;;; SPDX-FileCopyrightText: 2026 xtea418
;;;
;;; SPDX-License-Identifier: GPL-3.0-or-later

; TL;DR, your shellcode gets read onto an rwx-page
; only printable ascii and \x00s are allowed in there
; Your shellcode can be UP TO 39 bytes. Not more :p

SECTION .text
global _start

; number of bytes read from stdin for shellcode
%define GLOF             39


; this might not be all that stable
; but surely it will just work
%define SYS_prctl       157
%define PR_GET_AUXV     0x41555856
%define AT_RANDOM       0x108

%define SYS_mmap        9
%define SYS_munmap      11
%define SYS_exit        60


%define EXE_START       0x400000
%define EXE_SZ          0x2000

_start:
        mov eax, SYS_prctl
        mov edi, PR_GET_AUXV
        mov rsi, rsp
        mov edx, 0x1000
        syscall

        mov rdi, [rsp+AT_RANDOM]
        mov edi, dword [rdi]
        shr edi, 12
        shl rdi, 12

        mov eax, SYS_mmap
        mov esi, 0x1000
        mov edx, 7
        mov r10d, 0x22
        syscall

        ; store addr to user shellcode
        mov r12, rdi

        mov rdi, [rsp+AT_RANDOM]
        mov rdi, [rdi]

        ; don't worry about it
        rol rdi, 39
        shr rdi, 33
        shl rdi, 16

        mov eax, SYS_mmap
        syscall

        ; store cleanup/executor addr
        mov r13, rdi 

        ; read the shellcode
        mov rsi, r12
        mov edx, GLOF
        xor edi, edi
        xor eax, eax 
        syscall

        ; validate the shellcode
        mov ecx, GLOF
validate:
        mov al, [rsi]
        ; null bytes are allowed :3
        test al, al
        jz next

        ; let's not put anything unprintable in there
        sub al, 0x20
        cmp al, 0x5e
        ja abort

next:
        inc rsi
        loop validate

        jmp final

final:
        ; copy over cleanup code
        lea rsi, [cleanup] 
        mov rdi, r13
        mov ecx, end-cleanup
        cld
        rep movsb

        ; setup jump into user shellcode
        mov qword [r13+end-cleanup], r12
        jmp r13

abort:
        mov eax, SYS_exit
        mov edi, 1
        syscall

cleanup:
        mov eax, SYS_munmap
        mov rdi, EXE_START
        mov rsi, EXE_SZ
        syscall

        ; cleanup
        xor esp, esp
        xor ecx, ecx
        xor eax, eax
        xor edx, edx
        xor edi, edi
        xor esi, esi
        xor r10d, r10d
        xor r11d, r11d
        xor r12d, r12d
        xor r13d, r13d

        ; jump into the user shellcode
        jmp [rel end]
end:
