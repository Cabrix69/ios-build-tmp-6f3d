#!/usr/bin/env python3
"""Blocca i conteggi Lab scritti a mano: devono venire dal catalogo."""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
BAD = [
    r"(?<!\d)110 funzioni", r"(?<!\d)100 funzioni", r"(?<!\d)30 funzioni",
    r"(?<!\d)110 FUNZIONI", r"(?<!\d)100 FUNZIONI", r"(?<!\d)30 FUNZIONI",
    r"Centodieci", r"undici gruppi",
]
files = list((ROOT / "ABTWallet").glob("*.swift")) + [ROOT / "README.md"]
failures = []
for path in files:
    if path.name in ("LabCatalogGenerated.swift", "LabSelfTest.swift"):
        continue
    text = path.read_text(encoding="utf-8")
    for pattern in BAD:
        if re.search(pattern, text):
            failures.append(f"{path.relative_to(ROOT)}: {pattern}")
if failures:
    print("Conteggi hardcoded trovati:")
    for item in failures:
        print("-", item)
    sys.exit(1)
print("Nessun conteggio Lab hardcoded nei testi.")
