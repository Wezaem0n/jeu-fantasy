"""Photographie un heros dans toutes ses poses, sous 8 directions, puis range tout dans une planche.

    python3 planche.py magicien               tout faire (environ 8 minutes sur 4 coeurs)
    python3 planche.py magicien tir chute     reprendre seulement ces gestes
    python3 planche.py magicien ranger        ranger les photos deja prises
    python3 planche.py magicien panneau "Le Magicien"   une image de ses positions, pour juger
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
VUES = [(g, i) for g in SIX for i in range(TEMPS[g][0])]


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
        a, tenus, cri = s.a, s.g.tenus(geste, t, vue[1]), s.g.cri(geste, t)
        for p in a.P:
            ou = tenus.get(p.nom, True)
            s.S.O[p.nom].hide_render = ou is None
            if ou is None:
                continue
            forme = p.v + cri * p.cri if cri and hasattr(p, "cri") else p.v
            s.S.bouge(p.nom, peau(forme, p.W, a.NOMS, a.OS, M) if ou is True else ou if isinstance(ou, np.ndarray) else (p.v - ou[2]) @ ou[0].T + ou[1])
        for n, v in nappes.items():
            s.S.bouge(n, v)
        s.flamme = s.g.volutes(geste, t, M) if hasattr(s.g, "volutes") else None

    def volutes(s, x, prof, x0, y0):
        """Peint par-dessus des rubans de flamme : des touches douces qui s'additionnent, cachees par ce qui passe devant."""
        axes, H, W = s.S._axes, *x.shape[:2]
        p = (s.flamme[:, :3] - s.S._centre)
        q = p @ axes[:, :2] / s.S.metres * s.taille + [s.taille / 2, s.taille / 2]
        u, v = q[:, 0] - x0 / FINESSE, s.taille - q[:, 1] - y0 / FINESSE
        loin, r = 8 - p @ axes[:, 2], s.flamme[:, 3] / s.S.metres * s.taille
        Y, X = np.mgrid[0:H, 0:W]
        prof = prof[:H * FINESSE:FINESSE, :W * FINESSE:FINESSE]
        d = np.zeros((H, W))
        for a, b, l, e, f in zip(u, v, loin, r, s.flamme[:, 4]):
            m = int(e * 2.6 + 2)
            z = np.s_[max(0, int(b) - m):max(0, int(b) + m + 1), max(0, int(a) - m):max(0, int(a) + m + 1)]
            d[z] = np.maximum(d[z], f * np.exp(-((X[z] - a) ** 2 + (Y[z] - b) ** 2) / (e * e)) * (prof[z] > l - .02))
        al = (.62 * doux(.12, .55, d) + .30 * doux(.6, .95, d))[..., None]
        c = np.array([.42, .20, .66]) * (1 - doux(.35, .9, d))[..., None] + np.array([.84, .62, 1.]) * doux(.35, .9, d)[..., None]
        A = al + x[..., 3:] * (1 - al)
        return np.dstack([(c * al + x[..., :3] * x[..., 3:] * (1 - al)) / np.maximum(A, 1e-4), A])

    def photo(s, ligne, haut=HAUT, el=30, trait=1.4):
        """ligne : 0 = vers la droite de l'ecran, puis sens horaire."""
        s.S.vue((270 + 45 * ligne) % 360, el, (0, 0, s.g.SOL + haut))
        x0, y0, _, _ = s.S.cadre(14 if s.flamme is None else 14 + int(.5 * s.taille * FINESSE / s.S.metres))
        p = s.S.passes(str(TEMP / f"_{os.getpid()}.exr"))
        x = dessine(*p, s.S.matieres, f=FINESSE, trait=trait)
        x[..., :3] *= np.maximum(x[..., :3].max(-1, keepdims=True), 1e-3) ** (CLARTE - 1)
        if s.flamme is not None:
            x = s.volutes(x, p[2], x0, y0)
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
    r = pickle.load(open(f, "rb")) if f.exists() and len(gestes) < len(SIX) else {}
    with Pool(4) as p:
        r.update(zip(gestes, p.map(_filme, [(nom, g) for g in gestes], 1)))
    pickle.dump(r, open(f, "wb"))
    return r


POSITIONS = (("Au repos, de face", "repos", 0, 2), ("Au repos", "repos", 6, 1), ("De profil", "repos", 0, 0), ("De dos", "repos", 0, 6),
    ("Marche, 1", "marche", 0, 1), ("Marche, 2", "marche", 4, 1), ("Marche, 3", "marche", 8, 1), ("Marche, 4", "marche", 12, 1),
    ("Attaque, l'élan", "attaque", 1, 1), ("Attaque, le coup", "attaque", 4, 1), ("Attaque, la suite", "attaque", 6, 1), ("Attaque, de profil", "attaque", 4, 0),
    ("À distance, la visée", "tir", 2, 1), ("À distance, de profil", "tir", 3, 0), ("Touché", "touche", 2, 1), ("À terre", "chute", 11, 1))


ENTREE = (("Entrée en scène, 1", "entree", 1, 2), ("Entrée en scène, 2", "entree", 4, 2), ("Entrée en scène, 3", "entree", 8, 2), ("Entrée en scène, 4", "entree", 15, 2))


def panneau(nom, titre=None, case=500, haute=540, colonnes=4):
    """Le panneau des positions d'un heros, a la meme echelle partout."""
    from PIL import ImageDraw, ImageFont
    poses = pickle.load(open(TEMP / f"{nom}.pkl", "rb"))
    st = Studio(*heros(nom), 1100, 236, 14)
    police = lambda n, t: ImageFont.truetype(str(SORTIE.parents[1] / f"polices/{n}.ttf"), t)
    positions = (ENTREE if "entree" in poses else ()) + POSITIONS
    n, haut = -(-len(positions) // colonnes), 90
    O = Image.new("RGB", (colonnes * case, haut + n * (haute + 40)), (62, 66, 50))
    d = ImageDraw.Draw(O)
    d.text((colonnes * case / 2, haut / 2), titre or nom, (236, 220, 184), police("Almendra-700", 52), anchor="mm")
    for k, (texte, g, i, l) in enumerate(positions):
        st.pose(g, poses[g][i])
        im = st.photo(l, trait=2.4)
        im = im.crop(im.getbbox())
        if im.width > case - 16 or im.height > haute - 16:
            im.thumbnail((case - 16, haute - 16), Image.LANCZOS)
        x, y = k % colonnes * case, haut + k // colonnes * (haute + 40)
        d.rectangle((x + 4, y + 4, x + case - 4, y + haute + 34), fill=(118, 124, 92))
        d.text((x + case / 2, y + haute + 14), texte, (40, 34, 26), police("AlegreyaSans-700", 26), anchor="mm")
        O.paste(im, (x + (case - im.width) // 2, y + haute - 10 - im.height), im)
    O.save(TEMP / f"panneau_{nom}.png")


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
    foulee = 1.14 * heros(nom)[1].C1.ech / 1.048                            # celle du Guerrier, a la longueur de ses jambes
    json.dump({"cote": COTE, "foulee": round(foulee, 3), "images": decoupe}, open(SORTIE / f"{nom}.json", "w"), separators=(",", ":"))
    print(nom, planche.size, len(images))


if __name__ == "__main__":
    nom, *suite = sys.argv[1:]
    if suite[:1] == ["--part"]:
        photographie(nom, int(suite[1]), int(suite[2]), suite[3:])
    elif suite[:1] == ["panneau"]:
        if not (TEMP / f"{nom}.pkl").exists():
            prepare(nom, SIX)
        panneau(nom, *suite[1:])
    else:
        if suite != ["ranger"]:
            choix = suite or list(SIX)
            (TEMP / nom).mkdir(exist_ok=True)
            prepare(nom, choix)
            taches = [subprocess.Popen([sys.executable, "planche.py", nom, "--part", str(k), "4", *choix], cwd=ICI, stdout=subprocess.DEVNULL) for k in range(4)]
            if any(t.wait() for t in taches):
                sys.exit("une photo a rate")
        range_(nom)
