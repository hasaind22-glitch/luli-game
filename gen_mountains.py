#!/usr/bin/env python3
"""v0.18.2: black textured («مطعّمة») mountain backdrop layers.

Muhammad rejected the real-photo Annapurna backdrop («اريد الجبال بالطابع
الاسود وليس صور حقيقه .. يعني خليها مطعمه»): mountains in the game's black
silhouette style, but textured — rock strata, irregular snow patches,
scree speckle, pine texture, layered depth. Generated procedurally with
periodic (tileable) fractal ridges; no external imagery.

Outputs (same sizes as the v0.18.1 photo layers they replace):
  assets/env/mtn_far.png    1600x536  far range, dark blue-grey
  assets/env/mtn_near.png   1600x250  near ridge, near-black, pines
  assets/env/mtn_map.png    1280x409  map backdrop, feathered sides
  assets/env/mtn_map_r.png  mirrored map backdrop
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

rng = np.random.default_rng(20261212)


def periodic_noise(w, cells, seed):
    """1D value noise, periodic over w (tileable), in [0,1]."""
    r = np.random.default_rng(seed)
    vals = r.random(cells)
    x = np.arange(w) / w * cells
    i = np.floor(x).astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    return vals[i % cells] * (1 - f) + vals[(i + 1) % cells] * f


def fractal(w, seed, octaves=(3, 6, 12, 24, 48, 96)):
    out = np.zeros(w)
    amp, tot = 1.0, 0.0
    for k, c in enumerate(octaves):
        out += periodic_noise(w, c, seed + k * 17) * amp
        tot += amp
        amp *= 0.55
    return out / tot


def noise2d(w, h, cx, cy, seed):
    """2D value noise, periodic in x."""
    r = np.random.default_rng(seed)
    vals = r.random((cy + 1, cx))
    xs = np.arange(w) / w * cx
    ys = np.arange(h) / h * cy
    xi = np.floor(xs).astype(int)
    xf = xs - xi
    xf = xf * xf * (3 - 2 * xf)
    yi = np.floor(ys).astype(int)
    yf = ys - yi
    yf = yf * yf * (3 - 2 * yf)
    top = vals[yi[:, None], xi[None, :] % cx] * (1 - xf) + \
        vals[yi[:, None], (xi[None, :] + 1) % cx] * xf
    bot = vals[yi[:, None] + 1, xi[None, :] % cx] * (1 - xf) + \
        vals[yi[:, None] + 1, (xi[None, :] + 1) % cx] * xf
    return top * (1 - yf[:, None]) + bot * yf[:, None]


def fbm2d(w, h, seed):
    out = np.zeros((h, w))
    amp, tot = 1.0, 0.0
    for k, (cx, cy) in enumerate([(6, 3), (12, 6), (24, 12), (48, 24), (96, 48)]):
        out += noise2d(w, h, cx, cy, seed + k * 31) * amp
        tot += amp
        amp *= 0.55
    return out / tot


def ridge_layer(w, h, seed, base, amp, col_top, col_bot, snow_col,
                snow_depth, strata_strength, facet_strength, pines=0,
                pine_col=(4, 10, 9), scree=0.05):
    """One textured silhouette range. base/amp: ridge line y = base - amp*profile."""
    ss = 2  # supersample
    W, H = w * ss, h * ss
    prof = fractal(W, seed)
    # sharpen peaks: power curve + a few dominant summits
    prof = prof ** 1.35
    ridge = (base - amp * prof) * ss
    yy = np.arange(H)[:, None].astype(float)
    depth = yy - ridge[None, :]            # >0 below ridge line
    alpha = np.clip(depth / (2.2 * ss) + 0.5, 0, 1)

    # facet shading from ridge slope (left faces catch dusk light)
    slope = np.gradient(ridge)
    facet = np.clip(-slope * 0.55, -1, 1)[None, :] * facet_strength
    # vertical gradient top->bottom
    t = np.clip(depth / (h * ss * 0.95), 0, 1)
    img = np.zeros((H, W, 4))
    for c in range(3):
        img[:, :, c] = col_top[c] * (1 - t) + col_bot[c] * t
    # rock strata: wavy horizontal bands following the slope
    n1 = fbm2d(W, H, seed + 101)
    bands = np.sin((yy + (n1 - 0.5) * 90 * ss) / (13 * ss) * np.pi)
    img[:, :, :3] *= (1.0 + bands[:, :, None] * strata_strength *
                      np.clip(depth / (60 * ss), 0, 1)[:, :, None])
    # gully streaks running down from the ridge
    gully = fbm2d(W, H, seed + 202)
    streak = np.clip((gully - 0.58) * 3.2, 0, 1) * np.clip(1 - depth / (h * ss * 0.8), 0, 1)
    img[:, :, :3] *= (1.0 - streak[:, :, None] * 0.35)
    # facet light
    img[:, :, :3] *= (1.0 + facet[:, :, None] * np.clip(1 - depth / (h * ss * 0.7), 0, 1)[:, :, None])
    # scree speckle
    sp = rng.random((H, W))
    img[:, :, :3] *= (1.0 + ((sp > 1 - scree) * 0.5 - (sp < scree) * 0.4)[:, :, None] *
                      np.clip(depth / (30 * ss), 0, 1)[:, :, None])
    # irregular snow: near ridge, noise-broken lower edge, gully tongues
    snow_edge = snow_depth * ss * (0.45 + 1.15 * fractal(W, seed + 303)[None, :])
    snow = np.clip((snow_edge - depth) / (16 * ss) + 0.5, 0, 1)
    snow *= np.clip((n1 - 0.38) * 2.6, 0, 1)          # patchiness
    tongue = np.clip((gully - 0.62) * 3.0, 0, 1) * np.clip(1 - depth / (snow_depth * ss * 2.6), 0, 1)
    snow = np.maximum(snow, tongue * 0.85)
    snow *= np.clip(prof[None, :] * 2.3 - 0.95, 0, 1)  # only on high ground
    shade = 0.82 + 0.30 * np.clip(-slope, -1, 1)[None, :]
    for c in range(3):
        img[:, :, c] = img[:, :, c] * (1 - snow) + snow_col[c] * shade * snow
    # pale rim light exactly on the ridge line
    rim = np.exp(-((depth - 1.5 * ss) ** 2) / (2 * (1.6 * ss) ** 2))
    img[:, :, :3] += rim[:, :, None] * np.array([30, 36, 54])[None, None, :]
    img[:, :, 3] = alpha * 255

    out = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGBA")
    if pines:
        d = ImageDraw.Draw(out)
        r = np.random.default_rng(seed + 404)
        for _ in range(pines):
            x = r.random() * W
            # sit pines on the slope: y just below ridge at that x
            xi = int(x) % W
            y = ridge[xi] + (0.15 + r.random() ** 2 * 0.75) * (H - ridge[xi])
            ph = (14 + r.random() * 30) * ss * (0.5 + y / H)
            pw = ph * 0.34
            for k in range(3):
                f = k / 3
                tw = pw * (1 - f * 0.55)
                ty = y - ph * (0.25 + 0.26 * k)
                d.polygon([(x - tw, ty), (x, ty - ph * 0.42), (x + tw, ty),
                           (x + tw * 0.5, ty + ph * 0.07), (x - tw * 0.5, ty + ph * 0.07)],
                          fill=pine_col + (235,))
            d.rectangle([x - 1.6 * ss, y - ph * 0.28, x + 1.6 * ss, y], fill=(8, 6, 6, 235))
        # wrap pines horizontally for tiling: paste shifted copies
        shifted = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        shifted.alpha_composite(out, (-W // 2, 0))
        shifted.alpha_composite(out, (W // 2, 0))
        base_img = out
        out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        out.alpha_composite(base_img)
        out.alpha_composite(shifted)
    return out.resize((w, h), Image.LANCZOS)


def feather_sides(im, frac=0.16):
    w, h = im.size
    a = np.array(im).astype(float)
    x = np.arange(w)
    edge = np.clip(np.minimum(x, w - 1 - x) / (w * frac), 0, 1)
    edge = edge * edge * (3 - 2 * edge)
    a[:, :, 3] *= edge[None, :]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


# far range: dark blue-grey, snow summits, strong strata/facets
far = ridge_layer(1600, 536, seed=11, base=430, amp=400,
                  col_top=(31, 37, 56), col_bot=(12, 14, 24),
                  snow_col=(168, 182, 210), snow_depth=58,
                  strata_strength=0.10, facet_strength=0.34, scree=0.035)
far.save("assets/env/mtn_far.png")

# near ridge: near-black, pine-textured slopes, sparse snow
near = ridge_layer(1600, 250, seed=77, base=205, amp=165,
                   col_top=(13, 16, 22), col_bot=(5, 6, 10),
                   snow_col=(138, 152, 184), snow_depth=26,
                   strata_strength=0.13, facet_strength=0.30,
                   pines=340, pine_col=(3, 8, 7), scree=0.05)
near.save("assets/env/mtn_near.png")

# map backdrop: far range + near ridge composited, feathered sides
map_far = ridge_layer(1280, 409, seed=23, base=330, amp=305,
                      col_top=(28, 34, 52), col_bot=(11, 13, 22),
                      snow_col=(162, 176, 204), snow_depth=46,
                      strata_strength=0.10, facet_strength=0.34, scree=0.035)
map_near = ridge_layer(1280, 409, seed=55, base=392, amp=150,
                       col_top=(10, 13, 18), col_bot=(4, 5, 8),
                       snow_col=(130, 144, 176), snow_depth=20,
                       strata_strength=0.13, facet_strength=0.30,
                       pines=260, pine_col=(3, 8, 7), scree=0.05)
m = Image.new("RGBA", (1280, 409), (0, 0, 0, 0))
m.alpha_composite(map_far)
m.alpha_composite(map_near)
m = feather_sides(m)
m.save("assets/env/mtn_map.png")
m.transpose(Image.FLIP_LEFT_RIGHT).save("assets/env/mtn_map_r.png")
print("mountains generated")
