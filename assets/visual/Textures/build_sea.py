"""Bake 8 looping tangent normal phases for optional fallback MaterialVariants."""
import math
from pathlib import Path
import struct
import zlib

SIZE = 128
ROOT = Path(__file__).parent


def pixel(i, j):
    a = math.tau * i / SIZE
    b = math.tau * j / SIZE
    x = 0.10*math.sin(4*a+3*b) + 0.065*math.sin(11*a-5*b) + 0.05*math.cos(21*a+4*b)
    y = 0.06*math.sin(3*a+5*b) + 0.04*math.sin(13*b-2*a) + 0.035*math.cos(10*a+17*b)
    m = math.sqrt(1+x*x+y*y)
    return bytes(round((1+v/m)*127.5) for v in (x,y,1))


def chunk(kind, data):
    return struct.pack(">I", len(data))+kind+data+struct.pack(">I", zlib.crc32(kind+data))


header = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0)
rows = [b"\0"+b"".join(pixel(i,j) for i in range(SIZE)) for j in range(SIZE)]
for phase in range(8):
    start = phase*SIZE//8
    pixels = b"".join(rows[start:]+rows[:start])
    png = b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",header)+chunk(b"IDAT",zlib.compress(pixels,9))+chunk(b"IEND",b"")
    (ROOT / f"SeaNormal{phase}.png").write_bytes(png)
