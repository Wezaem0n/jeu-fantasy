"""Prépare les images de la carte du monde (jeu/images/carte/) : atlas des dessins et sols.

L'atlas est une grille de 4 x 4 dessins de 256 pixels, posés sur leur base (le bas du
dessin touche le bas de sa case) ; l'ordre des dessins est celui de CartePeinte.DESSINS.
Arbres, rochers et colonne viennent des planches d'Alexandre. Les bâtiments sont
provisoires : dessinés ici avec les matières des planches, en attendant leur planche.
Les sols sont ceux du combat (preparer_images_combat.py, à lancer avant), réduits et
empilés dans l'ordre de CartePeinte.SOLS ; Godot les importe en « Texture2DArray ».
Demande Python 3 et Pillow. Depuis la racine du dépôt :
    python3 jeu/outils/preparer_images_carte.py /mnt/project-files/art jeu/images
"""
import math
import sys
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

ART, IMAGES = sys.argv[1], sys.argv[2]
DECORS = Image.open(f"{ART}/planches/j1-decors-2.png").convert("RGB")
TERRAINS = Image.open(f"{ART}/planches/j1-terrains.png").convert("RGB")
N = 256


def detourer(im, trous=False, seuil=13, sombre=52):
    """Rend transparent le gris uni du fond et son ombre, en partant des bords."""
    r, v, b = im.split()
    ecart = ImageChops.subtract(ImageChops.lighter(ImageChops.lighter(r, v), b), ImageChops.darker(ImageChops.darker(r, v), b))
    lum = im.convert("L")
    fond = lum.getpixel((2, 2))
    gris = ImageChops.multiply(ecart.point(lambda x: 255 * (x < seuil)), lum.point(lambda x: 255 * (sombre < x < fond + 18)))
    cadre = Image.new("L", (im.width + 2, im.height + 2), 255)
    cadre.paste(gris, (1, 1))
    ImageDraw.floodfill(cadre, (0, 0), 128)
    dehors = cadre.crop((1, 1, im.width + 1, im.height + 1)).point(lambda x: 255 * (x == 128))
    if trous:
        dehors = ImageChops.lighter(dehors, gris)
    alpha = ImageChops.invert(dehors).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.7))
    im = im.convert("RGBA")
    im.putalpha(alpha)
    return im


def poser(im, hauteur=236):
    """Met le dessin à l'échelle, centré, la base en bas de sa case, avec une marge."""
    im = im.crop(im.getchannel("A").point(lambda x: 255 * (x > 60)).getbbox())
    k = min(hauteur / im.height, 236 / im.width)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    case = Image.new("RGBA", (N, N))
    case.paste(im, ((N - im.width) // 2, N - 10 - im.height))
    return case


def matiere(im, teinte, taille):
    return ImageChops.multiply(im.resize((taille, taille), Image.LANCZOS), Image.new("RGB", (taille, taille), teinte))


E = 4  # les bâtiments sont dessinés 4 fois plus grands, puis réduits
PIERRE = ImageEnhance.Brightness(TERRAINS.crop((330, 826, 446, 940))).enhance(1.5)
BOIS = DECORS.crop((470, 770, 556, 830))
TOIT = Image.new("RGB", (64, 64), (225, 225, 225))
_d = ImageDraw.Draw(TOIT)
for _y in range(0, 64, 11):
    _d.line((0, _y, 64, _y), fill=(120, 110, 110), width=2)
    for _x in range((_y // 11 % 2) * 6, 64, 12):
        _d.line((_x, _y, _x, _y + 11), fill=(160, 150, 150), width=1)
TRAIT = (34, 26, 24)


def pan(toile, points, texture, teinte):
    """Un pan de mur ou de toit : une matière répétée, coupée au polygone, au contour sombre."""
    points = [(x * E, y * E) for x, y in points]
    masque = Image.new("L", toile.size)
    ImageDraw.Draw(masque).polygon(points, fill=255)
    t = matiere(texture, teinte, 40 * E)
    fond = Image.new("RGB", toile.size)
    x0, y0 = int(min(p[0] for p in points)), int(min(p[1] for p in points))
    for x in range(x0, toile.width, t.width):
        for y in range(y0, toile.height, t.height):
            fond.paste(t, (x, y))
    toile.paste(fond, (0, 0), masque)
    ImageDraw.Draw(toile).line(points + [points[0], points[1]], fill=TRAIT, width=2 * E, joint="curve")


def maison(toile, x, y, l=46, h=26, toit=(176, 74, 52), mur=None, porte=True):
    """Une maison vue de trois quarts, sa base en (x, y)."""
    p = l * 0.42
    mur = mur or (BOIS, (235, 215, 185))
    pan(toile, [(x, y), (x, y - h), (x + p, y - h - p * 0.9), (x + 2 * p, y - h), (x + 2 * p, y)], *mur)
    pan(toile, [(x + 2 * p, y), (x + 2 * p, y - h), (x + 2 * p + l, y - h - 8), (x + 2 * p + l, y - 8)], mur[0], tuple(int(c * 0.72) for c in mur[1]))
    pan(toile, [(x + p, y - h - p * 0.9 - 4), (x + 2 * p + 4, y - h + 3), (x + 2 * p + l + 4, y - h - 6), (x + p + l, y - h - p * 0.9 - 12)], TOIT, toit)
    d = ImageDraw.Draw(toile)
    d.line([((x - 3) * E, (y - h + 3) * E), ((x + p) * E, (y - h - p * 0.9 - 4) * E)], fill=TRAIT, width=4 * E)
    if porte:
        d.rectangle(((x + p - 5) * E, (y - 15) * E, (x + p + 5) * E, y * E), fill=(74, 48, 32), outline=TRAIT, width=E)
    for k in (0.3, 0.65):
        a, b = x + 2 * p + l * k, y - h * 0.5 - 8 * k
        d.rectangle(((a - 3) * E, (b - 5) * E, (a + 4) * E, (b + 3) * E), fill=(250, 206, 110), outline=TRAIT, width=E)


def tour(toile, x, y, l=26, h=80, toit=(72, 92, 140)):
    pan(toile, [(x, y), (x, y - h), (x + l * 0.6, y - h), (x + l * 0.6, y)], PIERRE, (235, 228, 214))
    pan(toile, [(x + l * 0.6, y), (x + l * 0.6, y - h), (x + l, y - h), (x + l, y)], PIERRE, (165, 158, 152))
    pan(toile, [(x - 4, y - h), (x + l * 0.55, y - h - l * 1.2), (x + l + 4, y - h)], TOIT, toit)
    ImageDraw.Draw(toile).rectangle(((x + l * 0.2) * E, (y - h * 0.7) * E, (x + l * 0.42) * E, (y - h * 0.5) * E), fill=(250, 206, 110), outline=TRAIT, width=E)


def rempart(toile, x0, x1, y, h=22, porte=True):
    pan(toile, [(x0, y), (x0, y - h), (x1, y - h), (x1, y)], PIERRE, (222, 214, 200))
    for x in range(int(x0), int(x1) - 6, 14):
        pan(toile, [(x, y - h), (x, y - h - 7), (x + 8, y - h - 7), (x + 8, y - h)], PIERRE, (222, 214, 200))
    if porte:
        m = (x0 + x1) / 2
        d = ImageDraw.Draw(toile)
        d.rounded_rectangle(((m - 11) * E, (y - 20) * E, (m + 11) * E, (y + 6) * E), 10 * E, fill=(66, 42, 28), outline=TRAIT, width=2 * E)
        d.rectangle(((m - 13) * E, y * E + E, (m + 13) * E, (y + 8) * E), fill=(0, 0, 0, 0))


def batir(dessin):
    toile = Image.new("RGBA", (N * E, N * E))
    dessin(toile)
    return poser(toile.resize((N, N), Image.LANCZOS), 220)


def village(t):
    maison(t, 92, 120, 40, 22, (150, 96, 52)); maison(t, 24, 168, 44, 26); maison(t, 128, 182, 46, 26, (166, 110, 58))


def ville(t):
    tour(t, 118, 130, 28, 74); maison(t, 34, 146, 42, 26); maison(t, 146, 148, 38, 26, (150, 60, 56))
    maison(t, 84, 170, 46, 26, (180, 96, 54)); rempart(t, 16, 240, 200); tour(t, 4, 206, 26, 48); tour(t, 226, 206, 26, 48)


def capitale(t):
    tour(t, 104, 136, 44, 98, (150, 52, 56)); tour(t, 70, 142, 28, 70); tour(t, 156, 142, 28, 70)
    maison(t, 26, 160, 36, 24); maison(t, 170, 160, 34, 24, (160, 70, 56)); maison(t, 88, 176, 44, 24)
    rempart(t, 14, 242, 204, 26); tour(t, 0, 210, 30, 58); tour(t, 226, 210, 30, 58)


def grotte(im):
    """Un repaire : l'entrée sombre d'une grotte dans le gros rocher."""
    d = ImageDraw.Draw(im)
    d.ellipse((76, 150, 170, 262), fill=(26, 20, 20, 255))
    d.ellipse((86, 164, 162, 262), fill=(8, 6, 8, 255))
    d.rectangle((60, 247, 190, 256), fill=(0, 0, 0, 0))
    return im


def montagne(neige):
    """Une montagne provisoire : le grand rocher étiré en pic, la cime éventuellement enneigée."""
    im = detourer(TERRAINS.crop((780, 540, 1000, 745)))
    im = im.crop(im.getchannel("A").point(lambda x: 255 * (x > 60)).getbbox()).resize((236, 236), Image.LANCZOS)
    l, h = im.size
    pic = Image.new("RGBA", (l, h))
    for y in range(h):
        k = 0.10 + 0.90 * (y / h) ** 0.85
        ligne = im.crop((0, y, l, y + 1)).resize((max(2, int(l * k)), 1), Image.BILINEAR)
        pic.paste(ligne, ((l - ligne.width) // 2 + round(9 * math.sin(y / 23) * (1 - y / h)), y))
    if neige:
        blanc = ImageEnhance.Brightness(ImageEnhance.Color(pic.convert("RGB")).enhance(0.2)).enhance(1.9)
        m = Image.new("L", pic.size)
        d = ImageDraw.Draw(m)
        d.polygon([(0, 0), (l, 0), (l, 84), (150, 100), (134, 78), (118, 112), (100, 82), (84, 98), (0, 80)], fill=235)
        pic.paste(blanc, (0, 0), ImageChops.multiply(m.filter(ImageFilter.GaussianBlur(2)), pic.getchannel("A")))
    return pic


arbre = lambda boite: poser(detourer(DECORS.crop(boite), trous=True))
rocher = detourer(TERRAINS.crop((780, 540, 1000, 745)))
DESSINS = [
    arbre((695, 30, 996, 318)), arbre((30, 365, 328, 650)), arbre((362, 365, 662, 650)),
    poser(detourer(DECORS.crop((695, 362, 997, 662)))), poser(rocher), poser(detourer(DECORS.crop((30, 695, 246, 990)), seuil=8, sombre=112)),
    poser(detourer(TERRAINS.crop((530, 535, 745, 735)), trous=True)), poser(montagne(False)), poser(montagne(True)),
    batir(village), batir(ville), batir(capitale), grotte(poser(rocher.copy())),
]
atlas = Image.new("RGBA", (4 * N, 4 * N))
for i, dessin in enumerate(DESSINS):
    atlas.paste(dessin, (i % 4 * N, i // 4 * N))
atlas.save(f"{IMAGES}/carte/atlas.png")

SOLS = ["prairie", "foret", "colline", "roche", "terre", "hautes_herbes"]
pile = Image.new("RGB", (512, 512 * len(SOLS)))
for i, nom in enumerate(SOLS):
    pile.paste(Image.open(f"{IMAGES}/combat/sols/{nom}.webp").convert("RGB").resize((512, 512), Image.LANCZOS), (0, 512 * i))
pile.save(f"{IMAGES}/carte/sols.webp", quality=90)
