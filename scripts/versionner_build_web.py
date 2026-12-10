#!/usr/bin/env python3
"""Versionne les deux scripts de démarrage du build Web JavaScript."""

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
    version_application = empreinte((dossier / "main.dart.js").read_bytes())
    contenu_bootstrap = remplacer(
        bootstrap.read_bytes(),
        b'"mainJsPath":"main.dart.js"',
        f'"mainJsPath":"main.dart.js?v={version_application}"'.encode(),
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
