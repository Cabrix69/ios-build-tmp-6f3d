#!/usr/bin/env python3
"""Controlla che ogni funzione e2e del catalogo abbia una schermata persistente
e che la CI esegua davvero la matrice completa, non un campione."""
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATALOG = os.path.join(ROOT, "LabCatalog.json")
APP = os.path.join(ROOT, "ABTWallet")
WORKFLOW = os.path.join(ROOT, ".github", "workflows", "build-ipa.yml")
FORBIDDEN = ("coming soon", "presto disponibile", "segnaposto", "todo:")


def view_blocks():
    blocks = {}
    for path in glob.glob(os.path.join(APP, "*.swift")):
        text = open(path, encoding="utf-8").read()
        for match in re.finditer(r"struct\s+(\w+)\s*:\s*View\s*\{", text):
            start = match.end() - 1
            depth = 0
            end = len(text)
            for index in range(start, len(text)):
                if text[index] == "{":
                    depth += 1
                elif text[index] == "}":
                    depth -= 1
                    if depth == 0:
                        end = index + 1
                        break
            blocks[match.group(1)] = (text[start:end], path)
    return blocks


def main():
    data = json.load(open(CATALOG, encoding="utf-8"))
    e2e = [f for f in data["functions"] if f.get("e2e", True)]
    if not e2e:
        print("errore: nessuna funzione e2e")
        return 1

    blocks = view_blocks()
    errors = []
    for function in e2e:
        destination = function["destination"]
        block = blocks.get(destination)
        if block is None:
            errors.append("destinazione senza View: %s" % destination)
            continue
        body, path = block
        if "@LabStored" not in body:
            errors.append("schermata senza @LabStored: %s (%s)" % (destination, os.path.basename(path)))
        lowered = body.lower()
        for word in FORBIDDEN:
            if word in lowered:
                errors.append("testo segnaposto '%s' in %s" % (word, destination))

    harness = open(os.path.join(APP, "SmokeHarness.swift"), encoding="utf-8").read()
    matrix = open(os.path.join(APP, "LabE2EMatrix.swift"), encoding="utf-8").read()
    if "lab-matrix" not in harness or "LabMatrixView" not in harness:
        errors.append("rotta lab-matrix assente da SmokeHarness")
    if "e2eFunctions" not in matrix:
        errors.append("la matrice non usa LabCatalog.e2eFunctions")
    if "invalidApplied" not in matrix or "keys" not in matrix:
        errors.append("la matrice non verifica input non validi o persistenza")

    workflow = open(WORKFLOW, encoding="utf-8").read()
    if "-abt-smoke-route lab-matrix" not in workflow:
        errors.append("la CI non esegue la matrice lab-matrix")
    if "-abt-matrix-phase" not in workflow or "for PHASE in seed verify" not in workflow:
        errors.append("la CI non esegue le due fasi seed/verify")
    if "SAMPLE_IDS" in workflow and "lab-matrix" not in workflow:
        errors.append("la CI usa ancora solo il campione")

    if errors:
        for error in errors:
            print("errore: %s" % error)
        return 1
    print("Matrice E2E OK: %d funzioni nuove coperte, input e persistenza inclusi" % len(e2e))
    return 0


if __name__ == "__main__":
    sys.exit(main())
