#!/usr/bin/env python3
"""Unica fonte dei conteggi ABT Lab: LabCatalog.json.

Genera:
  ABTWallet/ABTWallet/LabCatalogGenerated.swift
  ABTWallet/ABTWallet/LabDestinationsGenerated.swift
  README.md

Uso:
  python3 scripts/lab_catalog.py --write
  python3 scripts/lab_catalog.py --check
"""
import argparse
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATALOG_PATH = os.path.join(ROOT, "LabCatalog.json")
SWIFT_CATALOG = os.path.join(ROOT, "ABTWallet", "LabCatalogGenerated.swift")
SWIFT_DESTINATIONS = os.path.join(ROOT, "ABTWallet", "LabDestinationsGenerated.swift")
README_PATH = os.path.join(ROOT, "README.md")

HEADER = "// Generato da scripts/lab_catalog.py da LabCatalog.json. Non modificare a mano.\n"


def load_catalog():
    with open(CATALOG_PATH, encoding="utf-8") as handle:
        data = json.load(handle)
    groups = data["groups"]
    functions = data["functions"]
    group_ids = [g["id"] for g in groups]
    if len(group_ids) != len(set(group_ids)):
        raise ValueError("id gruppo duplicato")
    function_ids = [f["id"] for f in functions]
    if len(function_ids) != len(set(function_ids)):
        raise ValueError("id funzione duplicato")
    destinations = [f["destination"] for f in functions]
    if len(destinations) != len(set(destinations)):
        raise ValueError("destinazione duplicata")
    for item in functions:
        if item["group"] not in group_ids:
            raise ValueError("gruppo sconosciuto per %s" % item["id"])
        if not isinstance(item.get("e2e", True), bool):
            raise ValueError("e2e non booleano per %s" % item["id"])
    for group in groups:
        if group["tier"] not in ("free", "pro"):
            raise ValueError("tier non valido per %s" % group["id"])
    return groups, functions


def swift_string(value):
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def render_catalog(groups, functions):
    lines = [HEADER, "import Foundation\n", ""]
    lines.append("enum LabTier: String, Hashable {")
    lines.append("    case free")
    lines.append("    case pro")
    lines.append("}\n")
    lines.append("struct LabCatalogGroup: Identifiable, Hashable {")
    lines.append("    let id: String")
    lines.append("    let title: String")
    lines.append("    let tier: LabTier")
    lines.append("}\n")
    lines.append("struct LabCatalogFunction: Identifiable, Hashable {")
    lines.append("    let id: String")
    lines.append("    let groupID: String")
    lines.append("    let title: String")
    lines.append("    let subtitle: String")
    lines.append("    let icon: String")
    lines.append("    let destination: String")
    lines.append("    let e2e: Bool")
    lines.append("}\n")
    lines.append("enum LabCatalog {")
    lines.append("    static let groups: [LabCatalogGroup] = [")
    for group in groups:
        lines.append("        LabCatalogGroup(id: %s, title: %s, tier: .%s)," % (
            swift_string(group["id"]), swift_string(group["title"]), group["tier"]))
    lines.append("    ]\n")
    lines.append("    static let functions: [LabCatalogFunction] = [")
    for item in functions:
        lines.append("        LabCatalogFunction(id: %s, groupID: %s, title: %s, subtitle: %s, icon: %s, destination: %s, e2e: %s)," % (
            swift_string(item["id"]), swift_string(item["group"]), swift_string(item["title"]),
            swift_string(item["subtitle"]), swift_string(item["icon"]), swift_string(item["destination"]),
            "true" if item.get("e2e", True) else "false"))
    lines.append("    ]\n")
    lines.append("    static var total: Int { functions.count }")
    lines.append("    static var groupCount: Int { groups.count }")
    lines.append("    static var freeGroups: [LabCatalogGroup] { groups.filter { $0.tier == .free } }")
    lines.append("    static var proGroups: [LabCatalogGroup] { groups.filter { $0.tier == .pro } }")
    lines.append("    static var freeCount: Int { functions.filter { group($0.groupID)?.tier == .free }.count }")
    lines.append("    static var proCount: Int { functions.filter { group($0.groupID)?.tier == .pro }.count }")
    lines.append("    static var e2eFunctions: [LabCatalogFunction] { functions.filter { $0.e2e } }")
    lines.append("    static var e2eCount: Int { e2eFunctions.count }")
    lines.append("    static func group(_ id: String) -> LabCatalogGroup? { groups.first { $0.id == id } }")
    lines.append("    static func functions(in groupID: String) -> [LabCatalogFunction] { functions.filter { $0.groupID == groupID } }")
    lines.append("    static func function(_ id: String) -> LabCatalogFunction? { functions.first { $0.id == id } }")
    lines.append("}")
    lines.append("")
    return "\n".join(lines)


def render_destinations(groups, functions):
    lines = [HEADER, "import SwiftUI\n", ""]
    lines.append("enum LabDestinations {")
    lines.append("    static func anyView(for destination: String) -> AnyView {")
    lines.append("        switch destination {")
    for item in functions:
        lines.append("        case %s: return AnyView(%s())" % (
            swift_string(item["destination"]), item["destination"]))
    lines.append("        default: return AnyView(LabMissingFunctionView(name: destination))")
    lines.append("        }")
    lines.append("    }")
    lines.append("}")
    lines.append("")
    return "\n".join(lines)


def render_readme(groups, functions):
    free = [g for g in groups if g["tier"] == "free"]
    pro = [g for g in groups if g["tier"] == "pro"]
    free_count = sum(1 for f in functions if any(g["id"] == f["group"] and g["tier"] == "free" for g in groups))
    pro_count = len(functions) - free_count
    lines = [
        "# ABT Vault",
        "",
        "Portafoglio iOS con pagamenti contactless, mercati, AI e un laboratorio di funzioni locali.",
        "",
        "## Interfaccia",
        "",
        "Il linguaggio visivo segue le wallet professionali: fondo grafite, superfici piatte",
        "con bordi sottili, un solo accento lavanda e la famiglia **Inter** (JetBrains Mono per",
        "numeri e codici). La navigazione principale è una barra inferiore a cinque destinazioni:",
        "Portafoglio, Liquidità, Mercati, Carte e News. Colore di accento, tema e sfondo restano",
        "personalizzabili da Impostazioni → Aspetto.",
        "",
        "## Personalizzazione",
        "",
        "Lo **Studio del profilo** raccoglie cornici per l'avatar (anche animate: pulsante,",
        "rotante, cometa, scintille, nebulosa, cyber), sfondi animati (aurora, lava, neon,",
        "galassia, ologramma e oro vivi), stili del nome (cromo, ologramma, fuoco, scintilla)",
        "e titoli con badge colorati e animati per rarità (comune, raro, epico, leggendario",
        "e mitico); il titolo personalizzato ha testo e icona scegliibili. I badge di ruolo",
        "(OWNER, FONDATORE, ADMIN, CEO, MODERATORE, STAFF,",
        "PARTNER) possono essere sbloccati solo dall'account owner. Gli altri cosmetici si",
        "sbloccano con i traguardi del profilo; l'account owner li ha tutti disponibili.",
        "Lo stile scelto compare nella home, nella card profilo e nel profilo pubblico, e",
        "viaggia con il backup dell'account sul server. In Impostazioni → Aspetto si",
        "scelgono accento, tema e sfondo.",
        "",
        "## ABT Lab",
        "",
        "**%d funzioni** in **%d gruppi**: **%d Free** in %d gruppi e **%d Pro** in %d gruppi." % (
            len(functions), len(groups), free_count, len(free), pro_count, len(pro)),
        "",
        "Il numero qui sopra, il badge nella schermata Lab, il paywall e l'onboarding leggono tutti da",
        "`LabCatalog.json`. Le **%d funzioni nuove** sono aperte una per una dalla matrice E2E." % len([f for f in functions if f.get("e2e", True)]),
        "Per aggiornare i testi dopo una modifica al catalogo:",
        "",
        "```bash",
        "python3 scripts/lab_catalog.py --write",
        "python3 scripts/lab_catalog.py --check",
        "```",
        "",
        "| # | Gruppo | Accesso | Funzioni |",
        "|---|--------|---------|----------|",
    ]
    for index, group in enumerate(groups, start=1):
        count = sum(1 for f in functions if f["group"] == group["id"])
        lines.append("| %d | %s | %s | %d |" % (
            index, group["title"], "Free" if group["tier"] == "free" else "Pro", count))
    lines += [
        "",
        "## Build",
        "",
        "Il progetto richiede Xcode 26 e iOS 17 o successivo. La build è senza firma:",
        "",
        "```bash",
        "xcodebuild -project ABTWallet/ABTWallet.xcodeproj -scheme ABTWallet \\",
        "  -configuration Release -destination 'generic/platform=iOS' \\",
        "  CODE_SIGNING_ALLOWED=NO build",
        "```",
        "",
        "La CI (`build-ipa.yml`) compila l'IPA, verifica metadati e dimensione sotto 1 GB,",
        "apre le schermate principali sul simulatore e controlla che non ci siano crash o warning.",
        "",
        "## Server gratuito",
        "",
        "Il backend è un Cloudflare Worker pubblicato su Freebuff Sites, con database D1 e archivio R2",
        "sul piano gratuito: <https://abt-wallet-annunci-ogku30.freebuff.site>. Il codice è in",
        "`server/worker.js` (manifest `server/deploy.json`).",
        "",
        "| Funzione | Endpoint |",
        "|----------|----------|",
        "| Stato del servizio | `GET /api/health` |",
        "| Annunci pubblici | `GET /api/announcements` |",
        "| Pubblica annuncio (chiave owner) | `POST /api/announcements` |",
        "| Classifica globale opt-in | `GET/POST /api/profiles` |",
        "| Backup account | `POST /api/account/save` |",
        "| Ripristino con codice email | `POST /api/recovery/request`, `POST /api/recovery/verify`, `POST /api/account/restore` |",
        "| Immagini annunci | `POST /api/upload`, `GET /api/image/:key` |",
        "",
        "L'app usa il server per annunci, classifica e backup del profilo, e mostra lo stato in",
        "Impostazioni → Server e sincronizzazione. Se il server non risponde tutto continua a",
        "funzionare con i dati locali e la sincronizzazione riparte da sola. Il backup automatico",
        "parte all'avvio e quando l'app torna in primo piano; l'indirizzo del server è modificabile",
        "dalla stessa schermata.",
        "",
        "## Dati",
        "",
        "Profilo, pagamenti e stato delle funzioni restano sul dispositivo anche senza rete. Con il",
        "server attivo vengono condivisi solo annunci, nome/valore della classifica opt-in e backup",
        "dell'account. AI e MCP usano solo i server configurati dall'utente; nessuna chiave è inclusa",
        "nel repository.",
        "",
    ]
    return "\n".join(lines)


def write_if_changed(path, content, check):
    current = None
    if os.path.exists(path):
        with open(path, encoding="utf-8") as handle:
            current = handle.read()
    if current == content:
        return True
    if check:
        print("da aggiornare: %s" % os.path.relpath(path, ROOT))
        return False
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(content)
    print("scritto: %s" % os.path.relpath(path, ROOT))
    return True


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--write", action="store_true")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if not args.write and not args.check:
        parser.error("usa --write o --check")
    groups, functions = load_catalog()
    ok = True
    ok &= write_if_changed(SWIFT_CATALOG, render_catalog(groups, functions), args.check)
    ok &= write_if_changed(SWIFT_DESTINATIONS, render_destinations(groups, functions), args.check)
    ok &= write_if_changed(README_PATH, render_readme(groups, functions), args.check)
    if args.check and not ok:
        print("Catalogo non allineato: esegui python3 scripts/lab_catalog.py --write")
        return 1
    print("Catalogo OK: %d funzioni, %d gruppi, %d Free, %d Pro" % (
        len(functions), len(groups),
        sum(1 for f in functions if any(g["id"] == f["group"] and g["tier"] == "free" for g in groups)),
        sum(1 for f in functions if any(g["id"] == f["group"] and g["tier"] == "pro" for g in groups))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
