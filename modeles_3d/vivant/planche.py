"""Photographie un heros dans toutes ses poses, sous 8 directions, puis range tout dans une planche.

    python3 planche.py magicien               tout faire (environ 8 minutes sur 4 coeurs)
    python3 planche.py magicien tir chute     reprendre seulement ces gestes
    python3 planche.py magicien ranger        ranger les photos deja prises
    python3 planche.py magicien apercu        une image de ses positions, pour juger
"""
import importlib, json, os, pickle, subprocess, sys
from multiprocessing import Pool
from gestes import *
from matieres import monte
from peindre import dessine
from scene import Scene

SORTIE = ICI.parents[1] / "jeu/images/personnages"
CADRE, COTE, FINESSE = 560, 448, 2      # image rendue ; 448 pixels pour 3,6 m ; surechantillonnage
PXM = COTE / 3.6
HAUT = .70                              # hauteur visee par la camera, inclinee de 30 degres
LARGEUR, MARGE = 4096, 8
CLARTE = .85                            # en dessous de 1, les ombres s'eclaircissent : lisible en petit sur la carte
VUES = [(g, i) for g in TEMPS for i in range(TEMPS[g][0])]


def heros(nom):
    m = importlib.import_module(nom)
    a = m.habille()
    return a, getattr(m, "SesGestes", Gestes)(a)


class Studio:
    def __init__(s, a, g, taille=CADRE, pxm=PXM, echantillons=16):
        s.a, s.g, s.taille = a, g, taille
        s.S = Scene(taille * FINESSE, taille / pxm, echantillons)
        s.S.sc.render.threads_mode, s.S.sc.render.threads = "FIXED", 1
        monte(s.S, a.P, a.tissus)

    def pose(s, geste, vue):
        t, M, nappes = vue
        a, tenus = s.a, s.g.tenus(geste, t, vue[1])
        for p in a.P:
            ou = tenus.get(p.nom, True)
            s.S.O[p.nom].hide_render = ou is None
            if ou is None:
                continue
            s.S.bouge(p.nom, peau(p.v, p.W, a.NOMS, a.OS, M) if ou is True else ou if isinstance(ou, np.ndarray) else (p.v - ou[2]) @ ou[0].T + ou[1])
        for n, v in nappes.items():
            s.S.bouge(n, v)

    def photo(s, ligne, haut=HAUT, el=30, trait=1.4):
        """ligne : 0 = vers la droite de l'ecran, puis sens horaire."""
        s.S.vue((270 + 45 * ligne) % 360, el, (0, 0, s.g.SOL + haut))
        x0, y0, _, _ = s.S.cadre()
        x = dessine(*s.S.passes(str(TEMP / f"_{os.getpid()}.exr")), s.S.matieres, f=FINESSE, trait=trait)
        x[..., :3] *= np.maximum(x[..., :3].max(-1, keepdims=True), 1e-3) ** (CLARTE - 1)
        im = Image.new("RGBA", (s.taille, s.taille))
        im.paste(Image.fromarray((x.clip(0, 1) * 255).round().astype("uint8"), "RGBA"), (x0 // FINESSE, y0 // FINESSE))
        return im


def photographie(nom, part, parts, gestes):
    a, g = heros(nom)
    poses = pickle.load(open(TEMP / f"{nom}.pkl", "rb"))
    st = Studio(a, g)
    for q, i in [v for v in VUES if v[0] in gestes][part::parts]:
        st.pose(q, poses[q][i])
        for l in range(8):
            st.photo(l).save(TEMP / nom / f"{q}_{i:02d}_{l}.png", compress_level=1)


def _filme(x):
    return heros(x[0])[1].filme(x[1])


def prepare(nom, gestes):
    """Joue les gestes et le tissu, et garde le resultat."""
    f = TEMP / f"{nom}.pkl"
    r = pickle.load(open(f, "rb")) if f.exists() and len(gestes) < len(TEMPS) else {}
    with Pool(4) as p:
        r.update(zip(gestes, p.map(_filme, [(nom, g) for g in gestes], 1)))
    pickle.dump(r, open(f, "wb"))
    return r


def apercu(nom, choix=(("repos", 0, 2), ("repos", 0, 1), ("repos", 0, 6), ("marche", 4, 0), ("marche", 12, 3), ("attaque", 2, 1), ("attaque", 4, 0),
        ("attaque", 5, 2), ("tir", 2, 0), ("tir", 3, 1), ("touche", 2, 1), ("chute", 11, 1)), taille=330, colonnes=6, sortie=None):
    """Quelques positions en grand, pour juger."""
    poses = pickle.load(open(TEMP / f"{nom}.pkl", "rb"))
    st = Studio(*heros(nom), 2 * taille, taille / 1.45, 10)
    n = -(-len(choix) // colonnes)
    O = Image.new("RGB", (colonnes * taille, n * taille * 5 // 4), (118, 124, 92))
    for k, (g, i, l) in enumerate(choix):
        st.pose(g, poses[g][i])
        im = st.photo(l, trait=2.2).crop((taille // 2, taille // 4, taille // 2 + taille, taille // 4 + taille * 5 // 4))
        O.paste(im, (k % colonnes * taille, k // colonnes * taille * 5 // 4), im)
    O.save(sortie or TEMP / f"apercu_{nom}.png")


def range_(nom):
    """Chaque image est rognee ; le .json dit ou elle est et ou elle se pose par rapport aux pieds."""
    pieds = CADRE / 2, CADRE / 2 + HAUT * np.cos(np.radians(30)) * PXM
    images = []
    for l in range(8):
        for g, i in VUES:
            im = Image.open(TEMP / nom / f"{g}_{i:02d}_{l}.png")
            plein = np.asarray(im)[..., 3] > 6
            ys, xs = np.where(plein.any(1))[0], np.where(plein.any(0))[0]
            images.append((im.crop((xs[0], ys[0], xs[-1] + 1, ys[-1] + 1)), int(xs[0]), int(ys[0])))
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
    planche.save(SORTIE / f"{nom}.webp", quality=94, method=4)
    json.dump({"cote": COTE, "images": decoupe}, open(SORTIE / f"{nom}.json", "w"), separators=(",", ":"))
    print(nom, planche.size, len(images))


if __name__ == "__main__":
    nom, *suite = sys.argv[1:]
    if suite[:1] == ["--part"]:
        photographie(nom, int(suite[1]), int(suite[2]), suite[3:])
    elif suite == ["apercu"]:
        prepare(nom, list(TEMPS))
        apercu(nom)
    else:
        if suite != ["ranger"]:
            choix = suite or list(TEMPS)
            (TEMP / nom).mkdir(exist_ok=True)
            prepare(nom, choix)
            taches = [subprocess.Popen([sys.executable, "planche.py", nom, "--part", str(k), "4", *choix], cwd=ICI, stdout=subprocess.DEVNULL) for k in range(4)]
            if any(t.wait() for t in taches):
                sys.exit("une photo a rate")
        range_(nom)
