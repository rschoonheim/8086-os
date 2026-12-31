cpu 8086
bits 16
org 0x7c00

    cli
    xor ax, ax
    mov ss, ax
    mov sp, 0x7c00
    mov es, ax
    sti

    ; Read sector 2 from the BIOS boot drive (DL) into 0000:8000.
    mov bx, 0x8000
    mov ax, 0x0201
    mov cx, 2
    xor dh, dh
    int 0x13
    jc disk_error
    jmp 0x0000:0x8000

disk_error:
    mov ax, 0x0e45            ; BIOS teletype: 'E'
    mov bx, 0x0007
    int 0x10
    cli

.halt:
    hlt
    jmp .halt

times 510 - ($ - $$) db 0
dw 0xaa55
