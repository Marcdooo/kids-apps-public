#!/usr/bin/env python3
"""Writes assets/i18n/<lang>.json for all seven languages (single source of the texts)."""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hangman_texts import T as D

KEYS = list(D["en"])

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "i18n")
os.makedirs(root, exist_ok=True)
# the "Our apps" texts are shared by all apps (repo tools/add_store_links.py)
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "tools"))
from add_store_links import TEXTS as STORE_TEXTS
from add_rate_prompt import TEXTS as RATE_TEXTS
for lang, vals in D.items():
    assert set(vals) == set(KEYS), (lang, set(vals) ^ set(KEYS))
    with open(os.path.join(root, lang + ".json"), "w", encoding="utf-8") as f:
        table = {k: vals[k] for k in KEYS}
        table.update({k: v[lang] for k, v in STORE_TEXTS.items()})
        table.update({k: v[lang] for k, v in RATE_TEXTS.items()})
        json.dump(table, f, ensure_ascii=False, indent=2)
        f.write("\n")
print("wrote", len(D), "languages,", len(KEYS), "keys")
