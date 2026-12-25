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
import re
import shutil
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
I18N = os.path.join(ROOT, "assets", "i18n")
OUT = os.path.join(ROOT, "store")
RAW = os.path.join(OUT, "raw")
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
FONTS = os.path.join(os.path.dirname(__file__), "fonts")

SHOTS = ["home", "playing", "almost", "win", "lose", "duel"]
TAGLINES = {
    "en": "Guess the word before the balloons pop. 1 or 2 players. No ads.",
    "fr": "Devine le mot avant que les ballons n'éclatent. 1 ou 2 joueurs. Sans pub.",
    "de": "Errate das Wort, bevor die Ballons platzen. 1 oder 2 Spieler. Ohne Werbung.",
    "es": "Adivina la palabra antes de que estallen los globos. 1 o 2 jugadores.",
    "it": "Indovina la parola prima che i palloncini scoppino. 1 o 2 giocatori.",
    "pt": "Adivinhe a palavra antes que os balões estourem. 1 ou 2 jogadores.",
    "ja": "ふうせんが われる まえに\nことばを あてよう。1〜2にん。",
}

BG_TOP = (36, 112, 222)
BG_BOTTOM = (120, 190, 245)
GOLD = (255, 214, 102)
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


# ---------------------------------------------------------------- the icon: a bunch of balloons

BALLOONS = [(255, 82, 82), (255, 167, 38), (255, 215, 64), (102, 187, 106), (66, 165, 245), (171, 71, 188), (236, 64, 122)]


def mix(c, other, t):
    return tuple(int(c[i] + (other[i] - c[i]) * t) for i in range(3))


def draw_balloon(img, cx, cy, r, color):
    """A shiny balloon (ellipse) with a knot, drawn on an RGBA image."""
    d = ImageDraw.Draw(img)
    rx, ry = r * 0.9, r * 1.05
    # body in a few shades, lighter towards the upper left
    steps = 14
    for k in range(steps):
        t = k / (steps - 1)
        shade = mix(mix(color, (255, 255, 255), 0.42), mix(color, (0, 0, 0), 0.22), t)
        f = 1.0 - 0.72 * t
        ox, oy = -rx * 0.28 * (1 - f), -ry * 0.3 * (1 - f)
        d.ellipse([cx + ox - rx * f, cy + oy - ry * f, cx + ox + rx * f, cy + oy + ry * f], fill=shade + (255,))
    # redraw the outer rim so the outline is the darker color
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], outline=mix(color, (0, 0, 0), 0.3) + (255,), width=max(1, int(r * 0.03)))
    ky = cy + ry
    d.polygon([(cx, ky - r * 0.05), (cx - r * 0.16, ky + r * 0.17), (cx + r * 0.16, ky + r * 0.17)], fill=mix(color, (0, 0, 0), 0.3) + (255,))
    d.ellipse([cx - rx * 0.55, cy - ry * 0.62, cx - rx * 0.3, cy - ry * 0.18], fill=(255, 255, 255, 150))


def draw_bunch(img, hx, hy, base, r, angles=(-58, -38, -19, 0, 19, 38, 58), order=None):
    """Balloons on strings that meet at (hx, hy)."""
    d = ImageDraw.Draw(img)
    n = len(angles)
    items = []
    for i, a in enumerate(angles):
        length = base * (1.0 if i % 2 == 0 else 0.84)
        ang = math.radians(a)
        cx, cy = hx + math.sin(ang) * length, hy - math.cos(ang) * length
        items.append((cx, cy, BALLOONS[i % len(BALLOONS)]))
    for cx, cy, _ in items:
        d.line([(cx, cy + r * 1.1), ((cx + hx) / 2, (cy + hy) / 2 + r * 0.2), (hx, hy)], fill=(69, 90, 100, 255), width=max(1, int(r * 0.05)))
    for cx, cy, col in items:
        draw_balloon(img, cx, cy, r, col)


def draw_tiles(img, cx, cy, size, letters="ABC"):
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(os.path.join(FONTS, "Inter-Black.otf"), int(size * 0.62))
    gap = size * 0.16
    total = len(letters) * size + (len(letters) - 1) * gap
    x = cx - total / 2
    for ch in letters:
        d.rounded_rectangle([x, cy - size / 2, x + size, cy + size / 2], size * 0.2, fill=(255, 255, 255, 255))
        d.rounded_rectangle([x, cy + size * 0.32, x + size, cy + size / 2], size * 0.12, fill=(22, 51, 107, 255))
        d.text((x + size / 2, cy - size * 0.06), ch, font=f, fill=(22, 51, 107, 255), anchor="mm")
        x += size + gap


def draw_icon(size, rim=True):
    S = 3
    n = size * S
    img = background(n, n).convert("RGBA")
    d = ImageDraw.Draw(img)
    # a soft sun glow and two clouds
    glow = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([n * 0.15, n * 0.0, n * 0.85, n * 0.6], fill=(255, 255, 255, 90))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(n * 0.12)))
    for (x, y, w) in ((0.12, 0.12, 0.22), (0.72, 0.2, 0.18)):
        for k in range(3):
            d.ellipse([n * (x + k * w * 0.3), n * (y + (0.02 if k == 1 else 0.05)), n * (x + k * w * 0.3 + w * 0.5), n * (y + 0.12)], fill=(255, 255, 255, 190))
    draw_bunch(img, n * 0.5, n * 0.66, n * 0.36, n * 0.095)
    draw_tiles(img, n * 0.5, n * 0.83, n * 0.15)
    if rim:
        d.rounded_rectangle([n * 0.015, n * 0.015, n * 0.985, n * 0.985], n * 0.05, outline=GOLD + (255,),
                            width=int(n * 0.012))
    return img.convert("RGB").resize((size, size), Image.LANCZOS)


def make_banner(w, h, title):
    global LANG
    old, LANG = LANG, ""
    img = background(w, h)
    d = ImageDraw.Draw(img)
    ic = rounded(draw_icon(int(h * 0.78), rim=False), int(h * 0.78 * 0.18))
    img.paste(ic, (int(h * 0.11), int(h * 0.11)), ic)
    lines = [t.strip() for t in re.split("[:：]", title)]
    size = int(h * 0.15)
    while size > 8 and max(d.textlength(t, font=font(size)) for t in lines) > w - h * 1.1 - h * 0.1:
        size -= 1
    y = h / 2 - (len(lines) - 1) * size * 0.65
    for k, t in enumerate(lines):
        d.text((h * 1.0, y + k * size * 1.3), t, font=font(size), fill=GOLD if k == 0 else (255, 255, 255), anchor="lm")
    LANG = old
    return img


def make_tv_background():
    w, h = 1920, 1080
    img = background(w, h).convert("RGBA")
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    rng = random.Random(5)
    d = ImageDraw.Draw(layer)
    # clouds
    for (x, y, sc) in ((250, 160, 1.0), (1400, 110, 1.3), (900, 300, 0.8), (1650, 420, 0.9), (150, 520, 0.7)):
        for k in range(4):
            r = 60 * sc
            d.ellipse([x + k * 55 * sc - r, y - r * (0.8 if k % 2 else 1.0), x + k * 55 * sc + r, y + r * 0.8], fill=(255, 255, 255, 120))
    img.alpha_composite(layer)
    # faint balloons that float up
    balloons = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for i in range(16):
        x, y = rng.randint(60, w - 60), rng.randint(120, h - 40)
        r = rng.choice((38, 48, 60))
        draw_balloon(balloons, x, y, r, BALLOONS[i % len(BALLOONS)])
        ImageDraw.Draw(balloons).line([(x, y + r * 1.1), (x + rng.randint(-14, 14), y + r * 3.2)], fill=(69, 90, 100, 255), width=2)
    balloons.putalpha(Image.eval(balloons.split()[3], lambda v: int(v * 0.42)))
    img.alpha_composite(balloons)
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


def make_feature_graphic(lang, title, tagline):
    w, h = 1024, 500
    img = background(w, h).convert("RGBA")
    src = os.path.join(RAW, lang, "playing-1920x1200.png")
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
    parts = [p.strip() for p in re.split("[:：]", title)]
    if len(parts) == 1 and " " in title:
        words = title.split()
        k = min(range(1, len(words)), key=lambda i: abs(len(" ".join(words[:i])) - len(" ".join(words[i:]))))
        parts = [" ".join(words[:k]), " ".join(words[k:])]
    size = 62
    while size > 26 and max(d.textlength(p, font=font(size)) for p in parts) > max_w:
        size -= 2
    y = 120
    for k, p in enumerate(parts):
        d.text((44, y), p, font=font(size), fill=GOLD if k == 0 else (240, 248, 246), anchor="lm")
        y += int(size * 1.2)
    ts = 28
    ft = font(ts, bold=False)
    lines = wrap(d, tagline, ft, max_w) if lang != "ja" else tagline.split("\n")
    while ts > 16 and (len(lines) > 3 or max(d.textlength(t, font=ft) for t in lines) > max_w):
        ts -= 1
        ft = font(ts, bold=False)
        lines = wrap(d, tagline, ft, max_w) if lang != "ja" else tagline.split("\n")
    y += 22
    for t in lines:
        d.text((44, y), t, font=ft, fill=(205, 235, 228), anchor="lm")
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
