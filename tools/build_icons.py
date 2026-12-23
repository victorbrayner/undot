"""Draws the pickup icons as PNG files. Needs only the Python standard library.

Usage: python tools/build_icons.py
"""

import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUTLINE = "141617"
PALETTE = {
    "#": "b9b6aa",  # metal
    "-": "76726a",  # dark metal
    "w": "806246",  # wood
    "r": "94584a",  # rust red
    "o": "b07a45",  # orange
    "g": "6f7d57",  # olive
    "+": "c9c3b0",  # bone white
}

ICONS = {
    "pistol": """
        ########
        #######-
        ##-
        ##
    """,
    "smg": """
        ...######...
        -#########--
        -..##.-#....
        ...##..#....
        .......#....
    """,
    "shotgun": """
        ....###########
        www#-----------
        ww..-..www.....
    """,
    "flamethrower": """
        .rr.........o
        rrrr######--o
        rrrr##-....oo
        rrrr#........
        .rr..........
    """,
    "rifle": """
        .....-----......
        ......#.#.......
        www#############
        wwww#--.........
        w...#...........
    """,
    "launcher": """
        .ggggggggggg.
        ggggggggggggo
        ggggggggggggo
        ...w...-.....
        ...w...-.....
    """,
    "medkit": """
        +++++++++
        +++rrr+++
        +rrrrrrr+
        +rrrrrrr+
        +rrrrrrr+
        +++rrr+++
        +++++++++
    """,
}


def rgba(color: str, alpha: int = 255) -> bytes:
    return bytes.fromhex(color) + bytes([alpha])


def render(art: str) -> list[list[bytes]]:
    """Turns ASCII art into pixels with a 1px outline all around."""
    rows = [line.strip() for line in art.strip().splitlines()]
    width = max(map(len, rows)) + 2
    height = len(rows) + 2
    cells = {
        (x + 1, y + 1): PALETTE[char]
        for y, row in enumerate(rows)
        for x, char in enumerate(row)
        if char != "."
    }
    pixels = [[rgba(OUTLINE, 0)] * width for _ in range(height)]
    for x, y in cells:
        for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            pixels[y + dy][x + dx] = rgba(OUTLINE)
    for (x, y), color in cells.items():
        pixels[y][x] = rgba(color)
    return pixels


def write_png(path: Path, pixels: list[list[bytes]]) -> None:
    def chunk(kind: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    header = struct.pack(">IIBBBBB", len(pixels[0]), len(pixels), 8, 6, 0, 0, 0)
    body = zlib.compress(b"".join(b"\0" + b"".join(row) for row in pixels), 9)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(
        b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", body) + chunk(b"IEND", b"")
    )


if __name__ == "__main__":
    for name, art in ICONS.items():
        folder = "pickups" if name == "medkit" else "weapons/icons"
        write_png(ROOT / folder / f"{name}.png", render(art))
