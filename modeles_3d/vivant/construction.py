"""Film accelere de la construction d'un heros : le corps nu, puis chaque couche, puis le trait, puis la vie.

    python3 construction.py       ecrit sorties/construction_<nom>.mp4 et une image par etape
"""
import subprocess, sys
from PIL import ImageDraw, ImageFont
from planche import *

COTE_FILM, METRES, FPS = 720, 2.45, 12
POLICES = ICI.parents[1] / "jeu/polices"
IMAGES_FILM = TEMP / f"film_{NOM}"
# titre, pieces qui arrivent (debut de leur nom), nombre d'images, peint ou non
ETAPES = [
    ("Un vrai corps humain", ["base"], 10, False),
    ("Le visage, d'après ta peinture", ["tete", "oeil", "cheveux"], 9, False),
    ("Les habits", ["pantalon", "bottes", "revers", "gants"], 8, False),
    ("La cotte de mailles", ["mailles", "jupe"], 7, False),
    ("Les ceintures", ["ceinture", "boucle", "langue", "bourse", "baudrier"], 6, False),
    ("L'armure", ["genou", "coude", "avantbras", "epaule"], 8, False),
    ("L'écharpe et la cape", ["echarpe", "fibule", "cape"], 7, False),
    ("L'épée et le bouclier", ["ecu", "umbo", *EPEE], 7, False),
    ("Le trait et le pinceau du jeu", [], 14, True),
]


def plan():
    """La liste des images : (etape, pieces visibles, angle, geste, numero de pose)."""
    images, vues, total, n = [], [], sum(e[2] for e in ETAPES), 0
    for k, (_, arrivent, duree, _) in enumerate(ETAPES):
        for i in range(duree):
            images.append((k, tuple(vues + arrivent[:1 + i * len(arrivent) // max(1, duree - 3)]), 45 - 360 * n / total, "repos", n // 3 % 12))
            n += 1
        vues = vues + arrivent
    for g, tours in (("marche", 2), ("attaque", 1)):
        for i in range(GESTES[g][0] * tours):
            images.append((len(ETAPES), tuple(vues), 45, g, i % GESTES[g][0]))
    return images


# le mannequin de depart, et la piece qui recouvre chacun de ses morceaux
COUVERT = {"base_tete": "tete", "base_mains": "gants", "base_pieds": "bottes", "base_corps": "avantbras"}


def base():
    f, peau_, w = G["body"], C("c79a7c"), lambda *n: sum(W0[:, ix[k]] for k in n)
    doigts_ = [n for n in NOMS if n[:4] in ("hand", "inde", "midd", "ring", "pink", "thum")]
    for nom, m in (("base_tete", w("head", "neck_01") > .35), ("base_mains", w(*doigts_) > .3), ("base_pieds", v0[:, 2] < -.70)):
        g = f[m[f].all(1)]
        g = g[(np.ptp(v0[g], axis=1) < .06).all(1)]
        P.append(Piece(nom, v0, g, W0, peau_, "peau"))
    X, g, _ = coque(np.ones(len(VT), bool), .004)
    P.append(Piece("base_corps", X[:, :3], g, X[:, 3:], patine(X[:, :3], C("8d8272"), 20, .1), "tissu"))


def filme(part, parts):
    base()
    poses = pickle.load(open(TEMP / f"{NOM}.pkl", "rb"))
    S = Scene(COTE_FILM * FINESSE, METRES, 10)
    monte(S, P)
    j, fente, cj, cc = pieces_tissu()
    S.objet("jupe", jupe, FJ, cj, S.O["mailles"].data.materials[0], uvj)
    S.objet("cape", cape0, FC, cc, S.O["pantalon"].data.materials[0])
    S.sc.render.threads_mode, S.sc.render.threads = "FIXED", 1
    for n, (k, vues, angle, g, i) in list(enumerate(plan()))[part::parts]:
        _, M, a, b = poses[g][i]
        for nom, o in S.O.items():
            o.hide_render = not nom.startswith(vues) or COUVERT.get(nom) in vues
        for p in P:
            if not S.O[p.nom].hide_render:
                S.bouge(p.nom, peau(p.v, p.W, NOMS, OS, M))
        S.bouge("jupe", a)
        S.bouge("cape", b)
        S.vue(angle, 14, (0, 0, SOL + .93))
        peint = k >= len(ETAPES) - 1
        S.sc.render.resolution_percentage = 100 if peint else 100 // FINESSE
        col, *reste = S.passes(str(TEMP / f"_f{part}.exr"))
        if peint:
            x = dessine(col, *reste, f=FINESSE, trait=1.5)
        else:
            x = col.copy()
            x[..., :3] = np.clip(x[..., :3] / np.maximum(x[..., 3:], 1e-4), 0, 1) ** (1 / 2.2)
        Image.fromarray((np.clip(x, 0, 1) * 255).round().astype("uint8"), "RGBA").save(IMAGES_FILM / f"{n:03d}.png")


def monte_le_film():
    y, x = np.mgrid[0:COTE_FILM, 0:COTE_FILM] / COTE_FILM - .5
    fond = np.array([66, 54, 44]) * (1.25 - 1.3 * np.hypot(x, y * .9))[..., None]
    fond = Image.fromarray(np.clip(fond, 0, 255).astype("uint8"))
    titre = ImageFont.truetype(str(POLICES / "Almendra-700.ttf"), 34)
    ffmpeg = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{COTE_FILM}x{COTE_FILM}",
        "-r", str(FPS), "-i", "-", "-c:v", "libx264", "-crf", "20", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
        str(TEMP / f"construction_{NOM}.mp4")], stdin=subprocess.PIPE)
    images = plan()
    for n, (k, _, _, g, _) in enumerate(images):
        im = fond.copy()
        d = ImageDraw.Draw(im)
        d.ellipse((COTE_FILM * .31, COTE_FILM * .838, COTE_FILM * .69, COTE_FILM * .905), fill=(40, 32, 27))
        x = Image.open(IMAGES_FILM / f"{n:03d}.png")
        im.paste(x, (0, 0), x)
        d.text((COTE_FILM / 2, 672), ETAPES[k][0] if k < len(ETAPES) else "Il prend vie", (240, 222, 184), titre, "mm", stroke_width=2, stroke_fill=(30, 22, 18))
        if n + 1 == len(images) or images[n + 1][0] != k:
            im.save(TEMP / f"etape_{k + 1}_{NOM}.png")
        ffmpeg.stdin.write(im.tobytes())
    ffmpeg.stdin.close()
    ffmpeg.wait()


if __name__ == "__main__":
    if "--part" in sys.argv:
        filme(int(sys.argv[2]), int(sys.argv[3]))
    else:
        IMAGES_FILM.mkdir(exist_ok=True)
        taches = [subprocess.Popen([sys.executable, "construction.py", "--part", str(k), "4"], cwd=ICI) for k in range(4)]
        if any(t.wait() for t in taches):
            sys.exit("une image a rate")
        monte_le_film()
