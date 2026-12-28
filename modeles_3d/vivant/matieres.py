"""Les matieres du studio : mailles et broderies peintes, tissu, cuir, acier, peau, bois, lueur."""
import os
from atelier import *
from PIL import ImageDraw, ImageFilter


def enregistre(im, f):
    """D'un seul coup : quatre photographes lisent ces images en meme temps."""
    q = f.with_name(f"{f.stem}.{os.getpid()}.png")
    im.save(q)
    os.replace(q, f)


def mailles(f, n=512, k=26):
    """Rangs d'anneaux peints : petits croissants clairs sur fond sombre."""
    y, x = np.mgrid[0:n, 0:n] / n * k
    r = np.floor(y)
    x = x * 1.35 + .5 * (r % 2)
    u, w = x - np.floor(x) - .5, y - r - .5
    d = np.hypot(u * 1.15, w * .9 - .18)
    a = np.exp(-((d - .40) / .13) ** 2) * (w < .25)
    g = np.random.RandomState(1).rand(64, 64)
    t = .11 + .62 * a * (.65 + .6 * g[(r.astype(int)) % 64, np.floor(x).astype(int) % 64])
    enregistre(Image.fromarray((np.clip(np.stack([t] * 3, -1), 0, 1) * 255).astype("uint8")), f)


def broderie(nom, dessin, taille=(1536, 768)):
    """Une etoffe peinte, qui fait le tour du corps : x = tour (0 = devant), y = du haut vers le bas."""
    f = TEMP / f"{nom}.png"
    im = Image.new("RGB", taille)
    dessin(ImageDraw.Draw(im), *taille)
    x = np.asarray(im).astype(float)
    y, u = np.mgrid[0:taille[1], 0:taille[0]] / 60.
    x *= (1 + .10 * bruit(np.stack([u, y * .5, u * 0], -1).reshape(-1, 3), 3).reshape(taille[::-1]))[..., None]
    enregistre(Image.fromarray(x.clip(0, 255).astype("uint8")), f)
    return "tex:" + nom


def monte(S, P, tissus=()):
    """Cree les matieres et pose toutes les pieces dans la scene."""
    mailles(TEMP / "mailles.png")
    M = {"mailles": S.matiere("mailles", str(TEMP / "mailles.png"), .6), "tissu": S.matiere("tissu", rug=.95),
        "cuir": S.matiere("cuir", rug=.6), "acier": S.matiere("acier", rug=.34, brillant=.75), "peau": S.matiere("peau", rug=.7),
        "cheveux": S.matiere("cheveux", rug=.6), "bois": S.matiere("bois", rug=.8), "lueur": S.matiere("lueur", lueur=1.)}
    for p in [*P, *tissus]:
        if p.mat not in M:
            M[p.mat] = S.matiere(p.mat, str(TEMP / f"{p.mat[4:]}.png"), .95)
    for p in P:
        S.objet(p.nom, p.v, p.F, p.col, M[p.mat], p.uv, matiere=p.mat)
    for t in tissus:
        S.objet(t.nom, t.p, t.F, t.col, M[t.mat], t.uv, matiere=t.mat, ferme=(t.nu, t.nv) if t.ferme and t.mat.startswith("tex:") else None)
