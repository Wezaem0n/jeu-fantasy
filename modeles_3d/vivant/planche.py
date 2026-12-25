"""Photographie un heros dans toutes ses poses, sous 8 directions, puis range tout dans une planche.

    python3 planche.py            tout refaire (environ 20 minutes sur 4 coeurs)
    python3 planche.py ranger     seulement ranger les photos deja prises
    python3 planche.py tir ...    reprendre seulement ces gestes
"""
import json, os, pickle, subprocess, sys
import numpy as np
from PIL import Image
from corps import ICI, TEMP
from gestes import *
from peindre import dessine

NOM = "guerrier"
SORTIE = ICI.parents[1] / "jeu/images/personnages"
PHOTOS = TEMP / NOM
CADRE, COTE, FINESSE = 480, 384, 2      # image rendue ; 384 pixels pour 3,6 m ; surechantillonnage
PXM = COTE / 3.6
CENTRE = SOL + .70                      # hauteur visee par la camera, inclinee de 30 degres
LARGEUR, MARGE = 4096, 8
CLARTE = .85                            # en dessous de 1, les ombres s'eclaircissent : lisible en petit sur la carte


def studio(echantillons=16):
    S = Scene(CADRE * FINESSE, CADRE / PXM, echantillons)
    monte(S, P)
    j, fente, cj, cc = pieces_tissu()
    S.objet("jupe", jupe, FJ, cj, S.O["mailles"].data.materials[0], uvj)
    S.objet("cape", cape0, FC, cc, S.O["pantalon"].data.materials[0])
    return S


def photo(S, geste, pose, lignes):
    t, M, a, b = pose
    tenus = accessoires(geste, t, M)
    for p in P:
        ou = tenus.get(p.nom, True)
        S.O[p.nom].hide_render = ou is None
        if ou:
            S.bouge(p.nom, peau(p.v, p.W, NOMS, OS, M) if ou is True else (p.v - ou[2]) @ ou[0].T + ou[1])
    S.bouge("jupe", a)
    S.bouge("cape", b)
    for l in lignes:                    # 0 = vers la droite de l'ecran, puis sens horaire
        S.vue((270 + 45 * l) % 360, 30, (0, 0, CENTRE))
        x = dessine(*S.passes(str(TEMP / f"_{os.getpid()}.exr")), f=FINESSE, trait=1.25)
        yield l, Image.fromarray((x * 255).round().astype("uint8"), "RGBA")


def photographie(part, parts, gestes):
    poses = pickle.load(open(TEMP / f"{NOM}.pkl", "rb"))
    S = studio()
    S.sc.render.threads_mode, S.sc.render.threads = "FIXED", 1
    tout = [(g, i) for g in gestes for i in range(GESTES[g][0])]
    for g, i in tout[part::parts]:
        for l, im in photo(S, g, poses[g][i], range(8)):
            im.save(PHOTOS / f"{g}_{i:02d}_{l}.png")


def eclaircit(im):
    x = np.asarray(im).astype(np.float32) / 255
    x[..., :3] *= np.maximum(x[..., :3].max(-1, keepdims=True), 1e-3) ** (CLARTE - 1)
    return Image.fromarray((x.clip(0, 1) * 255).round().astype("uint8"), "RGBA")


def range_():
    """Chaque image est rognee ; le .json dit ou elle est et ou elle se pose par rapport aux pieds."""
    pieds = CADRE / 2, CADRE / 2 + .70 * np.cos(np.radians(30)) * PXM
    vues = [(g, i) for g in GESTES for i in range(GESTES[g][0])]
    images = []
    for l in range(8):
        for g, i in vues:
            im = Image.open(PHOTOS / f"{g}_{i:02d}_{l}.png")
            plein = np.asarray(im)[..., 3] > 6
            ys, xs = np.where(plein.any(1))[0], np.where(plein.any(0))[0]
            images.append((eclaircit(im.crop((xs[0], ys[0], xs[-1] + 1, ys[-1] + 1))), int(xs[0]), int(ys[0])))
    x = y = MARGE // 2
    haut, place = 0, {}
    for n in sorted(range(len(images)), key=lambda n: -images[n][0].height):
        im = images[n][0]
        if x + im.width + MARGE // 2 > LARGEUR:
            x, y, haut = MARGE // 2, y + haut + MARGE, 0
        place[n] = x, y
        x, haut = x + im.width + MARGE, max(haut, im.height)
    planche = Image.new("RGBA", (LARGEUR, (y + haut + MARGE // 2 + 3) // 4 * 4))
    decoupe = []
    for n, (im, gx, gy) in enumerate(images):
        planche.paste(im, place[n])
        decoupe.append([*place[n], im.width, im.height, round(gx - pieds[0], 1), round(gy - pieds[1], 1)])
    planche.save(SORTIE / f"{NOM}.webp", quality=94, method=4)
    json.dump({"cote": COTE, "images": decoupe}, open(SORTIE / f"{NOM}.json", "w"), separators=(",", ":"))
    print(planche.size, len(images))


if __name__ == "__main__":
    if "--part" in sys.argv:
        photographie(int(sys.argv[2]), int(sys.argv[3]), sys.argv[4:])
    else:
        if sys.argv[1:] != ["ranger"]:
            choix = sys.argv[1:] or list(GESTES)
            PHOTOS.mkdir(exist_ok=True)
            subprocess.run([sys.executable, "gestes.py"], cwd=ICI, check=True)
            taches = [subprocess.Popen([sys.executable, "planche.py", "--part", str(k), "4", *choix], cwd=ICI) for k in range(4)]
            if any(t.wait() for t in taches):
                sys.exit("une photo a rate")
        range_()
