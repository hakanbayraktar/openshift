#!/usr/bin/env python3
"""Render a real command transcript as a terminal-style PNG for the guides.

Lines matching any --highlight regex are framed with a red rectangle, so a
reader can see at a glance which part of the output to check. Consecutive
framed lines share one frame, and frames carry numbered badges (1, 2, ...)
from top to bottom so the guide can explain each part of the image.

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
    ap.add_argument("--highlight", action="append", default=[],
                    help="regex; matching output lines are framed")
    ap.add_argument("--highlight-cmd", action="append", default=[],
                    help="regex; matching command lines ($ ...) are framed")
    ap.add_argument("--no-numbers", action="store_true",
                    help="do not draw numbered badges on frames")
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
    cmd_patterns = [re.compile(p) for p in args.highlight_cmd]
    y = title_h + pad
    in_command = False
    marked = []  # (index, line) of lines to frame
    for idx, line in enumerate(lines):
        is_command = line.startswith("$ ") or in_command
        in_command = is_command and line.rstrip().endswith("\\")
        colour = PROMPT if is_command else FG
        draw.text((pad, y), line, font=font, fill=colour)
        if is_command:
            hit = any(p.search(line) for p in cmd_patterns)
        else:
            hit = any(p.search(line) for p in patterns)
        if hit:
            marked.append((idx, is_command))
        y += line_h

    # Merge consecutive marked lines into one frame and number frames
    # top to bottom, so the guide text can refer to "frame 1, 2, ...".
    groups = []
    last_kind = None
    for idx, kind in marked:
        if groups and idx == groups[-1][-1] + 1 and kind == last_kind:
            groups[-1].append(idx)
        else:
            groups.append([idx])
        last_kind = kind
    badge_font = load_font(max(12, args.font_size - 2))
    badge_r = int(line_h * 0.5)
    for number, group in enumerate(groups, start=1):
        top = title_h + pad + line_h * group[0] - 4
        bottom = title_h + pad + line_h * (group[-1] + 1) - 2
        longest = max(len(lines[i]) for i in group)
        right = max(pad + char_w * longest + 8, pad + 200)
        draw.rectangle([pad - 8, top, right, bottom], outline=RED, width=3)
        if not args.no_numbers:
            cx, cy = right + badge_r + 6, top + badge_r
            if cx + badge_r > width:
                cx = right - badge_r - 4
            draw.ellipse([cx - badge_r, cy - badge_r, cx + badge_r, cy + badge_r], fill=RED)
            label = str(number)
            bw = badge_font.getbbox(label)[2]
            bh = badge_font.getbbox(label)[3]
            draw.text((cx - bw / 2, cy - bh / 2 - 1), label, font=badge_font, fill=(255, 255, 255))

    img.save(args.output, optimize=True)
    print(f"{args.output}: {len(lines)} lines, {len(marked)} highlighted lines, {len(groups)} frames")
    if (patterns or cmd_patterns) and not marked:
        print("warning: no line matched --highlight", file=sys.stderr)


if __name__ == "__main__":
    main()
