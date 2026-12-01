#!/usr/bin/env python3
"""Textures d'habillage du thème Azeroth (socle 3.2), générées par ce script.

Aucune illustration : des formes, des dégradés, des reliefs et des lueurs,
calculés pixel par pixel (anticrénelage par distance signée). Rien n'est
repris d'un jeu ni d'internet. Sortie déterministe, sans dépendance.

Écrit dans Ready2Quest/Libs/Socle/Media/ (recopié dans QuestCompanion par
tools/sync_socle.py) des TGA 32 bits non compressés, côtés en puissances de 2 :

  cadre.tga        64x64   cadre d'orfèvre à coins doux, en 9 tranches (marge 16) :
                           liseré noir, filet d'or en relief, ombre intérieure ;
                           centre vide. En couleurs.
  ombre.tga        64x64   ombre portée, en 9 tranches (marge 28). Noir, alpha.
  coin.tga         64x64   coin d'orfèvre (équerre à double filet, losange, crans),
                           pour l'angle haut gauche ; retourné pour les autres.
  plaque.tga       32x32   plaque en relief, en 9 tranches (marge 8) : bord noir,
                           reflet d'un pixel en haut, dégradé, ombre en bas.
                           En gris : se teinte (SetVertexColor) selon le bouton.
  creux.tga        32x32   creux, en 9 tranches (marge 8) : fond très sombre,
                           ombre intérieure en haut, filet clair en bas. En gris :
                           le filet prend la teinte, le fond reste presque noir.
  lueur_ligne.tga  256x8   filet lumineux qui s'estompe vers la droite. Blanc, alpha.
  lueur_point.tga  32x32   point lumineux (cœur + halo). Blanc, alpha.
  vignette.tga     64x64   assombrit les bords d'une fenêtre. Noir, alpha.
  anneau.tga       128x128 anneau du médaillon du compagnon : bande d'or en relief
                           (rayons 0,80 à 0,94), liserés noirs, quatre pointes,
                           ombre intérieure ; centre vide. En or : se teinte.

QuestCompanion 3.6.0 : fonds et cadres de la fiche de dresseur (cosmétiques
gagnés par les hauts faits). Motifs et dégradés à nous, sombres (le texte
de la fiche reste lisible : point le plus clair de chaque fond mesuré, contraste
≥ 4,5 avec le texte estompé du thème, tests/modules/lot36_b.lua) :

  fiche_registre.tga  256x128 fond : registre, lignes réglées, marge, losanges
  fiche_atlas.tga     256x128 fond : quadrillage, rose des vents, sceaux de cire
  fiche_renom.tga     256x128 fond : pourpre, bannière à pointe, chevrons
  fiche_pantheon.tga  256x128 fond : colonnade, rayons depuis le haut
  fiche_blason_est.tga     64x64 cadre en 9 tranches (marge 24) : double filet
                           argent bleuté, écusson losange aux coins
  fiche_blason_kalimdor.tga 64x64 idem, ambre et brique
  fiche_lauriers.tga       64x64 cadre en 9 tranches (marge 24) : filet d'or,
                           deux rameaux de laurier dans chaque coin
QuestCompanion 3.7.0 : neuf habillages de plus (récompenses de hauts faits).
Cadres en 9 tranches (marge 24), rien de peint au-delà de 12 px du bord hors
du carré de coin (19 px) : le texte de la fiche ne se pose jamais dessus.

  fiche_rang_bronze.tga / _argent / _or  64x64 cadre de rang : filet de métal,
                           losange de coin à chevron gravé, clou ; même dessin
  fiche_rang_lueur.tga     64x64 le cadre d'or et un liseré lumineux intérieur
  fiche_huit.tga           64x64 filet d'or, huit pierres de couleur (deux par coin)
  fiche_prisme.tga         64x64 filet irisé, étincelle à quatre branches aux coins
  fiche_zoologie.tga   256x128 fond : planche de naturaliste (filets, étiquettes,
                           plume et feuille gravées)
  fiche_zones_or.tga   256x128 fond : carte dorée (courbes de niveau, route, zones)
  fiche_repertoire.tga 256x128 fond : carnet d'adresses (lignes, reliure, onglets)

Ready2Quest 2.2.0 (bêta 4) : la roue des totems du chamane, écrites dans
Ready2Quest/Textures/ (propres à Ready2Quest, pas au socle). Blanches, seul
l'alpha porte la forme ; la couleur vient des jetons du thème (SetVertexColor,
SetSwipeColor). Profil : docs/r2q-chamane, spec de la sélection bêta 4.

  roue_disque.tga    256x256 disque de rayon 127, bord adouci sur un texel
  roue_part_ext.tga  256x256 lumière d'une case du bord : voile qui monte vers
                     le bord, arc clair, rien sous la couronne intérieure
  roue_part_int.tga  128x128 la même pour le favori (couronne du milieu)

Les fonds sont étirés sur la fiche (environ 780 x 470 px) : les formes sont
dessinées en coordonnées d'écran (sx, sy) pour ne pas être déformées.

L'anneau du médaillon des logos (ring) est aussi dessiné ici : tools/gen_logos.py
le reprend.

Usage : python3 -I tools/gen_ui_assets.py [--png DOSSIER]
  --png : écrit aussi chaque texture en PNG dans DOSSIER (aperçu, maquettes).
"""
import math
import os
import struct
import sys
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Ready2Quest", "Libs", "Socle", "Media")

GOLD_HI, GOLD, GOLD_LO = (246, 199, 125), (232, 165, 75), (138, 93, 34)


# ---------------------------------------------------------------------------
# Outils : couleurs, formes, fichiers
# ---------------------------------------------------------------------------
def clamp(value):
    return max(0, min(255, int(round(value))))


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(len(a)))


def rrect(x, y, w, h, r):
    """Distance signée au bord d'un rectangle arrondi (négative dedans)."""
    cx, cy = x + 0.5 - w / 2, y + 0.5 - h / 2
    qx, qy = abs(cx) - (w / 2 - r), abs(cy) - (h / 2 - r)
    return math.hypot(max(qx, 0), max(qy, 0)) + min(max(qx, qy), 0) - r


def cover(distance):
    """Part du pixel couverte par une forme dont le bord est à `distance`."""
    return max(0.0, min(1.0, 0.5 - distance))


def grey(level, alpha):
    v = clamp(level * 255)
    return (v, v, v, clamp(alpha * 255))


def tga(width, height, pixels):
    """TGA 32 bits non compressé, origine en bas à gauche, BGRA."""
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, width, height, 32, 8)
    rows = []
    for y in range(height - 1, -1, -1):
        row = bytearray()
        for x in range(width):
            r, g, b, a = pixels[y * width + x]
            row += bytes((b, g, r, a))
        rows.append(bytes(row))
    return header + b"".join(rows)


def png(width, height, pixels):
    raw = b"".join(b"\x00" + bytes(v for x in range(width) for v in pixels[y * width + x]) for y in range(height))

    def chunk(tag, body):
        return struct.pack(">I", len(body)) + tag + body + struct.pack(">I", zlib.crc32(tag + body) & 0xFFFFFFFF)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


# ---------------------------------------------------------------------------
# Les textures
# ---------------------------------------------------------------------------
def cadre(size=64, radius=4):
    pixels = []
    for y in range(size):
        for x in range(size):
            d = rrect(x, y, size, size, radius)
            depth = -d
            gold = mix(GOLD_HI, GOLD_LO, y / (size - 1))
            if depth < 1.0:                                   # liseré noir
                colour, alpha = (0, 0, 0), cover(d)
            elif depth < 2.4:                                 # filet d'or, plus sombre vers l'intérieur
                colour = mix((0, 0, 0), gold, min(1.0, depth - 1.0))
                if depth > 2.0:
                    colour = mix(colour, (10, 8, 5), (depth - 2.0) / 0.4 * 0.5)
                alpha = 1.0
            elif depth < 3.6:                                 # ombre intérieure
                colour, alpha = (0, 0, 0), 0.55 * (1 - (depth - 2.4) / 1.2)
            else:
                colour, alpha = (0, 0, 0), 0.0
            pixels.append((clamp(colour[0]), clamp(colour[1]), clamp(colour[2]), clamp(alpha * 255)))
    return size, size, pixels


def ombre(size=64, spread=22, radius=5, strength=0.78):
    pixels = []
    inner = size - 2 * spread
    for y in range(size):
        for x in range(size):
            d = rrect(x - spread, y - spread, inner, inner, radius)
            alpha = strength if d <= 0 else math.exp(-(d / (spread * 0.42)) ** 2) * strength
            pixels.append((0, 0, 0, clamp(alpha * 255)))
    return size, size, pixels


def coin(size=64):
    pixels = []

    def band(value, at, width):
        return max(0.0, min(1.0, width / 2 + 0.5 - abs(value - at)))

    def fade(value):
        return max(0.0, 1 - value / (size * 0.92)) ** 0.8
    for y in range(size):
        for x in range(size):
            alpha = max(band(y, 3.5, 2.2) * fade(x) * (x > 2), band(x, 3.5, 2.2) * fade(y) * (y > 2))          # équerre
            alpha = max(alpha, band(y, 8.5, 1.0) * fade(x * 1.35) * (x > 8), band(x, 8.5, 1.0) * fade(y * 1.35) * (y > 8))
            diamond = abs(x - 9) + abs(y - 9)                                                                    # losange
            alpha = max(alpha, max(0.0, min(1.0, 7.5 - diamond)))
            if diamond < 3.2:
                alpha = min(alpha, 0.25)
            for at in (24, 34):                                                                                  # crans
                alpha = max(alpha, max(0.0, min(1.0, 2.6 - (abs(x - at) + abs(y - 3.5)))),
                            max(0.0, min(1.0, 2.6 - (abs(y - at) + abs(x - 3.5)))))
            colour = mix(GOLD_HI, GOLD_LO, min(1.0, (x + y) / (2 * size) * 2.2))
            pixels.append((clamp(colour[0]), clamp(colour[1]), clamp(colour[2]), clamp(alpha * 255)))
    return size, size, pixels


def plaque(size=32, radius=4, top=0.86, bottom=0.50):
    pixels = []
    for y in range(size):
        for x in range(size):
            d = rrect(x, y, size, size, radius)
            depth = -d
            level = top + (bottom - top) * y / (size - 1)
            if depth < 1.0:
                level = 0.0                                   # bord noir
            elif depth < 2.0 and y < radius + 2:
                level = 1.0                                   # reflet du haut
            elif depth < 2.0 and y > size - radius - 3:
                level = bottom * 0.6                          # ombre du bas
            elif y < size * 0.45:
                level += (1.0 - level) * 0.18 * (1 - y / (size * 0.45))
            pixels.append(grey(level, cover(d)))
    return size, size, pixels


def creux(size=32, radius=3, fill=0.14):
    pixels = []
    for y in range(size):
        for x in range(size):
            d = rrect(x, y, size, size, radius)
            depth = -d
            level = fill
            if depth < 1.0:
                level = 0.55 if y < size / 2 else 1.0         # filet : sombre en haut, clair en bas
            elif y < 5:
                level = fill * max(0.0, (y - 1) / 4)          # ombre intérieure
            pixels.append(grey(level, cover(d)))
    return size, size, pixels


def lueur_ligne(width=256, height=8):
    pixels = []
    for y in range(height):
        core = math.exp(-((y + 0.5 - height / 2) / (height * 0.16)) ** 2)
        halo = math.exp(-((y + 0.5 - height / 2) / (height * 0.42)) ** 2) * 0.35
        for x in range(width):
            ramp = (1 - x / (width - 1)) ** 1.6
            pixels.append((255, 255, 255, clamp(max(core, halo) * ramp * 255)))
    return width, height, pixels


def lueur_point(size=32):
    pixels = []
    for y in range(size):
        for x in range(size):
            d = math.hypot(x + 0.5 - size / 2, y + 0.5 - size / 2) / (size / 2)
            core = max(0.0, 1 - d / 0.26) ** 0.5
            alpha = max(core, math.exp(-(d / 0.44) ** 2) * 0.55)
            pixels.append((255, 255, 255, clamp(alpha * 255)))
    return size, size, pixels


def vignette(size=64):
    pixels = []
    for y in range(size):
        for x in range(size):
            dx, dy = (x + 0.5 - size / 2) / (size / 2), (y + 0.5 - size / 2) / (size / 2)
            d = math.hypot(dx * 0.92, dy * 1.05)
            alpha = min(0.8, max(0.0, (d - 0.45) / 0.75) ** 1.7 * 0.72)
            pixels.append((0, 0, 0, clamp(alpha * 255)))
    return size, size, pixels


def ring(size=352):
    """Médaillon des logos : disque sombre, anneau d'or en relief, filet, quatre pointes."""
    pixels, centre, outer = [], size / 2, size / 2 - size * 10 / 176
    unit = size / 176

    def band(d, at, width):
        return max(0.0, min(1.0, width / 2 + 0.5 - abs(d - at)))
    for y in range(size):
        for x in range(size):
            dx, dy = x + 0.5 - centre, y + 0.5 - centre
            d, angle = math.hypot(dx, dy), math.atan2(dy, dx)
            colour, alpha = (0, 0, 0), 0.0
            if d < outer - 7 * unit:
                k = d / (outer - 7 * unit)
                colour = mix((44, 52, 62), (9, 11, 14), min(1.0, k * 1.15 + (dy / outer) * 0.25 + 0.15))
                alpha = 1.0
            lit = 0.5 - 0.5 * math.sin(angle)
            b = band(d, outer - 3 * unit, 6 * unit)
            if b > 0:
                profile = 1 - abs(d - (outer - 3 * unit)) / (3.5 * unit)
                colour = mix(colour, mix((120, 78, 26), (252, 214, 140), max(0.0, min(1.0, lit * 0.8 + profile * 0.35))), b)
                alpha = max(alpha, b)
            thin = band(d, outer - 10.5 * unit, 1.4 * unit)
            if thin > 0:
                colour = mix(colour, GOLD_HI, thin * 0.9)
                alpha = max(alpha, thin)
            edge = band(d, outer + unit, 2.2 * unit)
            if edge > 0 and b < 1:
                colour = mix(colour, (0, 0, 0), edge * (1 - b))
                alpha = max(alpha, edge * 0.9)
            for k in range(4):
                px = centre + math.cos(k * math.pi / 2) * (outer - 3 * unit)
                py = centre + math.sin(k * math.pi / 2) * (outer - 3 * unit)
                diamond = (abs(x + 0.5 - px) + abs(y + 0.5 - py)) / unit
                m = max(0.0, min(1.0, (8.5 - diamond) * unit))
                if m > 0:
                    tip = mix((252, 222, 160), (150, 100, 38), min(1.0, diamond / 8.5))
                    if diamond > 6.6:
                        tip = (20, 14, 6)
                    colour = mix(colour, tip, m)
                    alpha = max(alpha, m)
            pixels.append((clamp(colour[0]), clamp(colour[1]), clamp(colour[2]), clamp(alpha * 255)))
    return size, size, pixels


def anneau(size=128, outer=0.94, inner=0.80, shade=0.66):
    """Anneau du médaillon du compagnon : bande d'or en relief, liseré noir,
    filet clair, ombre intérieure, quatre pointes ; le centre est vide (le
    portrait 3D s'y voit). En or : la teinte d'un cadre gagné la multiplie
    (désaturée d'abord pour l'argent, l'ardoise, le bleu, le vert)."""
    pixels, centre, half = [], size / 2, size / 2
    ro, ri, rs = outer * half, inner * half, shade * half
    unit = size / 128
    mid = (ro + ri) / 2

    def band(d, at, width):
        return max(0.0, min(1.0, width / 2 + 0.5 - abs(d - at)))
    for y in range(size):
        for x in range(size):
            dx, dy = x + 0.5 - centre, y + 0.5 - centre
            d, angle = math.hypot(dx, dy), math.atan2(dy, dx)
            colour, alpha = (0, 0, 0), 0.0
            if rs < d < ri:                                   # ombre intérieure sur le portrait
                colour, alpha = (0, 0, 0), 0.6 * ((d - rs) / (ri - rs)) ** 1.6
            lit = 0.5 - 0.5 * math.sin(angle)                 # lumière d'en haut
            cov = max(0.0, min(1.0, d - ri + 0.5)) * max(0.0, min(1.0, ro - d + 0.5))
            if cov > 0:                                       # la bande d'or
                profile = 1 - abs(d - mid) / ((ro - ri) / 2)
                gold = mix(GOLD_LO, GOLD_HI, max(0.0, min(1.0, lit * 0.75 + profile * 0.45)))
                colour = mix(colour, gold, cov)
                alpha = max(alpha, cov)
            thin = band(d, ri + 1.6 * unit, 1.0 * unit)       # filet clair, au bord de l'ouverture
            if thin > 0 and cov > 0:
                colour = mix(colour, mix(GOLD_HI, (255, 240, 205), 0.4), thin * 0.8)
            for at, width, strength in ((ri, 1.4 * unit, 0.85), (ro, 1.6 * unit, 0.9)):   # liserés noirs
                edge = band(d, at, width)
                if edge > 0:
                    colour = mix(colour, (0, 0, 0), edge * strength)
                    alpha = max(alpha, edge * strength)
            for k in range(4):                                # quatre pointes sur la bande
                px = centre + math.cos(k * math.pi / 2) * mid
                py = centre + math.sin(k * math.pi / 2) * mid
                diamond = (abs(x + 0.5 - px) + abs(y + 0.5 - py)) / unit
                m = max(0.0, min(1.0, 7.5 - diamond))
                if m > 0:
                    tip = mix((255, 232, 176), GOLD_LO, min(1.0, diamond / 7.5))
                    if diamond > 5.8:
                        tip = (20, 14, 6)
                    colour = mix(colour, tip, m)
                    alpha = max(alpha, m)
            pixels.append((clamp(colour[0]), clamp(colour[1]), clamp(colour[2]), clamp(alpha * 255)))
    return size, size, pixels


# ---------------------------------------------------------------------------
# QuestCompanion 3.6.0 : fonds et cadres de la fiche de dresseur
# ---------------------------------------------------------------------------
CARD_W, CARD_H = 256, 128
CARD_SCREEN = (780.0, 470.0)       # taille d'écran approchée de la fiche


def card_pixels(shade):
    """Fond opaque : shade(sx, sy, u, v) -> (r, g, b) en 0..255, sx/sy en px d'écran."""
    pixels = []
    kx, ky = CARD_SCREEN[0] / CARD_W, CARD_SCREEN[1] / CARD_H
    for y in range(CARD_H):
        for x in range(CARD_W):
            sx, sy = (x + 0.5) * kx, (y + 0.5) * ky
            r, g, b = shade(sx, sy, (x + 0.5) / CARD_W, (y + 0.5) / CARD_H)
            pixels.append((clamp(r), clamp(g), clamp(b), 255))
    return CARD_W, CARD_H, pixels


def line(value, at, width):
    """Couverture d'un filet de largeur `width` centré sur `at`."""
    return max(0.0, min(1.0, width / 2 + 0.5 - abs(value - at)))


def add(colour, amount, tint=(1.0, 1.0, 1.0)):
    return tuple(colour[i] + amount * tint[i] for i in range(3))


def fiche_registre():
    def shade(sx, sy, u, v):
        c = mix((30, 23, 15), (17, 13, 9), v)
        rule = line((sy - 70) % 22, 0, 3.0) if sy > 64 else 0.0                    # lignes du registre
        c = add(c, 10 * rule, (1.0, 0.85, 0.6))
        c = add(c, 16 * line(sx, 58, 3.2), (1.0, 0.30, 0.22))                    # marge
        c = add(c, 12 * max(line(sy, 58, 3.2), line(sy, 66, 2.2)), (1.0, 0.85, 0.6))  # double trait d'en-tête
        dx, dy = (sx - 11) % 66 - 33, (sy - 11) % 66 - 33                          # losanges en filigrane
        dd = abs(dx) + abs(dy)
        c = add(c, 9 * max(0.0, min(1.0, 9.5 - dd)) * min(1.0, max(0.0, dd - 4.0)), (1.0, 0.85, 0.6))
        return c
    return card_pixels(shade)


def fiche_atlas():
    def shade(sx, sy, u, v):
        c = mix((14, 26, 30), (8, 15, 19), v)
        grid = max(line(sx % 60, 0, 3.0), line(sy % 60, 0, 3.0))                   # méridiens, parallèles
        c = add(c, 9 * grid, (0.7, 1.0, 1.0))
        cx, cy = 690.0, 360.0                                                       # rose des vents
        dx, dy = sx - cx, sy - cy
        d, angle = math.hypot(dx, dy), math.atan2(dy, dx)
        c = add(c, 12 * line(d, 58, 3.0) + 9 * line(d, 48, 2.0), (0.8, 1.0, 1.0))
        spoke = min(abs(math.sin(angle * 2)), 1.0)
        if d < 56:
            c = add(c, 14 * max(0.0, 1 - spoke * d / 9.0), (1.0, 0.95, 0.75))
        for wx, wy in ((150, 400), (470, 300), (620, 110)):                        # sceaux de cire
            w = math.hypot(sx - wx, sy - wy)
            if w < 18:
                c = mix(c, (52, 15, 14), 0.9 * min(1.0, 18 - w))
                c = add(c, 10 * line(w, 12, 2.4), (1.0, 0.5, 0.4))
        return c
    return card_pixels(shade)


def fiche_renom():
    def shade(sx, sy, u, v):
        c = mix((36, 12, 15), (16, 7, 9), v)
        c = add(c, -6 * abs(u - 0.5), (1.0, 1.0, 1.0))                              # bords plus sombres
        bx = 700.0                                                                   # bannière à pointe
        half = 34.0
        tip = 300.0 - abs(sx - bx) * 0.7
        inside = abs(sx - bx) < half and sy < tip
        if inside:
            c = mix(c, (50, 15, 20), 0.85)
            c = add(c, 14 * max(line(abs(sx - bx), half - 4, 3.0), line(sy, tip - 4, 3.0)), (1.0, 0.78, 0.35))
            for k in range(3):                                                       # chevrons d'or
                at = 90 + k * 46
                c = add(c, 13 * line(sy - abs(sx - bx) * 0.7, at, 4.0), (1.0, 0.78, 0.35))
        c = add(c, 6 * line((sx + sy * 0.5) % 90, 0, 2.4), (1.0, 0.7, 0.4))        # trame oblique
        return c
    return card_pixels(shade)


def fiche_pantheon():
    def shade(sx, sy, u, v):
        c = mix((26, 20, 37), (11, 10, 19), v)
        dx, dy = sx - 390.0, sy + 120.0                                              # rayons depuis le haut
        angle = math.atan2(dx, dy)
        ray = 0.5 + 0.5 * math.cos(angle * 26)
        c = add(c, 12 * ray * max(0.0, 1 - math.hypot(dx, dy) / 620.0), (0.9, 0.85, 1.0))
        if sy > 300:                                                                  # colonnade
            for k in range(7):
                cx = 90 + k * 100
                w = abs(sx - cx)
                if w < 18:
                    c = add(c, 8 + 7 * line(w % 7, 0, 2.4), (0.85, 0.82, 1.0))
            c = add(c, 12 * max(line(sy, 302, 4.0), line(sy, 452, 4.0)), (0.95, 0.85, 1.0))
        return c
    return card_pixels(shade)


def card_luminance(pixels):
    """Luminance relative (WCAG) du pixel le plus clair d'un fond opaque."""
    def lin(c):
        c /= 255.0
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    return max(0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b) for r, g, b, _ in pixels)


def card_frame(band, inner, crest, crest_edge, laurel=False, size=64):
    """Cadre en 9 tranches (marge 24) : liseré noir, filet en relief, filet
    intérieur ; un écusson losange (ou deux rameaux de laurier) dans chaque
    coin. Bords uniformes le long de l'étirement."""
    pixels = []
    for y in range(size):
        for x in range(size):
            ex, ey = min(x + 0.5, size - x - 0.5), min(y + 0.5, size - y - 0.5)   # distance aux bords
            depth = min(ex, ey)
            colour, alpha = (0, 0, 0), 0.0
            if depth < 1.0:
                colour, alpha = (0, 0, 0), 0.9
            elif depth < 4.0:
                t = (depth - 1.0) / 3.0
                colour, alpha = mix(mix(band, (255, 255, 255), 0.25), mix(band, (0, 0, 0), 0.45), t), 1.0
            elif depth < 5.0:
                colour, alpha = (0, 0, 0), 0.55
            elif 6.0 <= depth < 7.2:
                colour, alpha = inner, 0.9
            cx, cy = min(x + 0.5, size - x - 0.5), min(y + 0.5, size - y - 0.5)     # repère du coin le plus proche
            if laurel:
                for k in range(5):                                                     # deux rameaux, cinq feuilles
                    for along in (False, True):
                        px, py = 7.0 + k * 3.4, 6.0 + 0.9 * k
                        if along:
                            px, py = py, px
                        lx, ly = (cx - px, cy - py) if not along else (cy - py, cx - px)
                        d = math.hypot((lx + ly * 0.6) / 2.8, ly / 1.5)
                        m = max(0.0, min(1.0, (1.0 - d) * 3.0))
                        if m > 0:
                            colour = mix(colour, crest_edge if d > 0.62 else crest, m)
                            alpha = max(alpha, m)
                d = math.hypot(cx - 4.5, cy - 4.5)                                       # nœud d'or au coin
                m = max(0.0, min(1.0, 3.2 - d))
                if m > 0:
                    colour, alpha = mix(colour, crest_edge, m), max(alpha, m)
            else:
                d = abs(cx - 11.5) + abs(cy - 11.5)
                m = max(0.0, min(1.0, 10.5 - d))
                if m > 0:
                    colour = mix(colour, (0, 0, 0) if d > 9.4 else (crest_edge if d > 7.4 else (crest if d > 3.2 else crest_edge)), m)
                    alpha = max(alpha, m)
            pixels.append((clamp(colour[0]), clamp(colour[1]), clamp(colour[2]), clamp(alpha * 255)))
    return size, size, pixels


def fiche_blason_est():
    return card_frame((176, 196, 222), (92, 124, 176), (58, 92, 160), (214, 226, 240))


def fiche_blason_kalimdor():
    return card_frame((228, 160, 86), (176, 78, 52), (164, 52, 38), (246, 206, 140))


def fiche_lauriers():
    return card_frame(GOLD, GOLD_LO, (96, 146, 70), GOLD_HI, laurel=True)


# ---------------------------------------------------------------------------
# QuestCompanion 3.7.0 : neuf habillages de fiche de plus (récompenses des
# hauts faits). Cadres : rien de peint au-delà de FRAME_DEPTH px du bord,
# sauf dans le carré de coin (FRAME_CORNER px) : le texte de la fiche ne se
# pose jamais dessus (tests/modules/trainer_37.lua). Fonds : sombres, point
# le plus clair mesuré (contraste du texte estompé ≥ 4,5).
# ---------------------------------------------------------------------------
FRAME_DEPTH, FRAME_CORNER = 12.0, 19.0


def hsv(h, s, v):
    """Teinte, saturation, valeur (0..1) -> (r, g, b) en 0..255."""
    h = (h % 1.0) * 6.0
    i, f = int(h), h - int(h)
    p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
    r, g, b = [(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)][i % 6]
    return (r * 255, g * 255, b * 255)


def frame_base(size, band, inner, depth, band_at=None):
    """Liseré noir, filet en relief de la couleur `band` (ou band_at(depth, x, y)),
    filet intérieur `inner` : (couleur, alpha) d'un pixel à `depth` du bord."""
    if depth < 1.0:
        return (0, 0, 0), 0.9
    if depth < 4.0:
        c = band_at(depth) if band_at else band
        t = (depth - 1.0) / 3.0
        return mix(mix(c, (255, 255, 255), 0.25), mix(c, (0, 0, 0), 0.45), t), 1.0
    if depth < 5.0:
        return (0, 0, 0), 0.55
    if 6.0 <= depth < 7.2:
        return inner, 0.9
    return (0, 0, 0), 0.0


def blend(colour, alpha, over, m):
    """Pose `over` (couverture m) sur (colour, alpha)."""
    return mix(colour, over, m), max(alpha, m)


def frame_pixels(size, paint):
    pixels = []
    for y in range(size):
        for x in range(size):
            ex, ey = min(x + 0.5, size - x - 0.5), min(y + 0.5, size - y - 0.5)
            colour, alpha = paint(x, y, ex, ey, min(ex, ey))
            pixels.append((clamp(colour[0]), clamp(colour[1]), clamp(colour[2]), clamp(alpha * 255)))
    return size, size, pixels


def rank_frame(metal, hi, lo, glow=None, size=64):
    """Cadre de rang : même dessin pour les quatre métaux. Filet de métal en
    relief, losange de coin à chevron gravé, clou ; `glow` : un liseré
    lumineux qui s'estompe vers l'intérieur (de 7 à 11 px du bord)."""
    def paint(x, y, ex, ey, depth):
        colour, alpha = frame_base(size, metal, lo, depth)
        if glow and 7.2 <= depth < 11.5:
            m = max(0.0, 1.0 - (depth - 7.2) / 4.3) ** 1.6
            colour, alpha = glow, max(alpha, 0.85 * m)
        d = abs(ex - 10.0) + abs(ey - 10.0)                       # losange de coin
        m = max(0.0, min(1.0, 8.6 - d))
        if m > 0:
            shade = mix(hi, lo, max(0.0, min(1.0, (ex + ey - 12.0) / 10.0)))
            colour, alpha = blend(colour, alpha, (0, 0, 0) if d > 7.4 else shade, m)
            v = abs((ex - ey)) * 0.9 - (ex + ey - 20.0) * 0.6    # chevron gravé, pointe vers le coin
            if d < 6.4 and abs(v - 1.2) < 0.9:
                colour = mix(colour, (0, 0, 0), 0.55)
        s = math.hypot(ex - 4.5, ey - 4.5)                         # clou au coin
        m = max(0.0, min(1.0, 2.6 - s))
        if m > 0:
            colour, alpha = blend(colour, alpha, hi, m)
        return colour, alpha
    return frame_pixels(size, paint)


def card_rank_bronze():
    return rank_frame((196, 124, 70), (238, 178, 122), (104, 58, 28))


def card_rank_silver():
    return rank_frame((186, 194, 204), (238, 242, 248), (96, 104, 116))


def card_rank_gold():
    return rank_frame(GOLD, GOLD_HI, GOLD_LO)


def card_rank_glow():
    return rank_frame(GOLD, GOLD_HI, GOLD_LO, glow=(255, 236, 178))


EIGHT_HUES = [(214, 128, 66), (88, 140, 222), (158, 118, 196), (206, 64, 56),
              (66, 186, 178), (98, 178, 86), (168, 160, 150), (226, 196, 84)]


def card_eight(size=64):
    """Huit spécialités : filet d'or, une pierre de couleur de chaque côté de
    chaque coin (deux par coin, huit en tout), nœud d'or au coin."""
    def paint(x, y, ex, ey, depth):
        colour, alpha = frame_base(size, GOLD, GOLD_LO, depth)
        corner = (0 if x < size / 2 else 1) + (0 if y < size / 2 else 2)
        for k, (px, py) in enumerate(((16.5, 6.0), (6.0, 16.5))):
            g = math.hypot(ex - px, ey - py)
            m = max(0.0, min(1.0, 4.2 - g))
            if m > 0:
                hue = EIGHT_HUES[corner * 2 + k]
                ink = (0, 0, 0) if g > 3.2 else (mix(hue, (255, 255, 255), 0.45) if g < 1.2 else hue)
                colour, alpha = blend(colour, alpha, ink, m)
        d = abs(ex - 6.0) + abs(ey - 6.0)
        m = max(0.0, min(1.0, 5.0 - d))
        if m > 0:
            colour, alpha = blend(colour, alpha, (0, 0, 0) if d > 4.0 else GOLD_HI, m)
        return colour, alpha
    return frame_pixels(size, paint)


def card_prism(size=64):
    """Reflets irisés : le filet change de teinte du bord vers l'intérieur et
    le long du cadre ; une étincelle à quatre branches dans chaque coin."""
    def band_hue(depth, x, y):
        return hsv(0.08 * depth + (x + y) / (2.0 * size) * 0.6, 0.45, 0.95)

    def paint(x, y, ex, ey, depth):
        colour, alpha = frame_base(size, None, (220, 230, 255), depth, band_at=lambda d: band_hue(d, x, y))
        if 7.2 <= depth < 9.0:
            colour, alpha = band_hue(depth + 4, x, y), max(alpha, 0.55 * (9.0 - depth) / 1.8)
        dx, dy = abs(ex - 10.0), abs(ey - 10.0)                     # étincelle
        star = min(dx / 1.3 + dy / 7.5, dx / 7.5 + dy / 1.3)
        m = max(0.0, min(1.0, (1.0 - star) * 3.0))
        if m > 0:
            colour, alpha = blend(colour, alpha, mix(band_hue(2, x, y), (255, 255, 255), 0.6), m)
        return colour, alpha
    return frame_pixels(size, paint)


def card_zoology():
    """Planche de naturaliste : papier brun sombre, double filet de planche,
    étiquettes de spécimen, plume et feuille gravées en filigrane."""
    def shade(sx, sy, u, v):
        c = mix((27, 24, 16), (15, 13, 9), v)
        c = add(c, 9 * max(line(sx, 26, 2.4), line(sx, 754, 2.4), line(sy, 70, 2.4), line(sy, 452, 2.4)), (1.0, 0.9, 0.65))
        c = add(c, 6 * max(line(sx, 33, 1.6), line(sx, 747, 1.6), line(sy, 77, 1.6), line(sy, 445, 1.6)), (1.0, 0.9, 0.65))
        for lx, ly in ((560, 300), (640, 400), (120, 405)):                             # étiquettes
            if abs(sx - lx) < 46 and abs(sy - ly) < 13:
                c = add(c, 5 + 7 * max(line(abs(sx - lx), 45, 2.0), line(abs(sy - ly), 12, 2.0)), (1.0, 0.92, 0.7))
        fx, fy = sx - 650.0, sy - 200.0                                                # plume : rachis et barbes
        along, across = (fx * 0.6 + fy * 0.8), (-fx * 0.8 + fy * 0.6)
        if -120 < along < 120:
            width = 34 * math.cos(along / 120.0 * math.pi / 2)
            c = add(c, 10 * line(across, 0, 4.0), (1.0, 0.9, 0.7))
            if abs(across) < width:
                c = add(c, 7 * line((along - abs(across) * 0.8) % 16, 0, 4.5), (1.0, 0.9, 0.7))
        lx, ly = sx - 220.0, sy - 250.0                                                # feuille : contour et nervures
        r = math.hypot(lx / 2.2, ly)
        c = add(c, 9 * line(r, 70, 4.5), (0.85, 1.0, 0.7))
        if r < 70:
            c = add(c, 8 * line(ly, 0, 4.0) + 6 * line((lx - abs(ly) * 1.6) % 34, 0, 4.0), (0.85, 1.0, 0.7))
        return c
    return card_pixels(shade)


def card_gold_zones():
    """Carte dorée : fond brun-or, courbes de niveau, routes pointillées d'or,
    zones cerclées."""
    def shade(sx, sy, u, v):
        c = mix((30, 23, 9), (15, 11, 5), v)
        h = math.sin(sx / 70.0) * 1.3 + math.cos(sy / 55.0 + sx / 160.0) * 1.1 + math.sin((sx + sy) / 110.0)
        c = add(c, 7 * line((h * 6.0) % 3.0, 0, 0.5), (1.0, 0.8, 0.4))                # courbes de niveau
        route = sy - (300 + 90 * math.sin(sx / 130.0))
        if abs(route) < 3 and (sx % 18) < 10:
            c = add(c, 12, (1.0, 0.78, 0.35))
        for zx, zy, zr in ((160, 380, 34), (420, 250, 28), (690, 140, 40), (600, 410, 24)):
            d = math.hypot(sx - zx, sy - zy)
            c = add(c, 10 * line(d, zr, 2.4) + 5 * line(d, zr - 7, 1.6), (1.0, 0.8, 0.4))
        return c
    return card_pixels(shade)


def card_directory():
    """Carnet d'adresses : cuir bleu nuit, lignes réglées, trous de reliure à
    gauche, onglets alphabétiques au bord droit."""
    def shade(sx, sy, u, v):
        c = mix((17, 22, 33), (9, 12, 19), v)
        if sy > 70:
            c = add(c, 8 * line((sy - 76) % 30, 0, 5.0), (0.7, 0.85, 1.0))           # lignes
        c = add(c, 7 * line(sx, 64, 2.4), (1.0, 0.55, 0.5))                           # marge
        for k in range(6):                                                              # reliure
            hy = 100 + k * 64
            d = math.hypot(sx - 30, sy - hy)
            if d < 9:
                c = mix(c, (4, 5, 8), 0.8 * min(1.0, 9 - d))
            c = add(c, 7 * line(d, 9.5, 1.8), (0.8, 0.9, 1.0))
        if sx > 738:                                                                    # onglets
            k = int((sy - 74) // 38)
            if sy > 74 and 0 <= k < 10:
                c = add(c, 5 + 3 * (k % 2) + 8 * line((sy - 74) % 38, 0, 2.0) + 8 * line(sx, 739, 2.0), (0.75, 0.88, 1.0))
        return c
    return card_pixels(shade)


# ---------------------------------------------------------------------------
# Ready2Quest 2.2.0 : la roue des totems (balayage de recharge figé)
# ---------------------------------------------------------------------------
def _smooth(u):
    u = max(0.0, min(1.0, u))
    return u * u * (3 - 2 * u)


def roue_disque(size=256):
    half = size / 2
    pixels = []
    for y in range(size):
        for x in range(size):
            d = math.hypot(x + 0.5 - half, y + 0.5 - half)
            pixels.append(grey(1.0, max(0.0, min(1.0, half - 0.5 - d))))
    return size, size, pixels


def roue_lumiere(size, rho0, floor, arc, fade):
    half = size / 2
    scale = half - 1
    pixels = []
    for y in range(size):
        for x in range(size):
            d = math.hypot(x + 0.5 - half, y + 0.5 - half)
            rho = d / scale
            edge = max(0.0, min(1.0, (1 - rho) * scale + 0.5))
            veil = 0.10 + 0.22 * max(0.0, min(1.0, (rho - rho0) / (1 - arc - rho0))) ** 1.6
            if rho >= 1 - arc:
                alpha = 0.95 * edge
            elif rho >= 1 - arc - fade:
                u = _smooth((rho - (1 - arc - fade)) / fade)
                alpha = veil + (0.95 - veil) * u
            elif rho >= floor:
                alpha = veil
            else:
                # un texel de fondu sous le plancher
                alpha = veil * max(0.0, 1 - (floor - rho) * scale)
            pixels.append(grey(1.0, alpha * edge if rho < 1 - arc else alpha))
    return size, size, pixels


def roue_part_ext():
    return roue_lumiere(256, 86 / 152, 0.45, 4 / 152, 2 / 152)


def roue_part_int():
    return roue_lumiere(128, 30 / 86, 30 / 86, 3 / 86, 2 / 86)


ASSETS = [("cadre", cadre), ("ombre", ombre), ("coin", coin), ("plaque", plaque), ("creux", creux),
          ("lueur_ligne", lueur_ligne), ("lueur_point", lueur_point), ("vignette", vignette), ("anneau", anneau),
          ("fiche_registre", fiche_registre), ("fiche_atlas", fiche_atlas), ("fiche_renom", fiche_renom),
          ("fiche_pantheon", fiche_pantheon), ("fiche_blason_est", fiche_blason_est),
          ("fiche_blason_kalimdor", fiche_blason_kalimdor), ("fiche_lauriers", fiche_lauriers),
          # 3.7.0
          ("fiche_rang_bronze", card_rank_bronze), ("fiche_rang_argent", card_rank_silver),
          ("fiche_rang_or", card_rank_gold), ("fiche_rang_lueur", card_rank_glow),
          ("fiche_huit", card_eight), ("fiche_prisme", card_prism),
          ("fiche_zoologie", card_zoology), ("fiche_zones_or", card_gold_zones), ("fiche_repertoire", card_directory)]

# propres à Ready2Quest (Ready2Quest/Textures/)
R2Q_OUT = os.path.join(ROOT, "Ready2Quest", "Textures")
R2Q_ASSETS = [("roue_disque", roue_disque), ("roue_part_ext", roue_part_ext), ("roue_part_int", roue_part_int)]


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    preview = argv[1] if len(argv) > 1 and argv[0] == "--png" else None
    os.makedirs(OUT, exist_ok=True)
    total = 0
    for out, name, draw in [(OUT, n, d) for n, d in ASSETS] + [(R2Q_OUT, n, d) for n, d in R2Q_ASSETS]:
        width, height, pixels = draw()
        data = tga(width, height, pixels)
        with open(os.path.join(out, name + ".tga"), "wb") as handle:
            handle.write(data)
        total += len(data)
        if preview:
            os.makedirs(preview, exist_ok=True)
            with open(os.path.join(preview, name + ".png"), "wb") as handle:
                handle.write(png(width, height, pixels))
        note = ""
        if name.startswith("fiche_") and width == CARD_W:
            note = "  luminance max %.4f" % card_luminance(pixels)
        print("%-18s %3d x %-3d  %6d octets%s" % (name + ".tga", width, height, len(data), note))
    print("total : %d octets dans %s" % (total, os.path.relpath(OUT, ROOT)))


if __name__ == "__main__":
    main()
