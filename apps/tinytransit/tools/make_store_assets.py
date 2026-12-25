#!/usr/bin/env python3
"""Generates the store assets for this app into store/ (and launcher icons).

    python3 tools/make_store_assets.py             # icons, banner, TV background into store/
    python3 tools/make_store_assets.py --launcher  # also overwrite the android launcher icons
    python3 tools/make_store_assets.py --shots     # also copy screenshots / build feature graphics

Screenshots are renders of the real screens of the app (test/screenshots_test.dart, run by
the "Render store pictures" workflow into store/raw/<lang>/<name>-<w>x<h>.png). They are
not photos of a device.

Output:
    store/icon-512.png, icon-114.png (+ -transparent), store/banner-1280x720.png
    store/tv-background-1920x1080.jpg
    store/<lang>/tablet-1920x1200-N.png   (Amazon Fire tablets)
    store/<lang>/tv-1920x1080-N.png       (Amazon Fire TV)
    store/<lang>/feature-graphic-1024x500.png
"""
import argparse
import json
import math
import os
import random
import shutil
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
I18N = os.path.join(ROOT, "assets", "i18n")
OUT = os.path.join(ROOT, "store")
RAW = os.path.join(OUT, "raw")
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
FONTS = os.path.join(os.path.dirname(__file__), "fonts")

SHOTS = ["game1", "home", "game2", "game3", "game4", "pause", "game5"]
TAGLINES = {
    "en": "Draw metro lines, connect stations and keep the whole city moving.",
    "fr": "Trace des lignes de métro, relie les stations et fais bouger toute la ville.",
    "de": "Zeichne Metro-Linien, verbinde Stationen und halte die ganze Stadt in Bewegung.",
    "es": "Dibuja líneas de metro, conecta estaciones y mantén toda la ciudad en marcha.",
    "it": "Disegna linee della metro, collega le stazioni e muovi tutta la città.",
    "pt": "Desenhe linhas de metrô, ligue estações e mantenha a cidade toda em movimento.",
    "ja": "地下鉄の線をひいて駅をつなぎ、町じゅうの人を運ぼう。",
}

BG_TOP = (22, 67, 92)
BG_BOTTOM = (8, 32, 44)
INK = (16, 40, 54)
GOLD = (255, 183, 77)
LINES = [(239, 83, 80), (66, 165, 245), (255, 202, 40), (102, 187, 106), (171, 71, 188), (255, 138, 80)]
LANG = ""


def font(size, bold=True):
    size = max(1, int(size))
    if LANG == "ja":
        return ImageFont.truetype(os.path.join(FONTS, "NotoSansJP-Bold.otf" if bold else "NotoSansJP-Regular.otf"), size)
    return ImageFont.truetype(os.path.join(FONTS, "Inter-ExtraBold.otf" if bold else "Inter-SemiBold.otf"), size)


def save(img, path, fmt="PNG"):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if fmt == "JPEG":
        img.convert("RGB").save(path, "JPEG", quality=90)
    else:
        img.convert("RGB").save(path, "PNG", optimize=True)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def background(w, h):
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        d.line([(0, y), (w, y)], fill=lerp(BG_TOP, BG_BOTTOM, y / h))
    return img


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.size[0] - 1, img.size[1] - 1], radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


# ---------------------------------------------------------------- the icon: a tiny metro map

ROUTES = [
    # colour index, points (unit square), stations (indexes into points), shape for stations
    (0, [(0.14, 0.72), (0.38, 0.72), (0.52, 0.58), (0.86, 0.58)], [0, 2, 3]),
    (1, [(0.18, 0.22), (0.38, 0.42), (0.38, 0.72), (0.66, 0.86)], [0, 1, 3]),
    (2, [(0.52, 0.14), (0.52, 0.58), (0.72, 0.78), (0.86, 0.78)], [0, 1, 3]),
]


def station_shape(d, kind, x, y, r, fill, outline, width):
    if kind == 0:
        d.ellipse([x - r, y - r, x + r, y + r], fill=fill, outline=outline, width=width)
    elif kind == 1:
        d.polygon([(x, y - r * 1.15), (x + r * 1.1, y + r * 0.85), (x - r * 1.1, y + r * 0.85)],
                  fill=fill, outline=outline, width=width)
    else:
        d.rectangle([x - r * 0.92, y - r * 0.92, x + r * 0.92, y + r * 0.92], fill=fill,
                    outline=outline, width=width)


def draw_map(img, n, scale_x=1.0, ox=0.0, oy=0.0, lines=ROUTES, thin=1.0):
    """Draws the metro routes into the RGBA image [img] (n is the size of the unit square)."""
    d = ImageDraw.Draw(img)
    lw = int(n * 0.055 * thin)
    for ci, pts, _ in lines:
        xy = [(ox + x * n, oy + y * n) for x, y in pts]
        col = LINES[ci] + (255,)
        d.line(xy, fill=col, width=lw, joint="curve")
        for x, y in xy:
            d.ellipse([x - lw / 2, y - lw / 2, x + lw / 2, y + lw / 2], fill=col)
    for k, (ci, pts, stops) in enumerate(lines):
        for j, idx in enumerate(stops):
            x, y = ox + pts[idx][0] * n, oy + pts[idx][1] * n
            station_shape(d, (k + j) % 3, x, y, n * 0.062 * thin, (255, 255, 255, 255), INK + (255,),
                          max(2, int(n * 0.012 * thin)))


def draw_icon(size, rim=True):
    S = 3
    n = size * S
    img = background(n, n).convert("RGBA")
    # a faint grid, like a city plan
    grid = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grid)
    step = n // 8
    for i in range(1, 8):
        gd.line([(i * step, 0), (i * step, n)], fill=(255, 255, 255, 16), width=max(1, n // 300))
        gd.line([(0, i * step), (n, i * step)], fill=(255, 255, 255, 16), width=max(1, n // 300))
    img.alpha_composite(grid)
    draw_map(img, n)
    # a little train on the red line
    tx, ty = n * 0.30, n * 0.72
    tw, th = n * 0.17, n * 0.085
    d2 = ImageDraw.Draw(img)
    d2.rounded_rectangle([tx - tw / 2, ty - th / 2, tx + tw / 2, ty + th / 2], th * 0.3,
                         fill=(255, 255, 255, 255), outline=LINES[0] + (255,), width=max(3, int(n * 0.012)))
    for k in range(3):
        wx = tx - tw / 2 + tw * (0.18 + 0.32 * k)
        d2.rounded_rectangle([wx, ty - th * 0.28, wx + tw * 0.2, ty + th * 0.18], 3, fill=INK + (255,))
    if rim:
        ImageDraw.Draw(img).rounded_rectangle([n * 0.015, n * 0.015, n * 0.985, n * 0.985], n * 0.05,
                                              outline=GOLD + (255,), width=int(n * 0.012))
    return img.convert("RGB").resize((size, size), Image.LANCZOS)


def make_banner(w, h, title):
    global LANG
    old, LANG = LANG, ""
    img = background(w, h)
    d = ImageDraw.Draw(img)
    ic = rounded(draw_icon(int(h * 0.78), rim=False), int(h * 0.78 * 0.18))
    img.paste(ic, (int(h * 0.11), int(h * 0.11)), ic)
    lines = [t.strip() for t in title.split(":")]
    size = int(h * 0.15)
    while size > 8 and max(d.textlength(t, font=font(size)) for t in lines) > w - h * 1.1 - h * 0.1:
        size -= 1
    y = h / 2 - (len(lines) - 1) * size * 0.65
    for k, t in enumerate(lines):
        d.text((h * 1.0, y + k * size * 1.3), t, font=font(size), fill=GOLD if k == 0 else (225, 236, 250), anchor="lm")
    LANG = old
    return img


def make_tv_background():
    w, h = 1920, 1080
    img = background(w, h).convert("RGBA")
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    rng = random.Random(3)
    d = ImageDraw.Draw(layer)
    for k in range(7):
        col = LINES[k % len(LINES)] + (60,)
        x, y = rng.randint(0, w), rng.randint(0, h)
        pts = [(x, y)]
        for _ in range(5):
            dx, dy = rng.choice([(1, 0), (0, 1), (1, 1), (-1, 1), (-1, 0), (0, -1)])
            run = rng.randint(120, 320)
            x, y = x + dx * run, y + dy * run
            pts.append((x, y))
        d.line(pts, fill=col, width=26, joint="curve")
        for px, py in pts:
            d.ellipse([px - 13, py - 13, px + 13, py + 13], fill=col)
        for px, py in pts[1::2]:
            d.ellipse([px - 26, py - 26, px + 26, py + 26], fill=(255, 255, 255, 50))
    img.alpha_composite(layer)
    glow = Image.new("RGB", (w, h), (0, 0, 0))
    ImageDraw.Draw(glow).ellipse([w * 0.2, h * 0.15, w * 0.8, h * 0.9], fill=(40, 110, 140))
    glow = glow.filter(ImageFilter.GaussianBlur(180))
    base = img.convert("RGB")
    img = Image.blend(base, Image.composite(glow, base, glow.convert("L")), 0.4)
    save(img, os.path.join(OUT, "tv-background-1920x1080.jpg"), "JPEG")


def make_icons(launcher):
    icon = draw_icon(512)
    save(icon, os.path.join(OUT, "icon-512.png"))
    save(icon.resize((114, 114), Image.LANCZOS), os.path.join(OUT, "icon-114.png"))
    for px in (512, 114):
        rounded(icon.resize((px, px), Image.LANCZOS), int(px * 0.18)).save(
            os.path.join(OUT, f"icon-{px}-transparent.png"), "PNG", optimize=True)
    title = json.load(open(os.path.join(I18N, "en.json"), encoding="utf-8"))["app_title"]
    save(make_banner(1280, 720, title), os.path.join(OUT, "banner-1280x720.png"))
    make_tv_background()
    if launcher:
        for folder, px in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)]:
            target = os.path.join(RES, "mipmap-" + folder, "ic_launcher.png")
            if not os.path.isdir(os.path.dirname(target)):
                sys.exit("android/ launcher folders not found: run Bootstrap Android first")
            icon.resize((px, px), Image.LANCZOS).save(target, "PNG")
        d = os.path.join(RES, "drawable-xhdpi")
        os.makedirs(d, exist_ok=True)
        make_banner(320, 180, title).convert("RGB").save(os.path.join(d, "banner.png"), "PNG")
        print("launcher icons and TV banner written")


# ---------------------------------------------------------------- screenshots

def make_shots(lang):
    os.makedirs(os.path.join(OUT, lang), exist_ok=True)
    ok = True
    for n, name in enumerate(SHOTS, 1):
        for size, label in (("1920x1200", "tablet"), ("1920x1080", "tv")):
            src = os.path.join(RAW, lang, f"{name}-{size}.png")
            if not os.path.isfile(src):
                print("missing render", src)
                ok = False
                continue
            shutil.copyfile(src, os.path.join(OUT, lang, f"{label}-{size}-{n}.png"))
    return ok


def wrap(d, text, f, max_w):
    words = text.split(" ")
    lines, cur = [], ""
    for w in words:
        trial = (cur + " " + w).strip()
        if d.textlength(trial, font=f) <= max_w or not cur:
            cur = trial
        else:
            lines.append(cur)
            cur = w
    lines.append(cur)
    return lines


def ja_lines(text):
    return text.replace("。", "。\n").replace("！", "！\n").strip().split("\n")


def make_feature_graphic(lang, title, tagline):
    w, h = 1024, 500
    img = background(w, h).convert("RGBA")
    src = os.path.join(RAW, lang, "game1-1920x1200.png")
    if os.path.isfile(src):
        shot = Image.open(src).convert("RGB").resize((540, 338), Image.LANCZOS)
        shot = rounded(shot, 20)
        frame = rounded(Image.new("RGB", (shot.size[0] + 14, shot.size[1] + 14), (255, 255, 255)), 24)
        frame.paste(shot, (7, 7), shot)
        shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        ImageDraw.Draw(shadow).rounded_rectangle([w - 580, 100, w - 20, 450], 26, fill=(0, 0, 0, 170))
        img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(14)))
        frame = frame.rotate(4, resample=Image.BICUBIC, expand=True)
        img.alpha_composite(frame, (w - 586, 78))
    img = img.convert("RGB")
    d = ImageDraw.Draw(img)
    max_w = 380
    parts = [p.strip() for p in title.split(":")]
    size = 62
    while size > 26 and max(d.textlength(p, font=font(size)) for p in parts) > max_w:
        size -= 2
    y = 120
    for k, p in enumerate(parts):
        d.text((44, y), p, font=font(size), fill=GOLD if k == 0 else (240, 244, 250), anchor="lm")
        y += int(size * 1.2)
    ts = 28
    ft = font(ts, bold=False)
    lines = wrap(d, tagline, ft, max_w) if lang != "ja" else ja_lines(tagline)
    while ts > 16 and (len(lines) > 3 or max(d.textlength(t, font=ft) for t in lines) > max_w):
        ts -= 1
        ft = font(ts, bold=False)
        lines = wrap(d, tagline, ft, max_w) if lang != "ja" else ja_lines(tagline)
    y += 22
    for t in lines:
        d.text((44, y), t, font=ft, fill=(200, 220, 240), anchor="lm")
        y += int(ts * 1.35)
    save(img, os.path.join(OUT, lang, "feature-graphic-1024x500.png"))


def main():
    global LANG
    ap = argparse.ArgumentParser()
    ap.add_argument("--launcher", action="store_true")
    ap.add_argument("--shots", action="store_true")
    args = ap.parse_args()
    make_icons(args.launcher)
    if args.shots:
        for lang in sorted(f[:-5] for f in os.listdir(I18N) if f.endswith(".json")):
            LANG = lang
            t = json.load(open(os.path.join(I18N, lang + ".json"), encoding="utf-8"))
            make_shots(lang)
            make_feature_graphic(lang, t["app_title"], TAGLINES[lang])
    print("store assets written to", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
