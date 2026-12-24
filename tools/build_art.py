"""Draws the pickup and input icons, the font and the app icon as PNG files. Needs only the Python standard library.

Usage: python tools/build_art.py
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
    "b": "5f8a96",  # cold blue
    "i": "a9cfd6",  # ice
    "k": "66707a",  # iron
}

# Lying on the ground, but not weapons.
PICKUPS = ("medkit", "bomb", "freeze", "shield", "wipeout")
# How each player on the leaderboard aimed.
INPUTS = ("touch", "gamepad", "mouse")
ICONS = {
    "touch": """
        ...+.....
        ...+.....
        ...+++++.
        .+.+++++.
        .+++++++.
        ..++++++.
        ...++++..
    """,
    "gamepad": """
        .........
        .+++++++.
        ++-+++#++
        +---+++++
        ++-+++#++
        +++...+++
        ++.....++
    """,
    "mouse": """
        ..++.++..
        ..++.++..
        ..++.++..
        ..-----..
        ..+++++..
        ..+++++..
        ...+++...
    """,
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
    "wipeout": """
        .+++++++.
        +++++++++
        +rr+++rr+
        +rr+++rr+
        ++++-++++
        .+++++++.
        ..+-+-+..
        ..+-+-+..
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
    "bomb": """
        ......oo.
        .....w.o.
        ..kkkw...
        .kkkkkk..
        kk-kkkkk.
        k-kkkkkk.
        kkkkkkkk.
        .kkkkkk..
        ..kkkk...
    """,
    "freeze": """
        ....i....
        .i..i..i.
        ..i.i.i..
        ...bib...
        iiiiiiiii
        ...bib...
        ..i.i.i..
        .i..i..i.
        ....i....
    """,
    "shield": """
        iiiiiiiii
        ibbbibbbi
        ibbbibbbi
        iiiiiiiii
        ibbbibbbi
        .ibbibbi.
        ..ibibi..
        ...iii...
    """,
}

# Each glyph is 5x7: seven rows, top to bottom, five bits per row.
FONT = {
    "A": "0E 11 11 1F 11 11 11", "B": "1E 11 11 1E 11 11 1E", "C": "0E 11 10 10 10 11 0E",
    "D": "1E 11 11 11 11 11 1E", "E": "1F 10 10 1E 10 10 1F", "F": "1F 10 10 1E 10 10 10",
    "G": "0E 11 10 17 11 11 0F", "H": "11 11 11 1F 11 11 11", "I": "0E 04 04 04 04 04 0E",
    "J": "07 02 02 02 02 12 0C", "K": "11 12 14 18 14 12 11", "L": "10 10 10 10 10 10 1F",
    "M": "11 1B 15 15 11 11 11", "N": "11 19 15 13 11 11 11", "O": "0E 11 11 11 11 11 0E",
    "P": "1E 11 11 1E 10 10 10", "Q": "0E 11 11 11 15 12 0D", "R": "1E 11 11 1E 14 12 11",
    "S": "0F 10 10 0E 01 01 1E", "T": "1F 04 04 04 04 04 04", "U": "11 11 11 11 11 11 0E",
    "V": "11 11 11 11 11 0A 04", "W": "11 11 11 15 15 1B 11", "X": "11 11 0A 04 0A 11 11",
    "Y": "11 11 0A 04 04 04 04", "Z": "1F 01 02 04 08 10 1F",
    "0": "0E 11 13 15 19 11 0E", "1": "04 0C 04 04 04 04 0E", "2": "0E 11 01 06 08 10 1F",
    "3": "1E 01 01 0E 01 01 1E", "4": "02 06 0A 12 1F 02 02", "5": "1F 10 1E 01 01 11 0E",
    "6": "0E 10 10 1E 11 11 0E", "7": "1F 01 02 04 04 04 04", "8": "0E 11 11 0E 11 11 0E",
    "9": "0E 11 11 0F 01 01 0E",
    ".": "00 00 00 00 00 00 04", ",": "00 00 00 00 00 04 08", ":": "00 04 00 00 00 04 00",
    "!": "04 04 04 04 04 00 04", "?": "0E 11 01 06 04 00 04", "-": "00 00 00 0E 00 00 00",
    "+": "00 04 04 1F 04 04 00", "/": "01 01 02 04 08 10 10", "'": "04 04 00 00 00 00 00",
    "_": "00 00 00 00 00 00 1F",
}
# Accented capitals fill the whole 9-row cell: two rows of accent, then a shorter letter.
ACCENTED = {
    "À": "08 04 0E 11 11 1F 11 11 00", "Á": "02 04 0E 11 11 1F 11 11 00",
    "Â": "04 0A 0E 11 11 1F 11 11 00", "Ã": "0D 12 0E 11 11 1F 11 11 00",
    "Ç": "00 0E 11 10 10 10 11 0E 04", "É": "02 04 1F 10 1E 10 10 1F 00",
    "Ê": "04 0A 1F 10 1E 10 10 1F 00", "Í": "06 00 0E 04 04 04 04 0E 00",
    "Ó": "02 04 0E 11 11 11 11 0E 00", "Ô": "04 0A 0E 11 11 11 11 0E 00",
    "Õ": "0D 12 0E 11 11 11 11 0E 00", "Ú": "02 04 11 11 11 11 11 0E 00",
}
FONT_FIRST, FONT_LAST, FONT_COLUMNS = 32, 95, 16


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


def render_font() -> list[list[bytes]]:
    """Lays the glyphs out in ASCII order, then the accented ones, in 6x9 cells.

    ui/font.png.import maps the cells back to characters.
    """
    ascii_rows = (FONT_LAST - FONT_FIRST + 1) // FONT_COLUMNS
    rows = ascii_rows + 1
    pixels = [[rgba("ffffff", 0)] * (FONT_COLUMNS * 6) for _ in range(rows * 9)]
    cells = [(ord(char) - FONT_FIRST, 1, art) for char, art in FONT.items()]
    cells += [(ascii_rows * FONT_COLUMNS + i, 0, art) for i, art in enumerate(ACCENTED.values())]
    for cell, top, art in cells:
        row, column = divmod(cell, FONT_COLUMNS)
        for y, bits in enumerate(art.split()):
            for x in range(5):
                if int(bits, 16) >> (4 - x) & 1:
                    pixels[row * 9 + top + y][column * 6 + x] = rgba("ffffff")
    return pixels


def render_app_icon(size: int = 32, zoom: int = 16) -> list[list[bytes]]:
    """The lone dot surrounded by the undead, on one of the arena colors."""
    grid = [[rgba("2e3d44")] * size for _ in range(size)]

    def disc(cx: int, cy: int, radius: int, color: str) -> None:
        for y in range(max(0, cy - radius), min(size, cy + radius + 1)):
            half = int(((radius + 0.4) ** 2 - (y - cy) ** 2) ** 0.5)
            for x in range(max(0, cx - half), min(size, cx + half + 1)):
                grid[y][x] = rgba(color)

    for x, y, radius, color, shade in (
        (3, 4, 6, "7d9465", "57694a"), (28, 2, 4, "b5a262", "857644"),
        (30, 27, 8, "7f6a8a", "594a63"), (3, 28, 5, "9c5d51", "6f4038"),
        (15, 16, 7, "86b4c2", "5a8390"),
    ):
        disc(x + 1, y + 2, radius + 1, "26333a")
        disc(x, y, radius + 1, OUTLINE)
        disc(x, y, radius, shade)
        disc(x - 1, y - 1, radius - 1, color)
    return [[pixel for pixel in row for _ in range(zoom)] for row in grid for _ in range(zoom)]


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
        folder = ("pickups/icons" if name in PICKUPS else "ui/inputs" if name in INPUTS
                  else "weapons/icons")
        write_png(ROOT / folder / f"{name}.png", render(art))
    write_png(ROOT / "ui/font.png", render_font())
    write_png(ROOT / "icon.png", render_app_icon())
