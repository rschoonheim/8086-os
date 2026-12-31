cpu 8086
bits 16
org 0

BUFFER_SIZE equ 64

; ============================================================
; Kernel initialization
; ============================================================

start:
    ; Bootloader enters at CS:IP = 0000:8000.
    ; Stack is already initialized at SS:SP = 0000:7C00.

    mov ax, 0x0800
    mov ds, ax                ; Kernel data segment

    mov ax, 0x0820
    mov es, ax                ; Keyboard input segment

    cld                       ; Increment SI and DI automatically

    mov si, intro
    call print

; ============================================================
; Command-line interface
; ============================================================

main:
    mov si, prompt
    call print

    call read_line

    ; Ignore empty commands.
    cmp byte [es:0], 0
    je main

    ; Check available commands.
    mov si, cmd_help
    call strcmp
    je do_help

    mov si, cmd_clear
    call strcmp
    je do_clear

    mov si, cmd_about
    call strcmp
    je do_about

    mov si, cmd_halt
    call strcmp
    je do_halt

    ; Unknown command.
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
    mov ax, 0x0003            ; Reset 80x25 text mode
    int 0x10
    jmp main

do_about:
    mov si, about_msg
    call print
    jmp main

do_halt:
    mov si, halt_msg
    call print

    cli                       ; Disable maskable interrupts

.halt:
    hlt
    jmp .halt

; ============================================================
; Read keyboard input into ES:DI
; ============================================================

read_line:
    xor di, di                ; ES:0000 = physical 0x08200

.next:
    xor ah, ah
    int 0x16                  ; BIOS: wait for keyboard input

    cmp al, 13                ; Enter
    je .done

    cmp al, 8                 ; Backspace
    je .backspace

    cmp al, 32                ; Ignore control characters
    jb .next

    cmp al, 126               ; Ignore non-printable characters
    ja .next

    cmp di, BUFFER_SIZE - 1   ; Reserve space for null terminator
    jae .next

    stosb                     ; Store AL at ES:DI, increment DI
    call putchar              ; Echo character

    jmp .next

.backspace:
    test di, di
    jz .next                  ; Nothing to delete

    dec di

    mov al, 8                 ; Move cursor left
    call putchar

    mov al, ' '               ; Erase character
    call putchar

    mov al, 8                 ; Move cursor left again
    call putchar

    jmp .next

.done:
    xor al, al
    stosb                     ; Null-terminate input string

    mov si, newline
    call print
    ret

; ============================================================
; Compare DS:SI against ES:DI
;
; Input:
;   DS:SI = command string
;   ES:0  = keyboard input
;
; Output:
;   ZF = 1 if equal
;   ZF = 0 if different
; ============================================================

strcmp:
    xor di, di

.next:
    lodsb                     ; AL = [DS:SI], increment SI
    scasb                     ; Compare AL with [ES:DI], increment DI
    jne .done

    test al, al               ; End of string?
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
    mov bx, 0x0007            ; Page 0, light gray
    mov ah, 0x0E              ; BIOS teletype output
    int 0x10
    ret

; ============================================================
; Kernel data (DS = 0x0800)
; ============================================================

intro db '8086 Command-Line Interface', 13, 10
      db 'Type "help" for available commands.', 13, 10, 13, 10, 0

prompt   db '> ', 0
newline  db 13, 10, 0
unknown  db 'Unknown command.', 13, 10, 0

cmd_help  db 'help', 0
cmd_clear db 'clear', 0
cmd_about db 'about', 0
cmd_halt  db 'halt', 0

help_msg db 'help  - List commands', 13, 10
         db 'clear - Clear screen', 13, 10
         db 'about - Kernel information', 13, 10
         db 'halt  - Halt CPU', 13, 10, 0

about_msg db '8086 real-mode kernel using segmentation.', 13, 10, 0
halt_msg  db 'System halted.', 13, 10, 0

; ============================================================
; Pad kernel to exactly one sector
; Fail assembly if the kernel exceeds 512 bytes.
; ============================================================

times 512 - ($ - $$) db 0