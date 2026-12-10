#!/usr/bin/env python3
"""Draw numbered red frames on a screenshot (e.g. a Web Console capture).

Each --box is "x0,y0,x1,y1" in source-image pixels. Boxes are numbered in the
order given; the number badge sits just outside the frame (left, else right).
Optional --blur boxes are pixelated first (use them to hide user names, IPs
or any other identifying detail before publishing).

Example:
  python3 tools/annotate_image.py in.png out.png \
      --box 10,60,240,400 --box 300,80,900,140 --blur 1100,10,1270,50
"""

import argparse
import sys

from PIL import Image, ImageDraw, ImageFont

RED = (220, 38, 38)
WHITE = (255, 255, 255)


def parse_box(text):
    parts = [int(float(p)) for p in text.split(",")]
    if len(parts) != 4:
        raise argparse.ArgumentTypeError(f"box needs 4 numbers: {text}")
    x0, y0, x1, y1 = parts
    return min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1)


def load_font(size):
    for path in (
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
        "/System/Library/Fonts/Helvetica.ttc",
        "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf",
    ):
        try:
            return ImageFont.truetype(path, size)
        except OSError:
            continue
    return ImageFont.load_default()


def pixelate(img, box, block=12):
    region = img.crop(box)
    w, h = region.size
    if w < 2 or h < 2:
        return
    small = region.resize((max(1, w // block), max(1, h // block)), Image.NEAREST)
    img.paste(small.resize((w, h), Image.NEAREST), box[:2])


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("input")
    ap.add_argument("output")
    ap.add_argument("--box", action="append", type=parse_box, default=[],
                    help="frame to draw: x0,y0,x1,y1 (repeatable, numbered in order)")
    ap.add_argument("--blur", action="append", type=parse_box, default=[],
                    help="area to pixelate before drawing frames (repeatable)")
    ap.add_argument("--crop", type=parse_box, help="crop to x0,y0,x1,y1 after drawing")
    ap.add_argument("--width", type=int, default=0, help="line width (default: auto)")
    ap.add_argument("--no-numbers", action="store_true", help="draw frames without badges")
    args = ap.parse_args()

    img = Image.open(args.input).convert("RGB")
    for box in args.blur:
        pixelate(img, box)

    scale = max(1, img.width // 1280)
    lw = args.width or 3 * scale
    radius = 14 * scale
    font = load_font(18 * scale)
    draw = ImageDraw.Draw(img)

    for n, (x0, y0, x1, y1) in enumerate(args.box, start=1):
        draw.rectangle((x0, y0, x1, y1), outline=RED, width=lw)
        if args.no_numbers:
            continue
        # Badge sits just outside the frame so it never hides the framed text:
        # left of the frame when there is room, otherwise right of it.
        gap = 4 * scale
        cy = min(max(radius, y0 + radius), img.height - radius)
        if x0 - 2 * radius - gap >= 0:
            cx = x0 - radius - gap
        elif x1 + 2 * radius + gap <= img.width:
            cx = x1 + radius + gap
        else:
            cx = max(radius, x0)
        draw.ellipse((cx - radius, cy - radius, cx + radius, cy + radius),
                     fill=RED, outline=WHITE, width=max(1, lw // 2))
        draw.text((cx, cy), str(n), fill=WHITE, font=font, anchor="mm")

    if args.crop:
        img = img.crop(args.crop)
    img.save(args.output, optimize=True)
    print(f"{args.output}: {img.width}x{img.height}, {len(args.box)} frames, "
          f"{len(args.blur)} blurred areas")
    return 0


if __name__ == "__main__":
    sys.exit(main())
