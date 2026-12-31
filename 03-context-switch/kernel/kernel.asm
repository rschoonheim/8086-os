cpu 8086
bits 16
org 0

BUFFER_SIZE  equ 64
PROCESS_COUNT equ 3

STACK_0 equ 0xA000
STACK_1 equ 0xB000
STACK_2 equ 0xC000

; ============================================================
; Save processor context
; ============================================================

%macro SAVE_CONTEXT 0
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp
    push ds
    push es
%endmacro

; ============================================================
; Restore processor context
; ============================================================

%macro RESTORE_CONTEXT 0
    pop es
    pop ds
    pop bp
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
%endmacro

; ============================================================
; Kernel initialization
; ============================================================

start:
    cli

    ; Normalize CS:IP to 0800:entry.
    jmp 0x0800:entry

entry:
    mov ax, 0x0800
    mov ds, ax

    mov ax, 0x0820
    mov es, ax

    xor ax, ax
    mov ss, ax
    mov sp, STACK_0

    cld

    ; Initialize Process 1.
    mov sp, STACK_1

    mov ax, process_a
    push ax                   ; Initial IP

    mov ax, 0x0202
    push ax                   ; Initial FLAGS

    SAVE_CONTEXT

    mov [process_sp + 2], sp

    ; Initialize Process 2.
    mov sp, STACK_2

    mov ax, process_b
    push ax                   ; Initial IP

    mov ax, 0x0202
    push ax                   ; Initial FLAGS

    SAVE_CONTEXT

    mov [process_sp + 4], sp

    ; Start Process 0.
    mov sp, STACK_0

    sti

    mov si, intro
    call print

; ============================================================
; Process 0 - Command-line interface
; ============================================================

main:
    mov si, prompt
    call print

    call read_line

    cmp byte [es:0], 0
    je main

    mov si, cmd_help
    call strcmp
    je do_help

    mov si, cmd_clear
    call strcmp
    je do_clear

    mov si, cmd_ps
    call strcmp
    je do_ps

    mov si, cmd_halt
    call strcmp
    je do_halt

    mov si, unknown
    call print
    jmp main

; ============================================================
; Commands
; ============================================================

do_help:
    mov si, help_msg
    call print
    jmp main

do_clear:
    mov ax, 0x0003
    int 0x10
    jmp main

do_ps:
    mov si, ps_msg
    call print
    jmp main

do_halt:
    cli

.halt:
    hlt
    jmp .halt

; ============================================================
; Process 1 - Incrementing counter
; ============================================================

process_a:
    mov ax, 0xB800
    mov es, ax

    mov al, '0'

.next:
    mov ah, 0x0A              ; Light green
    mov [es:156], ax          ; Column 78, row 0

    inc al

    cmp al, '9' + 1
    jb .yield

    mov al, '0'

.yield:
    call yield
    jmp .next

; ============================================================
; Process 2 - Decrementing counter
; ============================================================

process_b:
    mov ax, 0xB800
    mov es, ax

    mov al, '9'

.next:
    mov ah, 0x0C              ; Light red
    mov [es:158], ax          ; Column 79, row 0

    dec al

    cmp al, '0'
    jae .yield

    mov al, '9'

.yield:
    call yield
    jmp .next

; ============================================================
; Context switch - Round-robin scheduler
; ============================================================

yield:
    ; CALL has already saved the return IP.

    pushf
    cli

    SAVE_CONTEXT

    ; Select kernel data segment.
    mov ax, 0x0800
    mov ds, ax

    ; Save current process stack pointer.
    mov bx, [current_process]
    mov [process_sp + bx], sp

    ; Select next process.
    add bx, 2

    cmp bx, PROCESS_COUNT * 2
    jb .switch

    xor bx, bx

.switch:
    mov [current_process], bx

    ; Load next process stack pointer.
    mov sp, [process_sp + bx]

    RESTORE_CONTEXT

    popf
    ret

; ============================================================
; Read keyboard input into ES:DI
; ============================================================

read_line:
    xor di, di

.next:
    ; Allow other processes to execute.
    call yield

    ; Check whether a key is available.
    mov ah, 0x01
    int 0x16

    jnz .read

    ; Wait for a hardware interrupt.
    hlt
    jmp .next

.read:
    xor ah, ah
    int 0x16

    cmp al, 13
    je .done

    cmp al, 8
    je .backspace

    cmp al, 32
    jb .next

    cmp al, 126
    ja .next

    cmp di, BUFFER_SIZE - 1
    jae .next

    stosb
    call putchar

    jmp .next

.backspace:
    test di, di
    jz .next

    dec di

    mov al, 8
    call putchar

    mov al, ' '
    call putchar

    mov al, 8
    call putchar

    jmp .next

.done:
    xor al, al
    stosb

    mov si, newline
    call print
    ret

; ============================================================
; Compare DS:SI against ES:DI
; ============================================================

strcmp:
    xor di, di

.next:
    lodsb
    scasb
    jne .done

    test al, al
    jnz .next

.done:
    ret

; ============================================================
; Print a zero-terminated string at DS:SI
; ============================================================

print:
.next:
    lodsb
    test al, al
    jz .done

    call putchar
    jmp .next

.done:
    ret

; ============================================================
; Print character in AL
; ============================================================

putchar:
    mov bx, 0x0007
    mov ah, 0x0E
    int 0x10
    ret

; ============================================================
; Process table
; ============================================================

current_process dw 0

process_sp:
    dw 0                      ; Process 0
    dw 0                      ; Process 1
    dw 0                      ; Process 2

; ============================================================
; Kernel data
; ============================================================

intro     db '8086 Multitasking', 13, 10, 0

prompt    db '> ', 0
newline   db 13, 10, 0
unknown   db 'Unknown', 13, 10, 0

cmd_help  db 'help', 0
cmd_clear db 'clear', 0
cmd_ps    db 'ps', 0
cmd_halt  db 'halt', 0

help_msg  db 'help clear ps halt', 13, 10, 0

ps_msg    db '0 Shell', 13, 10
          db '1 Counter A', 13, 10
          db '2 Counter B', 13, 10, 0

; ============================================================
; Pad kernel to exactly one sector
; ============================================================

times 512 - ($ - $$) db 0