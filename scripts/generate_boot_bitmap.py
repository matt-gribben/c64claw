#!/usr/bin/env python3
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "src" / "generated"
OUT_DIR.mkdir(parents=True, exist_ok=True)

LOGICAL_WIDTH = 160
HEIGHT = 200
CELL_COLS = 40
CELL_ROWS = 25

BG = 0
WHITE = 1
LIGHT_RED = 2
BLACK = 3

SVG_TO_COLOR = {
    "#f5fbff": WHITE,
    "#ff4f40": LIGHT_RED,
    "#ff775f": LIGHT_RED,
    "#3a0a0d": BLACK,
    "#081016": BLACK,
}


def draw_scaled_text(base: Image.Image, text: str, y: int, scale_x: int, scale_y: int, color: int) -> None:
    font = ImageFont.load_default()
    tmp = Image.new("1", (200, 24), 0)
    draw = ImageDraw.Draw(tmp)
    draw.text((0, 0), text, fill=1, font=font)
    bbox = tmp.getbbox()
    if not bbox:
        return
    tmp = tmp.crop(bbox)
    tmp = tmp.resize((tmp.width * scale_x, tmp.height * scale_y), Image.Resampling.NEAREST)
    x = (LOGICAL_WIDTH - tmp.width) // 2
    for yy in range(tmp.height):
        for xx in range(tmp.width):
            if tmp.getpixel((xx, yy)):
                base.putpixel((x + xx, y + yy), color)


image = Image.new("P", (LOGICAL_WIDTH, HEIGHT), BG)

root = ET.parse(ROOT / "build" / "pixel-lobster.svg").getroot()


def walk(elem, inherited_fill=None):
    fill = elem.attrib.get("fill", inherited_fill)
    if elem.tag.endswith("rect") and fill not in (None, "none"):
        color = SVG_TO_COLOR.get(fill)
        if color is not None:
            x = int(elem.attrib.get("x", "0"))
            y = int(elem.attrib.get("y", "0"))
            w = int(elem.attrib.get("width", "0"))
            h = int(elem.attrib.get("height", "0"))
            scale = 5
            origin_x = (LOGICAL_WIDTH - 16 * scale) // 2
            origin_y = 18
            for yy in range(y * scale, (y + h) * scale):
                for xx in range(x * scale, (x + w) * scale):
                    image.putpixel((origin_x + xx, origin_y + yy), color)
    for child in elem:
        walk(child, fill)


walk(root)

draw_scaled_text(image, "OPENCLAW", 122, 2, 4, WHITE)
draw_scaled_text(image, "CLAWDBOT TERMINAL", 158, 1, 2, LIGHT_RED)

bitmap = bytearray(8000)
for y in range(HEIGHT):
    row_base = (y // 8) * 320 + (y % 8)
    for cell_x in range(CELL_COLS):
        byte = 0
        for px in range(4):
            color = image.getpixel((cell_x * 4 + px, y)) & 0x03
            byte |= color << (6 - 2 * px)
        bitmap[row_base + cell_x * 8] = byte

screen = bytes([0x1A] * 1000)
colorram = bytes([0x00] * 1000)

(OUT_DIR / "boot_bitmap.bin").write_bytes(bitmap)
(OUT_DIR / "boot_screen.bin").write_bytes(screen)
(OUT_DIR / "boot_colorram.bin").write_bytes(colorram)
