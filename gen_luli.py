#!/usr/bin/env python3
"""Generate Luli as a real pixel-art character matching Anas (hero) style.

v0.17.0 (Muhammad): Luli was a black silhouette; now she is a young girl
in the same palette family as her brother — cream blouse, deep-blue dress
(echoing his cape), red sash + hair bow (echoing his reds), long dark hair.
Canvas 56x48, feet at bottom, faces right natively (like the hero).
"""
import math
import os
from PIL import Image, ImageDraw

W, H = 56, 48
OUT = (50, 34, 46, 255)        # hero outline
SKIN = (232, 164, 102, 255)
SKIN_SH = (205, 123, 74, 255)
HAIR = (46, 28, 24, 255)
HAIR_HI = (92, 56, 40, 255)
BLOUSE = (238, 214, 172, 255)
DRESS = (38, 58, 168, 255)     # hero cape blue family
DRESS_SH = (30, 22, 110, 255)
DRESS_HI = (72, 96, 205, 255)
RED = (176, 44, 52, 255)
RED_SH = (118, 26, 40, 255)
SHOE = (84, 44, 34, 255)


def limb(d, pts, w, col):
    d.line(pts, fill=col, width=w, joint="curve")
    for p in (pts[0], pts[-1]):
        d.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=col)


def draw(pose, ph=0.0):
    """pose: idle|walk|reach|carried|happy ; ph: phase 0..1"""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    t = ph * math.tau
    bob = 0.0
    lean = 0.0
    if pose == "idle":
        bob = math.sin(t) * 0.7
    elif pose == "walk":
        bob = abs(math.sin(t)) * -1.2
        lean = 1.5
    elif pose == "reach":
        lean = 2.5 + math.sin(t) * 0.8
        bob = math.sin(t * 2) * 0.6
    elif pose == "happy":
        bob = -abs(math.sin(t)) * 3.0
    elif pose == "carried":
        bob = math.sin(t * 2) * 1.0
        lean = -1.0

    hip = (27 + lean * 0.4, 31 + bob)
    sho = (27 + lean, 20 + bob)
    head = (28 + lean, 13 + bob)

    # ---- legs (behind dress hem) ----
    if pose == "walk":
        for sgn, off in ((1, 0.0), (-1, math.pi)):
            sw = math.sin(t + off)
            foot = (hip[0] + sw * 8, 46 - max(0.0, math.cos(t + off)) * 3.5)
            knee = (hip[0] + sw * 4 + 1.5, 39 + bob * 0.3)
            limb(d, [hip, knee, foot], 4, SKIN if sgn > 0 else SKIN_SH)
            d.rectangle([foot[0] - 2, foot[1] - 2, foot[0] + 4, foot[1]], fill=SHOE)
    elif pose == "carried":
        for sgn, off in ((1, 0.0), (-1, math.pi)):
            kick = math.sin(t * 2 + off) * 4
            foot = (hip[0] + 2 + kick, 45 - abs(math.cos(t * 2 + off)) * 4)
            knee = (hip[0] + 4, 38)
            limb(d, [hip, knee, foot], 4, SKIN if sgn > 0 else SKIN_SH)
            d.rectangle([foot[0] - 2, foot[1] - 2, foot[0] + 4, foot[1]], fill=SHOE)
    else:
        spread = 3.5 if pose != "happy" else 4.5
        for sgn in (1, -1):
            foot = (hip[0] + sgn * spread + (1 if sgn > 0 else -1), 46 + (bob if pose == "happy" else 0))
            limb(d, [hip, (hip[0] + sgn * spread * 0.7, 39 + bob * 0.4), foot], 4,
                 SKIN if sgn > 0 else SKIN_SH)
            d.rectangle([foot[0] - 2, foot[1] - 2, foot[0] + 4, foot[1]], fill=SHOE)

    # ---- back arm ----
    def arm(side, ang, bend=0.35):
        """ang: radians, 0 = down, + = forward/up (facing right)"""
        L1, L2 = 8.0, 7.5
        ex = sho[0] + math.sin(ang) * L1
        ey = sho[1] + math.cos(ang) * L1
        a2 = ang + bend
        hx = ex + math.sin(a2) * L2
        hy = ey + math.cos(a2) * L2
        limb(d, [sho, (ex, ey), (hx, hy)], 4, SKIN if side > 0 else SKIN_SH)
        d.ellipse([sho[0] - 3.5, sho[1] - 3.5, sho[0] + 3.5, sho[1] + 3.5], fill=BLOUSE)

    if pose == "walk":
        arm(-1, math.sin(t) * 0.7)
    elif pose == "reach":
        arm(-1, 1.45 + math.sin(t + 1.2) * 0.25, 0.1)
    elif pose == "carried":
        arm(-1, -1.8 + math.sin(t * 2) * 0.2, -0.15)   # reaching back/down
    elif pose == "happy":
        arm(-1, -2.4 + math.sin(t) * 0.15, -0.1)
    else:
        arm(-1, 0.15 + math.sin(t) * 0.06)

    # ---- hair back (long, behind body) ----
    sway = math.sin(t - 0.6) * (1.6 if pose == "walk" else 0.8)
    d.polygon([(head[0] - 6, head[1] - 5), (head[0] + 4, head[1] - 6),
               (head[0] + 2, head[1] + 4), (hip[0] - 4 + sway, hip[1] + 3),
               (hip[0] - 9 + sway, hip[1] + 1), (head[0] - 7, head[1] + 6)], fill=HAIR)

    # ---- dress ----
    hem_y = 37 + bob * 0.5
    hem_sway = math.sin(t - 0.4) * (2.0 if pose == "walk" else 0.7)
    d.polygon([(sho[0] - 5, sho[1] - 1), (sho[0] + 5, sho[1] - 1),
               (hip[0] + 11 + hem_sway, hem_y), (hip[0] - 11 + hem_sway, hem_y)], fill=DRESS)
    d.polygon([(sho[0] - 5, sho[1] - 1), (sho[0] - 1, sho[1] - 1),
               (hip[0] - 4 + hem_sway, hem_y), (hip[0] - 11 + hem_sway, hem_y)], fill=DRESS_SH)
    # blouse chest
    d.polygon([(sho[0] - 5, sho[1] - 2), (sho[0] + 5, sho[1] - 2),
               (sho[0] + 4, sho[1] + 5), (sho[0] - 4, sho[1] + 5)], fill=BLOUSE)
    # red sash
    d.polygon([(sho[0] - 4.5, sho[1] + 5), (sho[0] + 4.5, sho[1] + 5),
               (hip[0] + 5.5, hip[1] - 1), (hip[0] - 5.5, hip[1] - 1)], fill=RED)
    d.polygon([(hip[0] - 5.5, hip[1] - 1), (hip[0] - 1, hip[1] - 1),
               (hip[0] - 1.5, sho[1] + 5), (sho[0] - 4.5, sho[1] + 5)], fill=RED_SH)
    # hem trim
    d.line([(hip[0] - 11 + hem_sway, hem_y - 1), (hip[0] + 11 + hem_sway, hem_y - 1)],
           fill=DRESS_HI, width=2)

    # ---- front arm ----
    if pose == "walk":
        arm(1, -math.sin(t) * 0.7)
    elif pose == "reach":
        arm(1, 1.7 + math.sin(t) * 0.3, 0.05)
    elif pose == "carried":
        arm(1, -2.15 + math.sin(t * 2 + 0.8) * 0.25, -0.1)
    elif pose == "happy":
        arm(1, 2.4 - math.sin(t) * 0.15, 0.1)
    else:
        arm(1, -0.1 - math.sin(t) * 0.06)

    # ---- head ----
    d.ellipse([head[0] - 6, head[1] - 6.5, head[0] + 6, head[1] + 6.5], fill=SKIN)
    # hair cap + fringe
    d.pieslice([head[0] - 6.5, head[1] - 7.5, head[0] + 6.5, head[1] + 5.5],
               150, 390, fill=HAIR)
    d.polygon([(head[0] - 6, head[1] - 3), (head[0] + 6, head[1] - 4),
               (head[0] + 5, head[1] - 1), (head[0] + 1, head[1] - 3.5),
               (head[0] - 3, head[1] - 1), (head[0] - 6, head[1] - 0.5)], fill=HAIR)
    d.arc([head[0] - 5, head[1] - 7, head[0] + 5, head[1] + 3], 180, 320, fill=HAIR_HI, width=2)
    # side lock
    d.polygon([(head[0] - 6.5, head[1] - 2), (head[0] - 3.5, head[1] - 2),
               (head[0] - 4.5 + sway * 0.5, head[1] + 9), (head[0] - 7.5, head[1] + 8)], fill=HAIR)
    # red bow
    bx, by = head[0] - 3, head[1] - 7
    d.polygon([(bx, by), (bx - 5, by - 3), (bx - 5, by + 2)], fill=RED)
    d.polygon([(bx, by), (bx + 4, by - 4), (bx + 5, by + 1)], fill=RED_SH)
    d.ellipse([bx - 1.5, by - 1.5, bx + 1.5, by + 1.5], fill=RED_SH)
    # face: eye + cheek + mouth
    d.rectangle([head[0] + 2.5, head[1] - 0.5, head[0] + 4, head[1] + 1.5], fill=OUT)
    d.rectangle([head[0] + 3.5, head[1] + 2.5, head[0] + 5.5, head[1] + 3.5],
                fill=(232, 130, 110, 255))
    if pose in ("reach", "carried"):
        d.ellipse([head[0] + 3, head[1] + 3.5, head[0] + 5.5, head[1] + 6], fill=RED_SH)
    elif pose == "happy":
        d.arc([head[0] + 1.5, head[1] + 1.5, head[0] + 6, head[1] + 6], 20, 110,
              fill=RED_SH, width=2)
    else:
        d.line([(head[0] + 3.5, head[1] + 4.5), (head[0] + 5.5, head[1] + 4.5)],
               fill=RED_SH, width=1)

    # ---- hero-style dark outline around silhouette ----
    alpha = img.split()[3]
    dil = Image.new("L", (W, H), 0)
    dd = ImageDraw.Draw(dil)
    px = alpha.load()
    for y in range(H):
        for x in range(W):
            if px[x, y] > 40:
                dd.ellipse([x - 1, y - 1, x + 1, y + 1], fill=255)
    outline = Image.new("RGBA", (W, H), OUT)
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out.paste(outline, (0, 0), dil)
    out.alpha_composite(img)
    return out


ANIMS = {"idle": 4, "walk": 8, "reach": 6, "carried": 4, "happy": 4}

if __name__ == "__main__":
    base = os.path.join(os.path.dirname(os.path.abspath(__file__)), "assets", "luli")
    for name, n in ANIMS.items():
        folder = os.path.join(base, name)
        os.makedirs(folder, exist_ok=True)
        for i in range(n):
            draw(name, i / n).save(os.path.join(folder, f"{name}{i + 1}.png"))
        print(name, n)
