#!/usr/bin/env python3
"""Makes the small font files used only to render the store screenshots (tools/fonts/).

    python3 tools/make_fonts.py

The Flutter test that renders the screenshots has no fonts of its own. This script cuts
Inter (Latin) and Noto Sans CJK JP (only the characters this app uses: the Japanese texts and store pictures) down to a few
hundred KB. Both fonts are under the SIL Open Font License. Needs fontTools and the
fonts installed in /usr/share/fonts. The app itself does not use these files.
"""
import glob
import json
import os

from fontTools import subset

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(os.path.dirname(__file__), "fonts")
INTER = "/usr/share/fonts/opentype/inter/Inter-{}.otf"
NOTO = "/usr/share/fonts/opentype/noto/NotoSansCJK-{}.ttc"


def ja_chars():
    """Every character the Japanese screens and store pictures can show."""
    chars = set()
    for v in json.load(open(os.path.join(ROOT, "assets", "i18n", "ja.json"), encoding="utf-8")).values():
        chars |= set(v)
    for extra in (os.path.join(ROOT, "store", "listing-ja.md"), os.path.join(OUT, "..", "make_store_assets.py")):
        if os.path.isfile(extra):
            chars |= {c for c in open(extra, encoding="utf-8").read() if ord(c) >= 0x3000}
    # the keys and words of the Japanese game
    words = json.load(open(os.path.join(ROOT, "assets", "words", "ja.json"), encoding="utf-8"))
    chars |= set(words["alphabet"])
    for ws in list(words["topics"].values()) + [words["everyday"]]:
        for w in ws:
            chars |= set(w)
    chars |= {chr(c) for c in range(0x20, 0x7F)} | set("×÷−±→…、。！？（）「」・€¢£¥ł")
    return "".join(sorted(chars))


def cut(src, dst, text=None, unicodes=None, number=None):
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.notdef_outline = True
    opts.name_IDs = ["*"]
    opts.hinting = False
    if number is not None:
        opts.font_number = number
    font = subset.load_font(src, opts)
    sub = subset.Subsetter(opts)
    if text is not None:
        sub.populate(text=text)
    else:
        sub.populate(unicodes=unicodes)
    sub.subset(font)
    subset.save_font(font, dst, opts)
    print(os.path.basename(dst), os.path.getsize(dst) // 1024, "KB")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    latin = list(range(0x20, 0x7F)) + list(range(0xA0, 0x180)) + [
        0x20AC, 0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D, 0x2026, 0x2212, 0xD7, 0xF7, 0x2192]
    for w in ("Regular", "SemiBold", "Bold", "ExtraBold", "Black"):
        cut(INTER.format(w), os.path.join(OUT, f"Inter-{w}.otf"), unicodes=latin)
    text = ja_chars()
    for w in ("Regular", "Bold"):
        cut(NOTO.format(w), os.path.join(OUT, f"NotoSansJP-{w}.otf"), text=text, number=0)
