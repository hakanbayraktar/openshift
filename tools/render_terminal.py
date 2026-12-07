#!/usr/bin/env python3
"""Render a real command transcript as a terminal-style PNG for the guides.

Lines matching any --highlight regex are framed with a red rectangle, so a
reader can see at a glance which part of the output to check.

Usage:
  render_terminal.py INPUT.txt OUTPUT.png --title "Faz D.2 - Host kontrolleri" \
      --highlight 'vmx' --highlight '/dev/kvm' [--mask 'secret=***']

Masking: --mask 'OLD=NEW' replaces text before rendering (repeatable). Use it
for project IDs, project numbers, IP addresses, user names, never print
secrets into a transcript in the first place.
"""
import argparse
import re
import sys

from PIL import Image, ImageDraw, ImageFont

FONT_CANDIDATES = [
    "/System/Library/Fonts/Menlo.ttc",
    "/System/Library/Fonts/Monaco.ttf",
    "/usr/share/fonts/dejavu-sans-mono-fonts/DejaVuSansMono.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf",
]
BG = (30, 30, 36)
FG = (220, 220, 220)
PROMPT = (110, 200, 120)
TITLE_BG = (52, 52, 60)
TITLE_FG = (235, 235, 235)
RED = (230, 40, 40)


def load_font(size):
    for path in FONT_CANDIDATES:
        try:
            return ImageFont.truetype(path, size)
        except OSError:
            continue
    return ImageFont.load_default()


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("input")
    ap.add_argument("output")
    ap.add_argument("--title", default="")
    ap.add_argument("--highlight", action="append", default=[])
    ap.add_argument("--mask", action="append", default=[])
    ap.add_argument("--max-lines", type=int, default=45)
    ap.add_argument("--font-size", type=int, default=18)
    args = ap.parse_args()

    with open(args.input, encoding="utf-8", errors="replace") as fh:
        text = fh.read()
    for rule in args.mask:
        old, _, new = rule.partition("=")
        if old:
            text = text.replace(old, new)
    lines = text.expandtabs(4).rstrip("\n").split("\n")
    if len(lines) > args.max_lines:
        lines = lines[: args.max_lines - 1] + ["... (çıktı kısaltıldı)"]

    font = load_font(args.font_size)
    char_w = font.getbbox("M")[2]
    line_h = int(args.font_size * 1.45)
    pad = 20
    title_h = line_h + 16 if args.title else 0
    width = max(900, pad * 2 + char_w * max(len(line) for line in lines + [args.title]) + 20)
    height = title_h + pad * 2 + line_h * len(lines)

    img = Image.new("RGB", (width, height), BG)
    draw = ImageDraw.Draw(img)
    if args.title:
        draw.rectangle([0, 0, width, title_h], fill=TITLE_BG)
        for i, colour in enumerate([(237, 106, 94), (245, 191, 79), (98, 197, 84)]):
            cx = 18 + i * 22
            draw.ellipse([cx, title_h // 2 - 6, cx + 12, title_h // 2 + 6], fill=colour)
        draw.text((90, 8), args.title, font=font, fill=TITLE_FG)

    patterns = [re.compile(p) for p in args.highlight]
    y = title_h + pad
    hits = 0
    in_command = False
    for line in lines:
        is_command = line.startswith("$ ") or in_command
        in_command = is_command and line.rstrip().endswith("\\")
        colour = PROMPT if is_command else FG
        draw.text((pad, y), line, font=font, fill=colour)
        if not is_command and any(p.search(line) for p in patterns):
            hits += 1
            x1 = pad + char_w * len(line) + 8
            draw.rectangle([pad - 8, y - 4, max(x1, pad + 200), y + line_h - 2], outline=RED, width=3)
        y += line_h

    img.save(args.output, optimize=True)
    print(f"{args.output}: {len(lines)} lines, {hits} highlighted")
    if patterns and hits == 0:
        print("warning: no line matched --highlight", file=sys.stderr)


if __name__ == "__main__":
    main()
