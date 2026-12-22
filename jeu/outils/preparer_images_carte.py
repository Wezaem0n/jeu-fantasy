"""Prépare les images de la carte du monde (jeu/images/carte/) : atlas des dessins et sols.

L'atlas est une grille de 4 x 4 dessins de 256 pixels, posés sur leur base (le bas du
dessin touche le bas de sa case) ; l'ordre des dessins est celui de CartePeinte.DESSINS.
Arbres, rochers, colonne et maisons viennent des planches d'Alexandre. Remparts, château,
montagnes et repaires sont modélisés avec les matières de ces planches par modeles_carte.py
(à lancer avant ; ses rendus sont dans <art>/carte/).
Les sols sont ceux du combat (preparer_images_combat.py, à lancer avant), réduits et
empilés dans l'ordre de CartePeinte.SOLS ; Godot les importe en « Texture2DArray ».
Demande Python 3 et Pillow. Depuis la racine du dépôt :
    python3 jeu/outils/preparer_images_carte.py /mnt/project-files/art jeu/images
"""
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ART, IMAGES = sys.argv[1], sys.argv[2]
DECORS = Image.open(f"{ART}/planches/j1-decors-2.png").convert("RGB")
TERRAINS = Image.open(f"{ART}/planches/j1-terrains.png").convert("RGB")
VILLAGE = Image.open(f"{ART}/planches/village.png").convert("RGB")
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


# Les bâtiments du village d'Alexandre : coin de la zone, puis contour (en tiers de pixel).
CONTOURS = {
    "auberge": ((120, 20), [(433, 180), (437, 162), (495, 148), (527, 154), (538, 118), (527, 92), (700, 145),
        (850, 185), (1075, 232), (1080, 275), (1160, 345), (1200, 370), (1318, 490), (1300, 515), (1258, 500),
        (1262, 690), (1222, 715), (1222, 865), (1220, 900), (1090, 960), (1092, 1000), (990, 1048), (960,
        1060), (840, 1132), (800, 1090), (760, 1105), (740, 1120), (685, 1158), (622, 1130), (540, 1138),
        (495, 1120), (480, 1090), (440, 1110), (400, 1080), (318, 1150), (300, 1140), (225, 1090), (225,
        1035), (130, 1040), (118, 1000), (115, 1040), (90, 1045), (82, 865), (62, 835), (185, 735), (175,
        740), (168, 550), (112, 548), (258, 395), (262, 365), (345, 355), (440, 232), (440, 200)]),
    "chapelle": ((800, 80), [(525, 90), (550, 90), (550, 110), (565, 115), (563, 130), (550, 130), (553, 160),
        (700, 115), (822, 73), (830, 90), (975, 290), (940, 310), (935, 505), (968, 550), (965, 580), (660,
        738), (560, 705), (540, 715), (395, 655), (330, 625), (332, 600), (385, 565), (398, 365), (385, 350),
        (384, 315), (360, 322), (355, 308), (515, 180), (515, 160), (527, 158), (527, 130), (513, 128), (515,
        110)]),
    "etal": ((160, 410), [(92, 285), (280, 215), (540, 102), (610, 102), (715, 62), (720, 45), (738, 45),
        (740, 65), (830, 180), (943, 255), (940, 310), (925, 320), (922, 430), (965, 430), (1033, 460), (1033,
        550), (1000, 575), (1005, 665), (940, 675), (900, 660), (890, 640), (840, 625), (740, 672), (690,
        740), (650, 770), (600, 780), (590, 805), (510, 805), (480, 780), (390, 808), (315, 770), (310, 695),
        (230, 660), (160, 630), (155, 580), (130, 580), (120, 325), (95, 320)]),
    "chaumiere": ((800, 390), [(75, 505), (290, 290), (390, 250), (390, 205), (440, 210), (440, 225), (495,
        205), (495, 170), (545, 175), (548, 190), (598, 165), (595, 135), (640, 135), (650, 148), (700, 130),
        (690, 100), (745, 100), (765, 110), (762, 45), (820, 20), (885, 45), (885, 75), (950, 130), (1015,
        245), (1120, 400), (1115, 440), (1090, 450), (1160, 550), (1140, 580), (1138, 740), (1100, 760), (940,
        850), (905, 855), (890, 835), (860, 850), (700, 930), (650, 950), (590, 915), (545, 945), (515, 925),
        (335, 850), (300, 865), (205, 820), (220, 790), (215, 770), (133, 700), (135, 510), (80, 525)])
}


def batiment(nom, k):
    """Un bâtiment découpé dans la planche du village, à l'échelle k."""
    (x0, y0), contour = CONTOURS[nom]
    masque = Image.new("L", (VILLAGE.width * 4, VILLAGE.height * 4))
    ImageDraw.Draw(masque).polygon([((x0 + x / 3) * 4, (y0 + y / 3) * 4) for x, y in contour], fill=255)
    masque = masque.resize(VILLAGE.size, Image.BOX).filter(ImageFilter.GaussianBlur(0.5))
    im = VILLAGE.convert("RGBA")
    im.putalpha(masque)
    im = im.crop(masque.getbbox())
    return im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)


def modele(nom):
    """Un rendu de modeles_carte.py (remparts, château, montagnes, repaires)."""
    return Image.open(f"{ART}/carte/{nom}.png").convert("RGBA")


def composer(fond, elements, devant=None, cour=None):
    """Empile les bâtiments (nom, échelle, milieu, pied) du fond vers l'avant, entre deux rendus."""
    toile = Image.new("RGBA", (900, 900))
    if cour:
        masque = Image.new("L", toile.size)
        ImageDraw.Draw(masque).polygon(cour, fill=255)
        terre = Image.open(f"{IMAGES}/combat/sols/terre.webp").convert("RGB").resize((900, 900))
        toile.paste(terre, (0, 0), masque)
    if fond:
        toile.alpha_composite(modele(fond))
    for nom, k, x, pied in sorted(elements, key=lambda e: e[3]):
        im = batiment(nom, k) if nom in CONTOURS else modele(nom)
        if nom not in CONTOURS:
            im = im.crop(im.getbbox())
            im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
        toile.alpha_composite(im, (round(x - im.width / 2), round(pied - im.height)))
    if devant:
        toile.alpha_composite(modele(devant))
    return poser(toile, 236)


def village():
    return composer(None, [("chaumiere", 0.8, 290, 400), ("auberge", 0.9, 590, 440), ("chaumiere", 0.86, 390, 610)])


def bourg():
    return composer(None, [("chaumiere", 0.76, 250, 390), ("auberge", 0.92, 480, 420), ("chapelle", 1.05, 720, 440),
        ("chaumiere", 0.8, 270, 580), ("etal", 0.78, 490, 560), ("auberge", 0.76, 700, 640)])


def ville():
    return composer("ville_ar", [("tour", 0.6, 450, 430), ("chaumiere", 0.56, 285, 520), ("auberge", 0.6, 610, 530),
        ("auberge", 0.62, 400, 620), ("chapelle", 0.7, 560, 640)],
        "ville_av", [(450, 330), (790, 510), (450, 700), (110, 510)])


def capitale():
    return composer("cap_ar", [("chateau", 0.78, 450, 580), ("chaumiere", 0.48, 230, 560), ("auberge", 0.5, 680, 570),
        ("auberge", 0.5, 330, 650), ("chapelle", 0.62, 560, 670)],
        "cap_av", [(450, 380), (770, 550), (450, 730), (130, 550)])


arbre = lambda boite: poser(detourer(DECORS.crop(boite), trous=True))
rocher = detourer(TERRAINS.crop((780, 540, 1000, 745)))
DESSINS = [
    arbre((695, 30, 996, 318)), arbre((30, 365, 328, 650)), arbre((362, 365, 662, 650)),
    poser(detourer(DECORS.crop((695, 362, 997, 662)))), poser(rocher), poser(detourer(DECORS.crop((30, 695, 246, 990)), seuil=8, sombre=112)),
    poser(modele("tertre")), poser(modele("mont1")), poser(modele("mont2")), poser(modele("pic")),
    village(), bourg(), ville(), capitale(), poser(modele("grotte")), poser(modele("mine")),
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
