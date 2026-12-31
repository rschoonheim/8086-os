
# Command-line interface (CLI)

### Starting in Qemu
```bash
./run.sh
```

## Command-line Interface

A command-line interface (CLI) is a text-based interface that allows users to interact with a computer by typing commands
using a keyboard. The computer interprets these commands, executes the corresponding instructions and displays the result
on the screen.

In this example, I implemented a simple command-line interface using the 8086 instruction set. To interact with the
keyboard and the screen, I used interrupts provided by the Basic Input/Output System (BIOS).

The following commands are available:
1. `help` - Displays a list of available commands.
2. `clear` - Clears the screen.
3. `about` - Displays information about the kernel.
4. `halt` - Halts the processor.


## BIOS Interrupts

The Basic Input/Output System (BIOS) provides a set of routines that allow software to interact with the hardware
without having to implement its own device drivers. These routines can be accessed using software interrupts.

The `INT` instruction is used to call a particular interrupt handler. Depending on the interrupt, the value stored in
the AH register determines which function will be executed.

For this implementation, I used the following BIOS interrupts:

| Interrupt | AH   | Description                         |
|-----------|------|-------------------------------------|
| `0x10`    | `0x0E` | Display a character on the screen |
| `0x10`    | `0x00` | Set the video mode                |
| `0x16`    | `0x00` | Wait for keyboard input           |

### Example

To read a character from the keyboard, I used the following instructions:

```asm
xor ah, ah
int 0x16
```

The processor waits until a key is pressed. The BIOS returns the ASCII value of the character in the AL register and
the scan code of the key in the AH register.

To display the character on the screen, I used the following instructions:

```asm
mov bx, 0x0007
mov ah, 0x0E
int 0x10
```

The character stored in the AL register is displayed at the current cursor position. The cursor automatically moves
to the next position.


## Memory Segmentation

In the [previous example](../01-segmentation), I demonstrated how different combinations of segment registers and
offsets can be used to access the same physical memory location.

In this example, I used segmentation to separate the predefined commands and messages from the input provided by
the user.

The following segment registers are used:

1. CS (Code Segment) - Contains the segment address used to execute the kernel instructions.
2. DS (Data Segment) - Used to access predefined commands and messages.
3. SS (Stack Segment) - Used to store return addresses when calling subroutines.
4. ES (Extra Segment) - Used to store keyboard input.

The bootloader loads the kernel at the physical memory address `0x08000`. Since the kernel occupies a single sector
of 512 bytes (`0x0200`), the first available memory address directly after the kernel is `0x08200`.

To initialize the data segment and the extra segment, I used the following instructions:

```asm
mov ax, 0x0800
mov ds, ax

mov ax, 0x0820
mov es, ax
```

Using the formula described in the previous example, the physical addresses are calculated as follows:

    DS: 0x0800 * 16 + 0x0000 = 0x08000
    ES: 0x0820 * 16 + 0x0000 = 0x08200

This allows me to store keyboard input directly after the kernel without overwriting its instructions or predefined
messages, as long as the input remains within the allocated buffer.


## Keyboard Input Buffer

A buffer is a region of memory used to temporarily store data. In this implementation, I reserved 64 bytes of memory
to store the characters entered by the user.

The DI (Destination Index) register is used as an offset within the extra segment. Initially, the value of the DI
register is set to zero.

```asm
xor di, di
```

Each time a printable character is entered, the character is stored in memory using the `STOSB` (Store String Byte)
instruction.

```asm
stosb
```

This instruction stores the value of the AL register at the memory location specified by ES:DI. Since the direction
flag was cleared using the `CLD` instruction, the DI register is automatically incremented after each operation.

### Example

When the user enters the command `help` and presses Enter, the following values are stored in memory:

| Logical Address | Physical Address | Hexadecimal Value | Character |
|-----------------|------------------|-------------------|-----------|
| `0820:0000`     | `0x08200`        | `0x68`            | h         |
| `0820:0001`     | `0x08201`        | `0x65`            | e         |
| `0820:0002`     | `0x08202`        | `0x6C`            | l         |
| `0820:0003`     | `0x08203`        | `0x70`            | p         |
| `0820:0004`     | `0x08204`        | `0x00`            | NULL      |

The last byte contains a null terminator (`0x00`), which indicates the end of the string. This technique is known
as null-terminated strings.

Since one byte is reserved for the null terminator, the maximum number of characters that can be entered is 63.

The following special characters are handled separately:
1. Enter (`0x0D`) - Terminates the string and starts processing the command.
2. Backspace (`0x08`) - Removes the last character from the input.


## String Comparison

The 8086 processor provides several instructions specifically designed to perform operations on strings. These
instructions make use of the SI (Source Index) and DI (Destination Index) registers in combination with the DS
and ES segment registers.

For this implementation, I used the following string instructions:

| Instruction | Description       | Operation             |
|-------------|-------------------|-----------------------|
| `LODSB`     | Load String Byte  | AL = [DS:SI]          |
| `STOSB`     | Store String Byte | [ES:DI] = AL          |
| `SCASB`     | Scan String Byte  | Compare AL to [ES:DI] |

To determine which command was entered by the user, I implemented a subroutine called `strcmp`. This subroutine
compares a predefined string stored in the data segment with the user input stored in the extra segment.

```asm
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
```

First, the `LODSB` instruction loads a character from the memory location specified by DS:SI into the AL register.
The `SCASB` instruction then compares this character with the character stored at the memory location specified by ES:DI.

Both instructions automatically increment their corresponding index registers because the direction flag is cleared.

If the characters are different, the comparison stops. Otherwise, the next characters are compared until the null
terminator is reached.

The result of the comparison is determined by the Zero Flag (ZF) in the FLAGS register.

1. ZF = 1 - Both strings are equal.
2. ZF = 0 - Both strings are different.

### Example

To determine whether the user entered the command `help`, I used the following instructions:

```asm
mov si, cmd_help
call strcmp
je do_help
```

The predefined command is stored in the data segment as a null-terminated string.

```asm
cmd_help db 'help', 0
```

If both strings are equal, the Zero Flag is set and the `JE` (Jump if Equal) instruction transfers execution to
the `do_help` label.

As you can see, the combination of segmentation and string instructions allows us to compare strings stored at
different memory locations without having to calculate their physical addresses manually.


## Command Loop

The command-line interface continuously waits for input from the user. After executing a command, the processor
returns to the beginning of the command loop.

The following steps are repeated:
1. Display the command prompt (`>`).
2. Wait for keyboard input.
3. Store the entered characters in the input buffer.
4. Compare the input with the available commands.
5. Execute the corresponding instructions.
6. Return to the beginning of the command loop.

If the entered command does not match any of the predefined commands, an error message is displayed.

### Example

```text
8086 Command-Line Interface
Type "help" for available commands.

> help
help  - List commands
clear - Clear screen
about - Kernel information
halt  - Halt CPU
> about
8086 real-mode kernel using segmentation.
> hello
Unknown command.
> halt
System halted.
```

The `halt` command is an exception to the command loop. Instead of returning to the beginning of the loop, the
processor executes the following instructions:

```asm
cli

.halt:
    hlt
    jmp .halt
```

The `CLI` (Clear Interrupt Flag) instruction disables maskable hardware interrupts. The `HLT` (Halt) instruction
then places the processor in a halted state.

The jump instruction ensures that the processor returns to the halted state if execution is resumed after an
interrupt.