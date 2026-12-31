cpu 8086
bits 16
org 0                         ; Labels are offsets from DS base 0x08000.

    ; The loader enters at CS:IP = 0000:8000, with SS:SP = 0000:7C00.
    ; Relative calls still work; their return addresses use the stack in SS.
    mov ax, 0x0800
    mov ds, ax
    mov ax, 0x0810
    mov es, ax
    cld

    mov si, intro
    call print
    mov al, [sample]          ; DS:0180 -> 0x08000 + 0x0180
    call putchar

    mov si, extra
    call print
    mov al, [es:0x0080]       ; ES:0080 -> 0x08100 + 0x0080
    call putchar
    mov si, result
    call print

    cli

.halt:
    hlt
    jmp .halt

; Print a zero-terminated string at DS:SI.
print:
    .next:
        lodsb
        test al, al
        jz .done
        call putchar
        jmp .next
    .done:
        ret

putchar:
    mov bx, 0x0007            ; Display page 0, light gray
    mov ah, 0x0e
    int 0x10
    ret

intro db 'Hello, World!', 13, 10, 13, 10
      db '8086: 20-bit address bus (1 MiB), 16-bit offset (64 KiB per segment)', 13, 10
      db 'CS: code   DS: data   SS: stack   ES: extra', 13, 10
      db 'Physical address = segment * 16 + offset', 13, 10, 13, 10
      db 'DS  0800:0180 -> 08000 + 0180 = 08180 -> ', 0
extra db 13, 10, 'ES  0810:0080 -> 08100 + 0080 = 08180 -> ', 0
result db 13, 10, 'Two addresses, one byte.', 13, 10, 0

; Place a single byte exactly 0x0180 bytes into the kernel.
times 0x0180 - ($ - $$) db 0
sample db 'X'

; Fail assembly if the kernel exceeds the bootloader's one-sector read.
times 512 - ($ - $$) db 0
