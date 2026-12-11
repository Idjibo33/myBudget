#!/usr/bin/env python3
"""Versionne les scripts de démarrage du build Web (Wasm et repli JS)."""

import hashlib
import sys
from pathlib import Path


def empreinte(contenu: bytes) -> str:
    return hashlib.sha256(contenu).hexdigest()[:16]


def remplacer(contenu: bytes, repere: bytes, remplacement: bytes) -> bytes:
    if contenu.count(repere) != 1:
        raise SystemExit(f"Entrée Web Flutter introuvable ou ambiguë : {repere!r}")
    return contenu.replace(repere, remplacement)


def versionner(dossier: Path) -> None:
    index = dossier / "index.html"
    bootstrap = dossier / "flutter_bootstrap.js"
    contenu_bootstrap = bootstrap.read_bytes()

    entrees = [
        (b'"mainJsPath":"main.dart.js"', "main.dart.js", True),
        (b'"mainWasmPath":"main.dart.wasm"', "main.dart.wasm", False),
        (b'"jsSupportRuntimePath":"main.dart.mjs"', "main.dart.mjs", False),
    ]
    for repere, fichier, obligatoire in entrees:
        if obligatoire or repere in contenu_bootstrap:
            chemin = dossier / fichier
            if not chemin.is_file():
                raise SystemExit(f"Fichier Web Flutter manquant : {chemin}")
            cle = repere.split(b":", 1)[0]
            version = empreinte(chemin.read_bytes())
            contenu_bootstrap = remplacer(
                contenu_bootstrap,
                repere,
                cle + f':"{fichier}?v={version}"'.encode(),
            )

    version_bootstrap = empreinte(contenu_bootstrap)
    contenu_index = remplacer(
        index.read_bytes(),
        b'src="flutter_bootstrap.js"',
        f'src="flutter_bootstrap.js?v={version_bootstrap}"'.encode(),
    )
    bootstrap.write_bytes(contenu_bootstrap)
    index.write_bytes(contenu_index)


if __name__ == "__main__":
    versionner(Path(sys.argv[1] if len(sys.argv) > 1 else "build/web"))
