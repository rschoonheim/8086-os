#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

mkdir -p target
nasm -f bin bootloader/boot.asm -o target/boot.bin
nasm -f bin kernel/kernel.asm -o target/kernel.bin
cat target/boot.bin target/kernel.bin > target/os.img
truncate -s 1440K target/os.img

exec qemu-system-i386 -cpu 486 -boot order=a \
    -drive file=target/os.img,format=raw,if=floppy "$@"
