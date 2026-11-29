#!/usr/bin/env python3
"""Stampa UDID, nome e runtime del miglior simulatore iPhone disponibile."""
import json
import subprocess
import sys

raw = subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"])
devices = json.loads(raw).get("devices", {})

best = None
for runtime, items in devices.items():
    if "iOS" not in runtime:
        continue
    parts = []
    for piece in runtime.split("iOS-")[-1].split("-")[:2]:
        if piece.isdigit():
            parts.append(int(piece))
    version = tuple(parts) if len(parts) == 2 else (0, 0)
    for device in items:
        name = device.get("name", "")
        if not device.get("isAvailable") or not name.startswith("iPhone"):
            continue
        # Preferisce un iPhone recente e non SE: le schermate hanno più spazio.
        priority = 0 if "SE" in name else 1
        candidate = (priority, version, name, device["udid"], runtime)
        if best is None or candidate[:3] > best[:3]:
            best = candidate

if best is None:
    print("error: nessun simulatore iPhone disponibile", file=sys.stderr)
    sys.exit(1)

print(best[3])
print(best[2])
print(best[4])
