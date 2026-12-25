#!/usr/bin/env python3
"""Generate eagle enemy frames (v0.18.0 chapter 3) — silhouette style,
supersampled, facing +x. flap1..4 (wings up->down), dive1 (swept)."""
import math, os
from PIL import Image, ImageDraw

SS = 3
W, H = 280, 180
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "assets", "eagle")
os.makedirs(OUT, exist_ok=True)

BODY = (43, 50, 66, 255)
WING = (32, 39, 54, 255)
WING_FAR = (24, 29, 42, 255)
HEAD = (232, 228, 216, 255)
BEAK = (224, 160, 48, 255)
TAIL = (210, 206, 194, 255)
EYE = (220, 60, 50, 255)


def wing(d, shoulder, ang, length, color, sweep=0.0):
    """One wing: tapered shape with feather fingers at the tip.
    ang: radians, negative = raised. Wing extends back-left from shoulder."""
    sx, sy = shoulder
    # wing root chord
    pts = []
    # leading edge from shoulder to tip
    tipx = sx - math.cos(ang) * length
    tipy = sy + math.sin(ang) * length - sweep
    pts.append((sx + 26, sy - 8))
    pts.append((sx - length * 0.45, sy + math.sin(ang) * length * 0.45 - 16 - sweep * 0.4))
    pts.append((tipx, tipy))
    # feather fingers along trailing edge back toward body
    for i in range(5):
        f = i / 5.0
        fx = tipx + (sx - 6 - tipx) * f
        fy = tipy + (sy + 22 - tipy) * f
        pts.append((fx + 14, fy + 16 - f * 6))
        pts.append((fx + 30, fy + 4))
    pts.append((sx + 10, sy + 24))
    d.polygon([(x * SS, y * SS) for x, y in pts], fill=color)


def eagle(wing_ang, dive=False):
    img = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = 150, 96  # body centre
    if dive:
        cy = 88
    # far wing (behind body, slightly higher phase)
    wing(d, (cx - 6, cy - 14), wing_ang - 0.22, 118, WING_FAR, sweep=26 if dive else 0)
    # tail fan
    tail = [(cx - 52, cy + 2), (cx - 104, cy - 16 if not dive else cy - 26),
            (cx - 112, cy + 6), (cx - 100, cy + 26), (cx - 50, cy + 18)]
    d.polygon([(x * SS, y * SS) for x, y in tail], fill=TAIL)
    for i in range(4):
        x0 = cx - 58 - i * 4
        d.line([(x0 * SS, (cy + 4) * SS), ((cx - 106) * SS, (cy - 10 + i * 11) * SS)],
               fill=(170, 166, 154, 255), width=2 * SS)
    # body
    d.ellipse([(cx - 58) * SS, (cy - 24) * SS, (cx + 52) * SS, (cy + 26) * SS], fill=BODY)
    # chest shading
    d.ellipse([(cx + 2) * SS, (cy - 18) * SS, (cx + 50) * SS, (cy + 22) * SS],
              fill=(54, 62, 80, 255))
    # near wing
    wing(d, (cx - 2, cy - 12), wing_ang, 132, WING, sweep=34 if dive else 0)
    # head (pale) + hooked beak
    hx, hy = cx + 52, cy - 20
    d.ellipse([(hx - 20) * SS, (hy - 19) * SS, (hx + 20) * SS, (hy + 19) * SS], fill=HEAD)
    d.polygon([(x * SS, y * SS) for x, y in
               [(hx + 12, hy - 8), (hx + 38, hy + 1), (hx + 24, hy + 12), (hx + 30, hy + 18),
                (hx + 12, hy + 13)]], fill=BEAK)
    d.ellipse([(hx + 4) * SS, (hy - 8) * SS, (hx + 13) * SS, (hy + 1) * SS], fill=EYE)
    # talons (extended when diving)
    ty = cy + 34 if dive else cy + 26
    for dx in (6, 26):
        d.line([((cx + dx) * SS, (cy + 20) * SS), ((cx + dx + 4) * SS, ty * SS)],
               fill=BEAK, width=4 * SS)
        for a in (-0.7, 0.0, 0.7):
            d.line([((cx + dx + 4) * SS, ty * SS),
                    ((cx + dx + 4 + math.sin(a) * 13) * SS, (ty + 11) * SS)],
                   fill=BEAK, width=3 * SS)
    return img.resize((W, H), Image.LANCZOS)


frames = {
    "flap1": eagle(-0.85),   # wings high
    "flap2": eagle(-0.35),
    "flap3": eagle(0.15),
    "flap4": eagle(0.62),    # wings low
    "dive1": eagle(-0.15, dive=True),
}
for name, img in frames.items():
    img.save(os.path.join(OUT, name + ".png"))
    print(name, img.size)
