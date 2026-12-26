#!/usr/bin/env python3
"""Generate the 1024x1024 AppIcon for 清历 (QingLiCalendar) with Pillow.

Design: coral-red gradient background, warm rice-paper calendar card with an
ink-black header reading 「清历」in a Song/Serif CJK face, a 7x4 dot grid,
and one vermilion "today" highlight.

Usage: python3 tools/make_icon.py
Output: Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "Assets.xcassets", "AppIcon.appiconset", "AppIcon-1024.png")

SIZE = 1024
SCALE = 3  # draw at 3072 then downsample for crisp anti-aliased edges
W = SIZE * SCALE

FONT_CANDIDATES = [
    "/usr/share/fonts/pickle-hwp/NotoSerifCJKkr-Regular.ttf",
    "/usr/share/fonts/opentype/noto/NotoSerifCJK-Regular.ttc",
    "/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc",
    "/System/Library/Fonts/Supplemental/Songti.ttc",
]

BG_TOP = (0xE2, 0x5A, 0x4B)
BG_BOTTOM = (0xC2, 0x36, 0x2A)
PAPER = (0xFF, 0xFB, 0xF4)
INK = (0x2B, 0x2A, 0x2E)
CREAM = (0xFF, 0xF6, 0xE8)
CORAL = (0xD9, 0x48, 0x3B)
DOT = (0xCE, 0xC4, 0xB4)


def s(v):
    return int(round(v * SCALE))


def find_font(size):
    for path in FONT_CANDIDATES:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size=size)
            except OSError:
                continue
    raise SystemExit("No CJK font found for the icon text")


def rounded_mask(box, radius, bottom_box=None):
    """Mask with rounded corners; if bottom_box given, fill the bottom rectangle (square bottom)."""
    m = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle(box, radius=radius, fill=255)
    if bottom_box is not None:
        d.rectangle(bottom_box, fill=255)
    return m


def main():
    # --- Background: vertical gradient ---
    img = Image.new("RGB", (W, W), BG_TOP)
    px = img.load()
    for y in range(W):
        t = y / (W - 1)
        r = int(BG_TOP[0] + (BG_BOTTOM[0] - BG_TOP[0]) * t)
        g = int(BG_TOP[1] + (BG_BOTTOM[1] - BG_TOP[1]) * t)
        b = int(BG_TOP[2] + (BG_BOTTOM[2] - BG_TOP[2]) * t)
        for x in range(W):
            px[x, y] = (r, g, b)

    # Soft light bloom top-left
    bloom = Image.new("L", (W, W), 0)
    bd = ImageDraw.Draw(bloom)
    bd.ellipse((s(-180), s(-260), s(620), s(480)), fill=40)
    bloom = bloom.filter(ImageFilter.GaussianBlur(s(120)))
    white = Image.new("RGB", (W, W), (255, 255, 255))
    img = Image.composite(white, img, bloom.point(lambda v: int(v * 0.35)))

    # --- Card shadow ---
    card_box = (s(190), s(218), s(834), s(862))
    shadow = Image.new("L", (W, W), 0)
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle((card_box[0], card_box[1] + s(16), card_box[2], card_box[3] + s(16)),
                         radius=s(88), fill=110)
    shadow = shadow.filter(ImageFilter.GaussianBlur(s(26)))
    dark = Image.new("RGB", (W, W), (60, 12, 8))
    img = Image.composite(dark, img, shadow)

    # --- Card body (rice paper) ---
    card_mask = rounded_mask(card_box, s(88))
    paper = Image.new("RGB", (W, W), PAPER)
    img = Image.composite(paper, img, card_mask)

    # --- Header band (ink), rounded top corners only ---
    band_bottom = 412
    band_mask = rounded_mask(card_box, s(88), bottom_box=(card_box[0], s(310), card_box[2], s(band_bottom)))
    # limit to the top band: clear everything below band_bottom
    cut = ImageDraw.Draw(band_mask)
    cut.rectangle((0, s(band_bottom), W, W), fill=0)
    ink = Image.new("RGB", (W, W), INK)
    img = Image.composite(ink, img, band_mask)

    # --- Header text 「清历」---
    font = find_font(s(112))
    draw = ImageDraw.Draw(img)
    text = "清历"
    # draw glyph by glyph for a controlled letter gap
    gap = s(18)
    boxes = [draw.textbbox((0, 0), ch, font=font) for ch in text]
    widths = [b[2] - b[0] for b in boxes]
    heights = [b[3] - b[1] for b in boxes]
    total_w = sum(widths) + gap * (len(text) - 1)
    band_cy = (218 + band_bottom) / 2
    x = (W - total_w) / 2
    for ch, box, w_, h_ in zip(text, boxes, widths, heights):
        y = s(band_cy) - h_ / 2 - box[1]
        draw.text((x - box[0], y), ch, font=font, fill=CREAM)
        x += w_ + gap

    # --- Dots grid 7 columns x 4 rows ---
    cols, rows = 7, 4
    pitch_x = 78
    pitch_y = 84
    x0 = 512 - (cols - 1) / 2 * pitch_x
    y0 = 492
    for r in range(rows):
        for c in range(cols):
            cx = x0 + c * pitch_x
            cy = y0 + r * pitch_y
            draw.ellipse((s(cx - 13), s(cy - 13), s(cx + 13), s(cy + 13)), fill=DOT)

    # --- "Today" highlight: vermilion circle with soft glow ---
    hx = x0 + 3 * pitch_x
    hy = y0 + 1 * pitch_y
    glow = Image.new("L", (W, W), 0)
    gd = ImageDraw.Draw(glow)
    gd.ellipse((s(hx - 46), s(hy - 46), s(hx + 46), s(hy + 46)), fill=80)
    glow = glow.filter(ImageFilter.GaussianBlur(s(16)))
    coral_layer = Image.new("RGB", (W, W), CORAL)
    img = Image.composite(coral_layer, img, glow)

    draw = ImageDraw.Draw(img)
    # cover the dot under the highlight with paper, then draw the coral circle
    draw.ellipse((s(hx - 34), s(hy - 34), s(hx + 34), s(hy + 34)), fill=PAPER)
    draw.ellipse((s(hx - 30), s(hy - 30), s(hx + 30), s(hy + 30)), fill=CORAL)
    # tiny cream dot inside for a subtle highlight
    draw.ellipse((s(hx - 7), s(hy - 7), s(hx + 7), s(hy + 7)), fill=CREAM)

    # --- Downsample & save ---
    final = img.resize((SIZE, SIZE), Image.LANCZOS)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    final.save(OUT, "PNG", optimize=True)
    print("Wrote", OUT, os.path.getsize(OUT), "bytes")


if __name__ == "__main__":
    sys.exit(main())
