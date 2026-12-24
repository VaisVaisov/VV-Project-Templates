#!/usr/bin/env python3
"""Cut flat ROM images for the emulator out of Espressif's published ROM ELFs.

Usage: esp-rom.py <chip> <rom.elf> <out_dir>
"""
import struct
import sys
from pathlib import Path

# name: (start, size) of each memory window the emulator loads.
WINDOWS = {
    "esp32s2": {"rom": (0x40000000, 0x20000), "drom": (0x3FFA0000, 0x10000), "rom_data": (0x3FFFE000, 0x2000)},
    "esp32s3": {"rom": (0x40000000, 0x60000), "drom": (0x3FF00000, 0x20000)},
    "esp32c3": {"rom": (0x40000000, 0x60000), "drom": (0x3FF00000, 0x20000)},
    "esp32c6": {"rom": (0x40000000, 0x50000)},
}

# Data RAM of the chips whose ROM startup copies .data out of the ROM image.
DATA_RAM = {"esp32s3": (0x3FC88000, 0x3FD00000), "esp32c3": (0x3FC80000, 0x3FCE0000)}


def pieces(elf):
    """Yield (address, bytes): loadable segments first, then plain sections."""
    phoff, shoff = struct.unpack_from("<II", elf, 28)
    phentsize, phnum, shentsize, shnum = struct.unpack_from("<HHHH", elf, 42)
    for i in range(phnum):
        kind, offset, vaddr, _, filesz = struct.unpack_from("<IIIII", elf, phoff + i * phentsize)
        if kind == 1 and filesz:  # PT_LOAD
            yield vaddr, elf[offset : offset + filesz]
    yield from pieces_of_sections(elf)


def pieces_of_sections(elf):
    shoff = struct.unpack_from("<I", elf, 32)[0]
    shentsize, shnum = struct.unpack_from("<HH", elf, 46)
    for i in range(shnum):
        _, kind, _, addr, offset, size = struct.unpack_from("<IIIIII", elf, shoff + i * shentsize)
        if kind == 1 and addr and size:  # SHT_PROGBITS
            yield addr, elf[offset : offset + size]


def fill_copy_sources(rom, rom_base, source, ram):
    """Put the initial values of .data where the ROM's own copy loop reads them.

    The ROM holds a table of (ram_start, ram_end, rom_source, 0) entries. Some of
    the source values exist only in ELF sections that no segment loads, so a
    plain image would make the ROM copy zeroes over its pointers. The method
    follows LabWired's make_esp32s3_rom_bins.py (MIT, github.com/w1ne/labwired-core).
    """
    sections = sorted(pieces_of_sections(source))
    low, high = ram
    at = 0
    while at + 16 <= len(rom):
        start, end, src, zero = struct.unpack_from("<4I", rom, at)
        if not (low <= start <= end < high and rom_base <= src < rom_base + len(rom)
                and zero == 0 and end - start < 0x10000):
            at += 4
            continue
        values = bytearray(end - start)
        for address, data in sections:
            for i in range(max(address, start), min(address + len(data), end)):
                values[i - start] = data[i - address]
        if any(values):
            offset = src - rom_base
            count = min(len(values), len(rom) - offset)
            rom[offset : offset + count] = values[:count]
        at += 16


def main():
    chip, source, out = sys.argv[1], Path(sys.argv[2]).read_bytes(), Path(sys.argv[3])
    if source[:4] != b"\x7fELF":
        raise SystemExit(f"{sys.argv[2]}: not an ELF file")
    out.mkdir(parents=True, exist_ok=True)
    for name, (start, size) in WINDOWS[chip].items():
        image = bytearray(size)
        # Earlier pieces win: a section only fills what no segment has covered.
        filled = bytearray(size)
        for address, data in pieces(source):
            for at in range(max(address, start), min(address + len(data), start + size)):
                if not filled[at - start]:
                    image[at - start] = data[at - address]
                    filled[at - start] = 1
        if name == "rom" and chip in DATA_RAM:
            fill_copy_sources(image, start, source, DATA_RAM[chip])
        (out / f"{chip}_{name}.bin").write_bytes(image)


if __name__ == "__main__":
    main()
