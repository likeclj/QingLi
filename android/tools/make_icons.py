#!/usr/bin/env python3
"""Generate Android launcher icons for 清历 (QingLiCalendar Android).

Source artwork: the iOS 清历 AppIcon (1024x1024, warm rice-paper calendar card
with the ink 「历」 glyph and coral rings) — `tools/app-icon-source.png`.

Outputs (under app/src/main/res):
  mipmap-{m,h,xh,xxh,xxxh}dpi/ic_launcher.png            legacy square (rounded corner mask)
  mipmap-{m,h,xh,xxh,xxxh}dpi/ic_launcher_round.png      legacy round (circle mask)
  mipmap-{m,h,xh,xxh,xxxh}dpi/ic_launcher_foreground.png adaptive foreground (108dp canvas,
                                                         artwork at 88% so it stays inside the
                                                         66dp safe zone; background blends with
                                                         @color/ic_launcher_background #F9F6F0)

Usage: python3 tools/make_icons.py [source.png]
"""
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
RES = os.path.join(HERE, "..", "app", "src", "main", "res")
DEFAULT_SRC = os.path.join(HERE, "app-icon-source.png")

PAPER = (0xF9, 0xF6, 0xF0)  # sampled from the iOS icon background

LEGACY = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
FOREGROUND = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}

SS = 4  # supersampling factor for crisp anti-aliased masks


def rounded_mask(size, radius_ratio):
    big = size * SS
    m = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle((0, 0, big - 1, big - 1), radius=int(round(big * radius_ratio)), fill=255)
    return m.resize((size, size), Image.LANCZOS)


def circle_mask(size):
    big = size * SS
    m = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(m)
    d.ellipse((0, 0, big - 1, big - 1), fill=255)
    return m.resize((size, size), Image.LANCZOS)


def main():
    src_path = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_SRC
    src = Image.open(src_path).convert("RGB")
    # center-crop to square just in case
    side = min(src.size)
    if src.size != (side, side):
        left = (src.width - side) // 2
        top = (src.height - side) // 2
        src = src.crop((left, top, left + side, top + side))

    for bucket, size in LEGACY.items():
        folder = os.path.join(RES, f"mipmap-{bucket}")
        os.makedirs(folder, exist_ok=True)

        base = src.resize((size, size), Image.LANCZOS).convert("RGBA")

        # legacy square with iOS-like rounded corners
        sq = base.copy()
        sq.putalpha(rounded_mask(size, 0.225))
        sq.save(os.path.join(folder, "ic_launcher.png"), "PNG", optimize=True)

        # legacy round
        rd = base.copy()
        rd.putalpha(circle_mask(size))
        rd.save(os.path.join(folder, "ic_launcher_round.png"), "PNG", optimize=True)

        # adaptive foreground: 108dp canvas, artwork at 88% centered on matching paper
        fg_size = FOREGROUND[bucket]
        canvas = Image.new("RGB", (fg_size, fg_size), PAPER)
        art = int(round(fg_size * 0.88))
        scaled = src.resize((art, art), Image.LANCZOS)
        off = (fg_size - art) // 2
        canvas.paste(scaled, (off, off))
        canvas.save(os.path.join(folder, "ic_launcher_foreground.png"), "PNG", optimize=True)
        print(f"mipmap-{bucket}: legacy {size}px, foreground {fg_size}px")


if __name__ == "__main__":
    main()
