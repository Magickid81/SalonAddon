"""Convert the supplied rose crop to native WoW BLP2 with prefiltered mipmaps."""
from pathlib import Path
import struct
import zlib

ROOT = Path(__file__).resolve().parents[1]
MEDIA = ROOT / "addon" / "SalonAddon" / "Media"
source = (MEDIA / "RoseIcon.tga").read_bytes()
width, height = struct.unpack_from("<HH", source, 12)
assert (width, height) == (128, 128) and source[2] == 2 and source[16:18] == bytes([32, 40])
assert len(source) == 18 + width * height * 4


def half(pixels, size):
    result = bytearray()
    for y in range(0, size, 2):
        for x in range(0, size, 2):
            neighbors = [(y * size + x) * 4, (y * size + x + 1) * 4,
                         ((y + 1) * size + x) * 4, ((y + 1) * size + x + 1) * 4]
            result.extend((sum(pixels[offset + c] for offset in neighbors) + 2) // 4 for c in range(4))
    return bytes(result)


def blp(path, pixels, size):
    levels = [pixels]
    dimension = size
    while dimension > 1:
        levels.append(half(levels[-1], dimension))
        dimension //= 2
    offsets, lengths = [0] * 16, [0] * 16
    position = 148 + 1024
    for i, level in enumerate(levels):
        offsets[i], lengths[i] = position, len(level)
        position += len(level)
    header = struct.pack("<4sIBBBBII16I16I", b"BLP2", 1, 3, 8, 2, 1, size, size, *offsets, *lengths)
    path.write_bytes(header + bytes(1024) + b"".join(levels))


def preview(path, pixels, size):
    def chunk(tag, body):
        return struct.pack(">I", len(body)) + tag + body + struct.pack(">I", zlib.crc32(tag + body) & 0xFFFFFFFF)
    rgba = bytes(channel for i in range(0, len(pixels), 4)
                 for channel in (pixels[i + 2], pixels[i + 1], pixels[i], pixels[i + 3]))
    rows = b"".join(b"\0" + rgba[i:i + size * 4] for i in range(0, len(rgba), size * 4))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(rows)) + chunk(b"IEND", b""))


pixels = source[18:]
blp(MEDIA / "RoseHeader.blp", pixels, 128)
small = half(half(pixels, 128), 64)
blp(MEDIA / "RoseMinimap.blp", small, 32)
artifacts = ROOT / "artifacts"
artifacts.mkdir(exist_ok=True)
preview(artifacts / "RoseMinimap-preview.png", small, 32)
