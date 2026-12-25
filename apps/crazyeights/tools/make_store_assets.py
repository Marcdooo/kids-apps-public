#!/usr/bin/env python3
"""Generates the store assets for this app into store/ (and launcher icons).

    python3 tools/make_store_assets.py             # icons, banner, TV background into store/
    python3 tools/make_store_assets.py --launcher  # also overwrite the android launcher icons
    python3 tools/make_store_assets.py --shots     # also copy screenshots / build feature graphics

Screenshots are renders of the real screens of the app (test/screenshots_test.dart, run by
the "Render store pictures" workflow into store/raw/<lang>/<name>-<w>x<h>.png). They are
not photos of a device. The same test renders the icon and the sceneries into store/art/.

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
import shutil
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
I18N = os.path.join(ROOT, "assets", "i18n")
OUT = os.path.join(ROOT, "store")
RAW = os.path.join(OUT, "raw")
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
FONTS = os.path.join(os.path.dirname(__file__), "fonts")

SHOTS = ["game1", "tour", "home", "game4", "game5", "setup", "game7"]
ART = os.path.join(OUT, "art")
TAGLINES = {
    "en": "Eight rivals, power cards and a tour of 24 tables.",
    "fr": "Huit rivaux, des cartes spéciales et une tournée de 24 tables.",
    "de": "Acht Gegner, Aktionskarten und eine Tour über 24 Tische.",
    "es": "Ocho rivales, cartas especiales y una gira de 24 mesas.",
    "it": "Otto rivali, carte speciali e un tour di 24 tavoli.",
    "pt": "Oito rivais, cartas especiais e uma turnê de 24 mesas.",
    "ja": "8人のライバルと特殊カード。24テーブルを巡るツアー。",
}

GOLD = (255, 213, 79)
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


def background(w, h, place="city"):
    """The scenery of a stop of the tour (rendered by test/screenshots_test.dart), cut to w x h."""
    src = Image.open(os.path.join(ART, place + ".png")).convert("RGB")
    k = max(w / src.size[0], h / src.size[1])
    src = src.resize((math.ceil(src.size[0] * k), math.ceil(src.size[1] * k)), Image.LANCZOS)
    x = (src.size[0] - w) // 2
    return src.crop((x, 0, x + w, h))


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.size[0] - 1, img.size[1] - 1], radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


def draw_icon(size):
    return Image.open(os.path.join(ART, "icon.png")).convert("RGB").resize((size, size), Image.LANCZOS)


def make_banner(w, h, title):
    global LANG
    old, LANG = LANG, ""
    img = background(w, h)
    d = ImageDraw.Draw(img)
    ic = rounded(draw_icon(int(h * 0.78)), int(h * 0.78 * 0.18))
    img.paste(ic, (int(h * 0.11), int(h * 0.11)), ic)
    lines = title.rsplit(" ", 1)
    size = int(h * 0.2)
    while size > 8 and max(d.textlength(t, font=font(size)) for t in lines) > w - h * 1.1 - h * 0.1:
        size -= 1
    y = h / 2 - (len(lines) - 1) * size * 0.65
    for k, t in enumerate(lines):
        d.text((h * 1.0, y + k * size * 1.3), t, font=font(size), fill=GOLD if k == 0 else (255, 255, 255), anchor="lm")
    LANG = old
    return img


def make_tv_background():
    save(background(1920, 1080), os.path.join(OUT, "tv-background-1920x1080.jpg"), "JPEG")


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
    parts = title.rsplit(" ", 1)
    size = 62
    while size > 26 and max(d.textlength(p, font=font(size)) for p in parts) > max_w:
        size -= 2
    y = 120
    for k, p in enumerate(parts):
        d.text((44, y), p, font=font(size), fill=GOLD if k == 0 else (255, 255, 255), anchor="lm")
        y += int(size * 1.2)
    ts = 28
    ft = font(ts, bold=False)
    lines = wrap(d, tagline, ft, max_w) if lang != "ja" else tagline.replace("。", "。\n").strip().split("\n")
    while ts > 16 and (len(lines) > 3 or max(d.textlength(t, font=ft) for t in lines) > max_w):
        ts -= 1
        ft = font(ts, bold=False)
        lines = wrap(d, tagline, ft, max_w) if lang != "ja" else tagline.replace("。", "。\n").strip().split("\n")
    y += 22
    for t in lines:
        d.text((44, y), t, font=ft, fill=(225, 218, 245), anchor="lm")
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
