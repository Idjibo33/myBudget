#!/usr/bin/env python3
"""Génère tous les assets d'identité MyBudget à partir du monogramme M-Enveloppe.

Le dessin est volontairement géométrique et plat, avec de vraies découpes
transparentes (compatibles mode sombre et icône monochrome Android 13+) et un
sur-échantillonnage 4x appliqué aussi bien au glyphe qu'à la tuile.
Les fichiers générés sont versionnés ; ce script sert à les régénérer à
l'identique (``pip install pillow`` suffit).
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

RACINE = Path(__file__).resolve().parent.parent

# Palette de la marque (identique à lib/constants.dart).
TEAL = (0, 121, 107, 255)
BLANC = (255, 255, 255, 255)
TRANSPARENT = (0, 0, 0, 0)

SUR_ECHANTILLONNAGE = 4


def _pt(x: float, y: float, taille: int) -> tuple[int, int]:
    return (round(x * taille), round(y * taille))


def _boite(
    rect: tuple[float, float, float, float],
    taille: int,
) -> tuple[int, int, int, int]:
    """Convertit un rectangle normalisé (0..1) en pixels."""
    x0, y0, x1, y1 = rect
    return (
        round(x0 * taille),
        round(y0 * taille),
        round(x1 * taille),
        round(y1 * taille),
    )


def _poly_cutout(image: Image.Image, pts: list[tuple[int, int]]) -> None:
    """Perfore (alpha = 0) un polygone dans le glyphe RGBA."""
    masque = Image.new("L", image.size, 255)
    ImageDraw.Draw(masque).polygon(pts, fill=0)
    _, _, _, alpha = image.split()
    alpha = Image.composite(alpha, Image.new("L", image.size, 0), masque)
    image.putalpha(alpha)


def _line_cutout(
    image: Image.Image,
    pts: list[tuple[int, int]],
    epaisseur: int,
) -> None:
    """Perfore (alpha = 0) un trait épais aux extrémités arrondies."""
    masque = Image.new("L", image.size, 255)
    d = ImageDraw.Draw(masque)
    d.line(pts, fill=0, width=epaisseur, joint="curve")
    rayon = epaisseur // 2
    for px, py in pts:
        d.ellipse((px - rayon, py - rayon, px + rayon, py + rayon), fill=0)
    _, _, _, alpha = image.split()
    alpha = Image.composite(alpha, Image.new("L", image.size, 0), masque)
    image.putalpha(alpha)


def _glyphe(taille: int) -> Image.Image:
    """Dessine le monogramme M-Enveloppe blanc avec vraies découpes alpha."""
    image = Image.new("RGBA", (taille, taille), TRANSPARENT)
    d = ImageDraw.Draw(image)

    # Corps d'enveloppe centré optiquement (0.18..0.82 en X, 0.23..0.77 en Y).
    d.rounded_rectangle(
        _boite((0.18, 0.23, 0.82, 0.77), taille),
        radius=round(taille * 0.10),
        fill=BLANC,
    )

    # Découpe en V du rabat supérieur (forme le pli central du M).
    epaisseur_coupe = max(2, round(taille * 0.068))
    _line_cutout(
        image,
        [
            _pt(0.24, 0.27, taille),
            _pt(0.50, 0.52, taille),
            _pt(0.76, 0.27, taille),
        ],
        epaisseur_coupe,
    )

    # Découpe triangulaire supérieure pour dégager la tête du M.
    _poly_cutout(
        image,
        [
            _pt(0.31, 0.19, taille),
            _pt(0.69, 0.19, taille),
            _pt(0.50, 0.39, taille),
        ],
    )

    # Découpe inférieure entre les deux jambes du M (évoque le pli bas).
    _poly_cutout(
        image,
        [
            _pt(0.35, 0.80, taille),
            _pt(0.65, 0.80, taille),
            _pt(0.65, 0.65, taille),
            _pt(0.50, 0.72, taille),
            _pt(0.35, 0.65, taille),
        ],
    )
    return image


def glyphe(taille: int, *, echelle: float = 1.0) -> Image.Image:
    """Glyphe blanc antialiased, optionnellement cadré dans une zone de sécurité."""
    grand = taille * SUR_ECHANTILLONNAGE
    if echelle >= 0.999:
        return _glyphe(grand).resize((taille, taille), Image.Resampling.LANCZOS)

    canevas = Image.new("RGBA", (grand, grand), TRANSPARENT)
    cote = round(grand * echelle)
    marque = _glyphe(cote)
    marge = (grand - cote) // 2
    canevas.alpha_composite(marque, (marge, marge))
    return canevas.resize((taille, taille), Image.Resampling.LANCZOS)


def tuile(
    taille: int,
    *,
    masquable: bool = False,
    rond: bool = False,
) -> Image.Image:
    """Construit l'icône complète (fond teal + glyphe) sur-échantillonnée 4x."""
    grand = taille * SUR_ECHANTILLONNAGE
    image = Image.new("RGBA", (grand, grand), TRANSPARENT)
    d = ImageDraw.Draw(image)
    if masquable:
        # Fond plein : les bords seront masqués par le launcher.
        d.rectangle((0, 0, grand - 1, grand - 1), fill=TEAL)
    elif rond:
        d.ellipse((0, 0, grand - 1, grand - 1), fill=TEAL)
    else:
        d.rounded_rectangle(
            (0, 0, grand - 1, grand - 1),
            radius=round(grand * 0.22),
            fill=TEAL,
        )

    echelle = 0.78 if masquable else (0.86 if rond else 1.0)
    cote = round(grand * echelle)
    marque = _glyphe(cote)
    marge = (grand - cote) // 2
    image.alpha_composite(marque, (marge, marge))
    return image.resize((taille, taille), Image.Resampling.LANCZOS)


def ecrit(image: Image.Image, chemin: str) -> None:
    cible = RACINE / chemin
    cible.parent.mkdir(parents=True, exist_ok=True)
    image.save(cible)
    print(f"  {chemin} ({image.width}x{image.height})")


def main() -> None:
    print("Assets de marque MyBudget (monogramme M-Enveloppe) :")

    # Marque utilisée dans l'application (glyphe blanc seul) et sa tuile.
    ecrit(glyphe(512), "assets/images/logo_foreground.png")
    ecrit(tuile(512), "assets/images/logo.png")

    # Web / PWA.
    ecrit(tuile(16), "web/favicon.png")
    ecrit(tuile(180), "web/icons/apple-touch-icon.png")
    ecrit(tuile(192), "web/icons/Icon-192.png")
    ecrit(tuile(512), "web/icons/Icon-512.png")
    ecrit(tuile(192, masquable=True), "web/icons/Icon-maskable-192.png")
    ecrit(tuile(512, masquable=True), "web/icons/Icon-maskable-512.png")

    # Android : icônes legacy (carrée arrondie + ronde).
    for nom, taille in [
        ("mdpi", 48),
        ("hdpi", 72),
        ("xhdpi", 96),
        ("xxhdpi", 144),
        ("xxxhdpi", 192),
    ]:
        ecrit(tuile(taille), f"android/app/src/main/res/mipmap-{nom}/ic_launcher.png")
        ecrit(
            tuile(taille, rond=True),
            f"android/app/src/main/res/mipmap-{nom}/ic_launcher_round.png",
        )

    # Android : icônes adaptatives + monochrome Android 13+ (zone de sécurité 66/108).
    for nom, taille in [
        ("mdpi", 108),
        ("hdpi", 162),
        ("xhdpi", 216),
        ("xxhdpi", 324),
        ("xxxhdpi", 432),
    ]:
        couche = glyphe(taille, echelle=0.72)
        ecrit(
            couche,
            f"android/app/src/main/res/mipmap-{nom}/ic_launcher_foreground.png",
        )
        ecrit(
            couche,
            f"android/app/src/main/res/mipmap-{nom}/ic_launcher_monochrome.png",
        )

    # iOS.
    appicon = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    for nom, taille in [
        ("Icon-App-20x20@1x.png", 20),
        ("Icon-App-20x20@2x.png", 40),
        ("Icon-App-20x20@3x.png", 60),
        ("Icon-App-29x29@1x.png", 29),
        ("Icon-App-29x29@2x.png", 58),
        ("Icon-App-29x29@3x.png", 87),
        ("Icon-App-40x40@1x.png", 40),
        ("Icon-App-40x40@2x.png", 80),
        ("Icon-App-40x40@3x.png", 120),
        ("Icon-App-60x60@2x.png", 120),
        ("Icon-App-60x60@3x.png", 180),
        ("Icon-App-76x76@1x.png", 76),
        ("Icon-App-76x76@2x.png", 152),
        ("Icon-App-83.5x83.5@2x.png", 167),
        ("Icon-App-1024x1024@1x.png", 1024),
    ]:
        ecrit(tuile(taille), f"{appicon}/{nom}")

    # iOS : images de lancement (le storyboard attend un carré 168x185 pts).
    lance = "ios/Runner/Assets.xcassets/LaunchImage.imageset"
    for nom, taille in [
        ("LaunchImage.png", (168, 185)),
        ("LaunchImage@2x.png", (336, 370)),
        ("LaunchImage@3x.png", (504, 555)),
    ]:
        grand = Image.new("RGBA", (taille[0] * 4, taille[1] * 4), TRANSPARENT)
        cote = round(min(grand.size) * 0.62)
        marque = _glyphe(cote)
        grand.alpha_composite(
            marque,
            ((grand.width - cote) // 2, (grand.height - cote) // 2),
        )
        ecrit(grand.resize(taille, Image.Resampling.LANCZOS), f"{lance}/{nom}")

    # Windows : plusieurs tailles dans un seul .ico.
    tailles_ico = [
        (16, 16),
        (24, 24),
        (32, 32),
        (48, 48),
        (64, 64),
        (128, 128),
        (256, 256),
    ]
    cible = RACINE / "windows/runner/resources/app_icon.ico"
    cible.parent.mkdir(parents=True, exist_ok=True)
    tuile(256).save(cible, sizes=tailles_ico)
    print(f"  windows/runner/resources/app_icon.ico {tailles_ico}")

    # Linux : icône installée dans le thème hicolor.
    ecrit(
        tuile(512),
        "linux/runner/resources/icons/hicolor/512x512/apps/com.mybudget.app.png",
    )


if __name__ == "__main__":
    main()
