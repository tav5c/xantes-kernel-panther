#!/usr/bin/env python3
"""Splice a freshly built Image.lz4 into a Pixel boot image, preserving the tail.

The base boot image keeps its 64 MiB size, its embedded AVB0 vbmeta struct and
its AVB footer. The region between the header and the first page after the
original kernel is rewritten, plus any zero padding that follows the kernel.
Everything from the first page at or after the first nonzero byte past the
original kernel is copied from the base image unchanged, so the signature is
never zeroed.

The new kernel must fit inside that zero padding. The script refuses to
overwrite a single nonzero byte.

Usage:
    splice-keep-tail.py <base-boot.img> <Image.lz4> <out-boot.img>
"""

import struct
import sys

KERNEL_OFFSET = 4096
PAGE = 4096
MAGIC = b"ANDROID!"
# Android bootloaders decompress the legacy LZ4 block format, not the modern
# LZ4 frame format. A frame blob (04 22 4d 18) is accepted by this script but
# never boots, so reject it here.
LEGACY_LZ4 = b"\x02\x21\x4c\x18"


def align_up(value: int) -> int:
    return (value + PAGE - 1) // PAGE * PAGE


def main() -> int:
    if len(sys.argv) != 4:
        print(__doc__.strip(), file=sys.stderr)
        return 2

    base_path, kernel_path, out_path = sys.argv[1:4]

    with open(base_path, "rb") as fh:
        data = bytearray(fh.read())
    with open(kernel_path, "rb") as fh:
        kernel = fh.read()

    if data[:8] != MAGIC:
        print(f"not a boot image: {base_path}", file=sys.stderr)
        return 1

    if kernel[:4] != LEGACY_LZ4:
        print(
            f"not legacy LZ4 (expected 02 21 4c 18, got {kernel[:4].hex()}): "
            f"{kernel_path}",
            file=sys.stderr,
        )
        return 1

    old_kernel_size = struct.unpack_from("<I", data, 8)[0]
    ramdisk_size = struct.unpack_from("<I", data, 12)[0]
    old_kernel_end = KERNEL_OFFSET + old_kernel_size + ramdisk_size

    # The tail is preserved from the first page at or after the first nonzero
    # byte following the original kernel. Zero padding between the two may be
    # reclaimed for a larger kernel; real data (AVB0 vbmeta, AVBf footer) may
    # not.
    first_data = old_kernel_end
    while first_data < len(data) and data[first_data] == 0:
        first_data += 1
    tail_start = align_up(first_data)
    if tail_start < align_up(old_kernel_end):
        tail_start = align_up(old_kernel_end)

    end = KERNEL_OFFSET + len(kernel)
    if end > tail_start:
        print(
            f"kernel too large: ends at {end}, tail starts at {tail_start} "
            f"(max {tail_start - KERNEL_OFFSET} bytes)",
            file=sys.stderr,
        )
        return 1

    # Never overwrite nonzero bytes that the base image carries between the
    # original kernel end and the new kernel end.
    stolen = data[old_kernel_end:end]
    if stolen.count(0) != len(stolen):
        offset = old_kernel_end + next(i for i, b in enumerate(stolen) if b)
        print(
            f"refusing to overwrite nonzero byte at offset {offset}",
            file=sys.stderr,
        )
        return 1

    struct.pack_into("<I", data, 8, len(kernel))
    data[KERNEL_OFFSET:end] = kernel
    data[end:tail_start] = b"\x00" * (tail_start - end)

    with open(out_path, "wb") as fh:
        fh.write(data)

    print(
        f"{out_path}: kernel {old_kernel_size} -> {len(kernel)} bytes, "
        f"tail preserved from {tail_start}, image {len(data)} bytes"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
