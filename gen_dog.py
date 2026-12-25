#!/usr/bin/env python3
"""v0.18.2: colored dog from a sourced sprite sheet (Muhammad: «خلي الكلب
ملون مثل لولي وانس ولكن اسحبي شخصيه كلب من المواقع وخلي حركاتهم واقعيه»).

Source: «Husky Sprites» by Hellkipz / Shepardskin, CC0 1.0, OpenGameArt
https://opengameart.org/content/husky-sprites (see CREDITS.md).
Sheet 540x348, cells 90x58, dog faces left. Rows: 0 bark/pant (4),
1 walk (6), 2 run (5, last = airborne stretch), 3 sit (4),
4 stand->sit (3), 5 idle pant (4).

Processing: flip to face right (game convention), recolor the black/white
husky to the warm Anas/Luli palette (dark-brown saddle, tan mid-tones,
cream belly, red collar like Luli's bow), split into assets/dog/<anim>/.
Dig is derived from sit frames pitched nose-down (no dig row in source);
jump uses the run row's airborne frames. Usage: gen_dog.py <sheet.png>
"""
import os
import sys

import numpy as np
from PIL import Image

sheet = Image.open(sys.argv[1]).convert("RGBA")
CW, CH = 90, 58


def recolor(im):
    a = np.array(im).astype(float)
    rgb, alpha = a[:, :, :3], a[:, :, 3]
    lum = rgb.mean(axis=2)
    out = np.zeros_like(rgb)
    # warm ramp: near-black outline -> dark brown -> tan -> cream
    stops = [(0, (26, 18, 14)), (70, (74, 50, 34)), (140, (158, 112, 74)),
             (205, (216, 188, 152)), (255, (243, 233, 214))]
    for c in range(3):
        out[:, :, c] = np.interp(lum, [s[0] for s in stops], [s[1][c] for s in stops])
    # keep the red tongue, darken the blue eye to brown-black
    red = (rgb[:, :, 0] > 150) & (rgb[:, :, 1] < 90) & (rgb[:, :, 2] < 90)
    out[red] = (196, 52, 48)
    blue = (rgb[:, :, 2] > 150) & (rgb[:, :, 0] < 90)
    out[blue] = (30, 20, 16)
    # red collar: band over the neck (dog faces right after flip;
    # neck sits ~x 57-65, y 20-42 in cell space)
    collar = np.zeros_like(alpha, dtype=bool)
    collar[27:41, 59:64] = True
    collar &= (alpha > 40) & (lum > 60) & (lum < 235)
    out[collar] = (178, 44, 42)
    res = np.dstack([out, alpha]).astype(np.uint8)
    return Image.fromarray(res, "RGBA")


def cell(row, col):
    im = sheet.crop((col * CW, row * CH, (col + 1) * CW, (row + 1) * CH))
    return recolor(im.transpose(Image.FLIP_LEFT_RIGHT))


ANIMS = {
    "idle": [(5, c) for c in range(4)],
    "walk": [(1, c) for c in range(6)],
    "run": [(2, c) for c in range(5)],
    "sit": [(3, c) for c in range(4)],
    "bark": [(0, c) for c in range(4)],
    "jump": [(2, 3), (2, 4)],
}
for name, cells in ANIMS.items():
    os.makedirs(f"assets/dog/{name}", exist_ok=True)
    for old in os.listdir(f"assets/dog/{name}"):
        if old.endswith(".png"):
            os.remove(f"assets/dog/{name}/{old}")
    for i, (r, c) in enumerate(cells, 1):
        cell(r, c).save(f"assets/dog/{name}/{name}{i}.png")

# dig: derived — sit frames pitched nose-down, alternating depth
os.makedirs("assets/dog/dig", exist_ok=True)
for old in os.listdir("assets/dog/dig"):
    if old.endswith(".png"):
        os.remove(f"assets/dog/dig/{old}")
for i in range(8):
    im = cell(3, i % 4)
    ang = 16 if i % 2 == 0 else 7   # nose (right) down
    rot = im.rotate(ang, resample=Image.NEAREST, center=(30, 44))
    rot.save(f"assets/dog/dig/dig{i + 1}.png")
print("dog frames written")
