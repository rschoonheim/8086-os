# Segmentation

### Starting in Qemu
```bash
./run.sh
```

## Addressable Memory

8086 is a 16-bit processor, which means that it has limited addressable memory space. The maximum amount of memory that
can be addressed directly is 64 KB (2^16 bytes). However, the 8086 uses a technique called segmentation to increase the 
addressable memory space to 1 MB (2^20 bytes). Segmentation allows the processor to divide memory into smaller blocks, 
called segments, which can be addressed independently using a combination of segment registers and offsets.

Segment registers are used to hold the base addresses of particular segments in memory. We can select a value in a segment
using the segment register and a 16-bit offset value. The physical address is calculated using the formula:

```
Physical Address = (Segment Register Value * 16) + Offset
```
The following segment registers were available in the 8086 processor:
1. CS (Code Segment),
2. DS (Data Segment),
3. SS (Stack Segment),
4. ES (Extra Segment)


## Overlapping Segments

Early implementations of segmentation allowed segments to overlap, which means that the same physical memory location could
be accessed using different segment registers and offsets. This property of segmentation can be useful in certain scenarios, such as when multiple segments need to share the same data or code.

### Example

![.pictures/segments.png](.pictures/segments.png)


First, I stored the character `X` at the physical memory address `0x08180`. To access this memory location, I used the following combinations of segment registers and offsets:

- DS (Data Segment) = `0x0800` with an offset of `0x0180`.
- ES (Extra Segment) = `0x0810` with an offset of `0x0080`.

Using the formula described above, the physical addresses are calculated as follows:

    DS: 0x0800 * 16 + 0x0180 = 0x08180
    ES: 0x0810 * 16 + 0x0080 = 0x08180

As you can see, both combinations result in the same physical address, even though the segment registers and offsets have different values. This demonstrates an interesting property of segmentation in the 8086 CPIU: segments can overlap, which means that the same memory location can be accessed through multiple logical addresses (segment:offset).

