#!/usr/bin/env python3
"""Writes assets/words/<lang>.json: the words of the game (made from the Word Search and Word Maker apps).

    python3 tools/make_words.py

Each file: {"alphabet": "ABC...", "topics": {"animals": [...], ...}, "everyday": [...]}
Topic words come from apps/wordsearch (six topics, 24 words each). Everyday words are the most
common words of apps/wordmaker (frequency order), 4 to 7 letters (Japanese 3 to 5 kana).
Japanese is written in hiragana only (katakana words are converted), so one keyboard fits all.
"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
APPS = os.path.join(HERE, "..", "..")
OUT = os.path.join(HERE, "..", "assets", "words")
LANGS = ["en", "fr", "de", "es", "it", "pt", "ja"]
TOPICS = ["animals", "food", "nature", "home", "sports", "travel"]
# names of places and months that are in the frequency lists
SKIP = {"WIEN", "BRASIL", "ESPANA", "PARIS", "MARCH", "APRIL", "JUNE", "JULY", "MAYO", "JUNHO", "JULHO",
        "MARZO", "APRILE", "MAGGIO", "GIUGNO", "LUGLIO", "JUIN", "JUILLET", "MARS", "AVRIL", "JUNI", "JULI"}
MAX_EVERYDAY = 800
SKIP_FIRST = 120


def kata_to_hira(s):
    return "".join(chr(ord(c) - 0x60) if 0x30A1 <= ord(c) <= 0x30F6 else c for c in s)


def load(app, lang):
    with open(os.path.join(APPS, app, "assets", "words", lang + ".json"), encoding="utf-8") as f:
        return json.load(f)


def main():
    os.makedirs(OUT, exist_ok=True)
    for lang in LANGS:
        ws = load("wordsearch", lang)
        topics = {}
        for t in TOPICS:
            words = []
            for w in ws[t]:
                w = kata_to_hira(w) if lang == "ja" else w
                if w not in words and 3 <= len(w) <= 10:
                    words.append(w)
            topics[t] = words
        common = load("wordmaker", lang)["common"].split()
        lo, hi = (3, 5) if lang == "ja" else (4, 7)
        everyday = []
        skipped = 0
        seen = {w for ws_ in topics.values() for w in ws_}
        for w in common:
            if lo <= len(w) <= hi and w not in seen and w not in SKIP:
                if skipped < SKIP_FIRST:  # the very first ones are mostly small grammar words
                    skipped += 1
                    continue
                everyday.append(w)
                seen.add(w)
            if len(everyday) >= MAX_EVERYDAY:
                break
        letters = set("".join(w for ws_ in topics.values() for w in ws_)) | set("".join(everyday))
        if lang != "ja":
            letters |= set("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        alphabet = "".join(sorted(letters))
        for w in [w for ws_ in topics.values() for w in ws_] + everyday:
            assert all(c in alphabet for c in w), (lang, w)
            assert all(c.isalpha() or c == "ー" for c in w), (lang, w)
        with open(os.path.join(OUT, lang + ".json"), "w", encoding="utf-8") as f:
            json.dump({"alphabet": alphabet, "topics": topics, "everyday": everyday}, f, ensure_ascii=False,
                      separators=(",", ":"))
        print(lang, "alphabet", len(alphabet), "topic words", sum(len(v) for v in topics.values()),
              "everyday", len(everyday), alphabet if lang != "ja" else "")


if __name__ == "__main__":
    main()
