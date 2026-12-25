#!/usr/bin/env python3
"""Checks the content of this app without needing Flutter.

    python3 tools/validate_content.py

Checks:
  * every language file has exactly the same keys as English and keeps the {placeholders}
  * titles are at most 30 characters
  * the language list in lib/core/app_config.dart matches the files in assets/i18n/
  * every power card and every stop of the tour has a text
  * every text key used in the Dart code exists
"""
import json
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(__file__), "..")
I18N = os.path.join(ROOT, "assets", "i18n")
CONFIG = os.path.join(ROOT, "lib", "core", "app_config.dart")
TEXTS = ["rule_eights", "rule_twos", "rule_queens", "rule_aces", "rule_sevens"] + [f"stop_{i}" for i in range(4)]

errors = []


def err(msg):
    errors.append(msg)
    print("ERROR:", msg)


def load(lang):
    return json.load(open(os.path.join(I18N, lang + ".json"), encoding="utf-8"))


def check_i18n():
    files = sorted(f[:-5] for f in os.listdir(I18N) if f.endswith(".json"))
    if "en" not in files:
        err("assets/i18n/en.json missing")
        return {}
    en = load("en")
    ph = re.compile(r"\{[a-z_]+\}")
    for lang in files:
        t = load(lang)
        for k in en:
            if k not in t:
                err(f"{lang}: missing key {k}")
            elif not t[k].strip():
                err(f"{lang}: empty text for {k}")
            elif sorted(ph.findall(t[k])) != sorted(ph.findall(en[k])):
                err(f"{lang}: placeholders of {k} differ from English")
        for k in t:
            if k not in en:
                err(f"{lang}: extra key {k}")
        if len(t.get("app_title", "")) > 30:
            err(f"{lang}: app_title longer than 30 characters")
    cfg = open(CONFIG, encoding="utf-8").read()
    block = re.search(r"languages = \{(.*?)\};", cfg, re.S)
    codes = sorted(re.findall(r"'([a-z]{2})':", block.group(1))) if block else []
    if codes != files:
        err(f"app_config languages {codes} != files {files}")
    for key in TEXTS:
        if key not in en:
            err(f"no text {key}")
    return en


def check_keys_used(en):
    used = set()
    quoted = set()
    for dp, _, fs in os.walk(os.path.join(ROOT, "lib")):
        for f in fs:
            if f.endswith(".dart"):
                src = open(os.path.join(dp, f), encoding="utf-8").read()
                used |= set(re.findall(r"\.t\('([a-z_0-9]+)'", src))
                quoted |= set(re.findall(r"'([a-z]+_?[a-z_0-9]*)'", src))
    for k in sorted(used):
        if k not in en:
            err(f"Dart code uses text '{k}' that is not in en.json")
    unused = [k for k in en if k not in used and k not in quoted and k not in TEXTS and not k.startswith("suit_")]
    if unused:
        print("note: texts not used by the code:", ", ".join(unused))


if __name__ == "__main__":
    en = check_i18n()
    check_keys_used(en)
    if errors:
        sys.exit(f"{len(errors)} problem(s)")
    print("content OK")
