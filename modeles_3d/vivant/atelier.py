"""L'atelier : un corps humain, et de quoi l'habiller et l'armer.

Chaque heros (guerrier.py, magicien.py...) prend un Atelier et y pose ses pieces. Les hauteurs sont
celles du corps du Guerrier ; `ref` et `z` font la correspondance avec les autres tailles.
"""
from corps import *
from outils import *
from PIL import Image

C = lambda h: (np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255) ** 2.2
CUIR, CUIRF, ACIER, FER = C("6b4836"), C("4c352a"), C("868b90"), C("b2b8bd")
TAILLE = .215                           # la ceinture
# articulations du corps de reference, de bas en haut
REPERES = {"foot_l": -.746, "calf_l": -.306, "thigh_l": .122, "spine_01": .215, "spine_03": .34, "neck_01": .686, "head": .783}
PROFONDEUR = .2022                      # du ventre au dos, a hauteur de taille
DOIGTS = [f"{d}_0{k}" for d in ("index", "middle", "ring", "pinky", "thumb") for k in (1, 2, 3)]
U = lambda v: v / np.linalg.norm(v)


def patine(v, col, f=14, a=.18, d=0):
    return np.clip(col * (1 + a * bruit(v * f + d, 3))[:, None], 0, 1)


def le_long(p, a, b):
    return ((p - a) @ (b - a)) / ((b - a) @ (b - a))


def cylindre(zr, k=10):
    """Objet tourne autour de z : liste de (hauteur, rayon)."""
    z, r = np.array(zr, float).T
    t = np.arange(k) / k * 2 * np.pi
    v = np.stack([r[:, None] * np.cos(t), r[:, None] * np.sin(t), np.repeat(z[:, None], k, 1)], -1).reshape(-1, 3)
    i, j = np.meshgrid(np.arange(len(z) - 1), np.arange(k), indexing="ij")
    l = (j + 1) % k
    return v, np.stack([i * k + j, i * k + l, (i + 1) * k + l, (i + 1) * k + j], -1).reshape(-1, 4)


def boule(c, r, nu=16, nv=10, carre=1.):
    """Ellipsoide ; carre < 1 : coins de plus en plus marques."""
    T, F = np.meshgrid(np.linspace(0, 2 * np.pi, nu, endpoint=False), np.linspace(0, np.pi, nv), indexing="ij")
    p = lambda x: np.sign(x) * np.abs(x) ** carre
    v = np.stack([p(np.sin(F)) * p(np.cos(T)), p(np.sin(F)) * p(np.sin(T)), p(np.cos(F))], -1).reshape(-1, 3)
    return v * np.asarray(r) + c, grille(nu, nv, True)


def ensemble(*vf):
    """Plusieurs maillages de quads en un seul."""
    n = np.cumsum([0] + [len(v) for v, _ in vf])
    return np.concatenate([v for v, _ in vf]), np.concatenate([np.asarray(f) + k for (_, f), k in zip(vf, n)])


class Tissu:
    """Une nappe a simuler : `accroche` points de depart de chaque fil restent cousus au corps."""
    def __init__(s, nom, p, nu, nv, ferme, W, col, mat, uv=None, accroche=1, os_=None, sur=None, **reglages):
        s.nom, s.p, s.nu, s.nv, s.ferme, s.W, s.col, s.mat, s.uv, s.os = nom, p, nu, nv, ferme, W, col, mat, uv, os_
        s.sur = sur                     # nom de l'etoffe portee en dessous
        s.fixes = np.concatenate([np.arange(nu) * nv + k for k in range(accroche)])
        s.F, s.reglages = grille(nu, nv, ferme), reglages


class Atelier:
    def __init__(s, nom, cibles, tete=1.17, mains=1.12, forme=None):
        s.nom, s.P, s.tissus = nom, [], []
        v0, s.G, OS, PO, _ = corps(cibles)
        s.NOMS = [k for k in OS if k != "Root"]
        s.ix = {k: i for i, k in enumerate(s.NOMS)}
        # les habits de MakeHuman n'ont pas toujours de poids : on prend ceux du corps le plus proche
        W0 = np.stack([PO[k] for k in s.NOMS], 1)
        t = W0.sum(1)
        b = np.unique(s.G["body"])
        sans = b[t[b] <= .5]
        W0[sans] = 0
        W0[sans[v0[sans, 2] > OS["neck_01"][0][2]], s.ix["head"]] = 1
        b = b[W0[b].sum(1) > .5]
        manque = np.nonzero(W0.sum(1) < .5)[0]
        W0[manque] = W0[b][cKDTree(v0[b]).query(v0[manque], k=4)[1]].mean(1)
        W0 /= W0.sum(1)[:, None]
        if forme:
            v0 = forme(v0)
            OS = {n: (forme(a[None])[0], forme(z[None])[0], p) for n, (a, z, p) in OS.items()}
        s.v0, s.W0, s.OS = v0, W0, OS
        # tete et mains un peu plus grandes : proportions des peintures, lisibles en petit
        s.grossit("head", tete, ["head"])
        for c in "lr":
            s.grossit("hand_" + c, mains, ["hand_" + c] + [f"{d}_{c}" for d in DOIGTS])
        X, F, _ = serre(np.c_[v0, W0], s.G["helper-tights"])
        X, F = subdivise(X, F, 2)
        s.VT, s.WT = X[:, :3], X[:, 3:] / X[:, 3:].sum(1)[:, None]
        s.NT = normales(s.VT, F)
        if ((s.VT - s.VT.mean(0)) * s.NT).sum(1).mean() < 0:
            F, s.NT = F[:, ::-1], -s.NT
        s.FT, s.arbre = F, cKDTree(s.VT)
        s._zc = [OS[n][0][2] for n in REPERES]
        s.k = OS["upperarm_l"][0][0] / .207     # carrure par rapport au Guerrier
        s.zt = s.ref(s.VT[:, 2])
        s.bras = {c: le_long(s.VT, s.J("upperarm_" + c), s.J("lowerarm_" + c)) for c in "lr"}
        s.av = {c: le_long(s.VT, s.J("lowerarm_" + c), s.J("hand_" + c)) for c in "lr"}
        s.wb = {c: s.wt("upperarm_" + c, "lowerarm_" + c, "hand_" + c) for c in "lr"}
        s.estbras = np.maximum(s.wb["l"], s.wb["r"])
        s.carrure(.030)

    # --- mesures

    def J(s, n):
        return s.OS[n][0]

    def _interp(s, x, a, b):
        x, a, b = np.asarray(x, float), np.asarray(a), np.asarray(b)
        y = np.interp(x, a, b)
        k0, k1 = (b[1] - b[0]) / (a[1] - a[0]), (b[-1] - b[-2]) / (a[-1] - a[-2])
        return np.where(x < a[0], b[0] + (x - a[0]) * k0, np.where(x > a[-1], b[-1] + (x - a[-1]) * k1, y))

    def ref(s, z):
        """Hauteur sur le corps de reference."""
        return s._interp(z, s._zc, list(REPERES.values()))

    def z(s, h):
        """Hauteur sur ce corps-ci."""
        return s._interp(h, list(REPERES.values()), s._zc)

    def grossit(s, os_, k, noms):
        w = s.W0[:, [s.ix[n] for n in noms]].sum(1)[:, None]
        c = s.OS[os_][0]
        k = np.asarray(k, float)
        s.v0 += w * (s.v0 - c) * (k - 1)
        for n in noms:
            a, z, p = s.OS[n]
            s.OS[n] = (c + (a - c) * k, c + (z - c) * k, p)

    def wt(s, *n):
        return s.WT[:, [s.ix[k] for k in n]].sum(1)

    def poids(s, p, k=6):
        d, i = s.arbre.query(p, k=k)
        w = 1 / (d + .004)
        return (s.WT[i] * (w / w.sum(1)[:, None])[..., None]).sum(1)

    def os_seul(s, n, N):
        W = np.zeros((N, len(s.NOMS)))
        for k, x in (n.items() if isinstance(n, dict) else {n: 1}.items()):
            W[:, s.ix[k]] = x
        return W

    def ajoute(s, nom, v, F, W, col, mat, uv=None):
        s.P.append(Piece(nom, v, F, s.os_seul(W, len(v)) if isinstance(W, (str, dict)) else W, col, mat, uv))

    # --- coques posees sur le corps

    def coque(s, masque, h, liss=0, epaisseur=0):
        """h = distance a la peau (nombre ou par sommet). Rend (sommets+poids, faces, sommets d'origine)."""
        f = s.FT[masque[s.FT].all(1)]
        X, f, u = serre(np.c_[s.VT + s.NT * np.reshape(h, (-1, 1)), s.WT], f)
        if liss:
            X[:, :3] = lisse(X[:, :3], f, liss)
        if epaisseur:
            X, f = epais(X, f, epaisseur)
            u = np.r_[u, u]
        return X, f, u

    def torse(s, bas=TAILLE - .035, manches=1.02, cou=.716):
        """Masque : le buste, et les bras jusqu'a `manches` (1 = coude, 2 = poignet, 0 = sans)."""
        m = (s.zt > bas) & (s.zt < cou)
        for c in "lr":
            m &= ~((s.wb[c] > .5) & (s.bras[c] > min(manches, 1.02)) & (s.av[c] > manches - 1))
        m &= ~((s.estbras < .5) & (abs(s.VT[:, 0]) > .33 * s.k))
        return m if manches else m & (s.estbras < .42)

    def mailles(s, manches=1.02):
        h = .016 + .012 * np.maximum(*(doux(.6, 1., s.bras[c]) * (s.wb[c] > .4) for c in "lr"))
        X, f, u = s.coque(s.torse(manches=manches), h, 6, .012)
        v = X[:, :3]
        tour_ = np.arctan2(v[:, 0], -v[:, 1]) * .17
        bras = np.arctan2(v[:, 1] + .02, v[:, 2] - s.z(.45)) * .07
        uv = np.where((s.estbras[u] > .5)[:, None], np.c_[bras, abs(v[:, 0]) * 1.4], np.c_[tour_, v[:, 2]])
        s.ajoute("mailles", v, f, X[:, 3:], np.ones(3), "mailles", uv * 5.2)

    def haut(s, nom, col, manches=1.95, h=.014, mat="tissu", plis=.006, bas=TAILLE - .035, cou=.716, evase=0, ep=.008, liss=4, frequence=20):
        """Un vetement du haut ; evase = ouverture des manches au poignet."""
        g = h + plis * bruit(s.VT * [frequence, frequence, frequence * .7], 2)
        if evase:
            g = g + evase * np.maximum(*(doux(.0, 1., s.av[c]) * (s.wb[c] > .5) for c in "lr"))
        X, f, u = s.coque(s.torse(bas, manches, cou), g, liss, ep)
        s.ajoute(nom, X[:, :3], f, X[:, 3:], patine(X[:, :3], col, 14, .14) if np.ndim(col) == 1 else col(X[:, :3], u), mat)
        return X, f, u

    def pantalon(s, col, genou=.12, h=.012):
        z = s.zt
        X, f, _ = s.coque((z < TAILLE + .02) & (z > -.306 - genou), h + .006 * bruit(s.VT * 22, 2) - .034 * doux(-.16, -.06, z), 3)
        s.ajoute("pantalon", X[:, :3], f, X[:, 3:], patine(X[:, :3], col), "tissu")

    def bottes(s, col, revers=None, haut=-.361):
        z = s.zt
        h = .016 + .01 * doux(-.62, -.45, z) + .004 * bruit(s.VT * [10, 10, 34], 2) * doux(-.72, -.6, z)
        X, f, _ = s.coque(z < haut, h, 2)
        v = X[:, :3]
        bas = v[:, 2].min()
        v[:, 2] = np.where(v[:, 2] < bas + .022, bas, v[:, 2])
        c = patine(v, col)
        c[v[:, 2] < bas + .02] *= .45
        s.ajoute("bottes", v, f, X[:, 3:], c, "cuir")
        if revers is None:
            return
        for c in "lr":
            a, b = s.J("calf_" + c), s.J("foot_" + c)
            n = 56
            th = np.arange(n) / n * 2 * np.pi
            rangs = []
            for k, (q, r) in enumerate(((.115, .066), (.12, .078), (.2, .092), (.30, .099), (.30, .092), (.2, .082))):
                e = .028 * (np.abs(np.sin(th * 1.5 + .9)) < .16) * (k in (3, 4))
                r = r * s.jambe
                rangs.append(a + (b - a) * q + [0, .004, 0] + np.c_[np.cos(th) * r, np.sin(th) * r * 1.05, e * 3 + .006 * np.sin(th * 5) * (k in (3, 4))])
            v = np.stack(rangs, 1).reshape(-1, 3)
            s.ajoute("revers_" + c, v, grille(n, 6, True), "calf_" + c, patine(v, revers, 20, .2), "cuir")

    @property
    def jambe(s):
        """Grosseur du mollet par rapport au Guerrier."""
        m = (abs(s.zt + .42) < .02) & (s.VT[:, 0] > 0)
        return np.ptp(s.VT[m][:, 0]) / .1188

    def genouilleres(s, col=ACIER, mat="acier"):
        for c in "lr":
            k0, g = s.J("calf_" + c), s.jambe
            nu, nv = 22, 26
            U_, V_ = np.meshgrid(np.linspace(-1, 1, nu), np.linspace(-1, 1, nv), indexing="ij")
            larg = np.where(V_ > -.1, 1 - .28 * doux(.35, 1, V_), 1 - .62 * doux(-.1, -1, V_))
            a = U_ * larg * 1.05
            r = (.079 + .016 * np.exp(-(U_ ** 2 * 2.2 + (V_ - .05) ** 2 * 2.5)) - .004 * V_ ** 2) * g
            v = np.stack([k0[0] + np.sin(a) * r, k0[1] + .012 - np.cos(a) * r, k0[2] + .012 + V_ * .088 * g], -1).reshape(-1, 3)
            v, f = epais(v, grille(nu, nv)[:, ::-1], .006)
            s.ajoute("genou_" + c, v, f, {"calf_" + c: .5, "thigh_" + c: .5}, patine(v, col, 18, .16), mat)

    def mains(s, col, mat="cuir", gonfle=.004):
        """Les vraies mains du corps : gantees, ou nues avec la couleur de la peau."""
        fb = s.G["body"]
        m = s.W0[:, [s.ix[n] for n in s.NOMS if n[:4] in ("hand", "inde", "midd", "ring", "pink", "thum")]].sum(1) > .35
        X, f, _ = serre(np.c_[s.v0, s.W0], fb[m[fb].all(1)])
        X, f = subdivise(X, f, 1)
        X[:, :3] += normales(X[:, :3], f) * gonfle
        s.ajoute("gants", X[:, :3], f, X[:, 3:], patine(X[:, :3], col, 25, .2 if mat == "cuir" else .06), mat)

    def chair(s, masque, col, n=2, nom="chair", cri=0.):
        """La peau nue, muscles compris. masque : sommets du corps gardes ; col(v, normales, relief) rend les couleurs.
        cri : a quel point sa bouche peut s'ouvrir (voir Gestes.cri)."""
        fb, bouche = s.G["body"], np.zeros_like(s.v0)
        if cri:
            for q in ("mouth-open", "mouth-depression-retraction"):
                i, d = cible("expression/units/caucasian/" + q)
                bouche[i] += d * cri * (1 if q == "mouth-open" else .5)
        X, f, _ = serre(np.c_[s.v0, bouche, s.W0], fb[masque[fb].all(1)])
        X, f = subdivise(X, f, n)
        v = X[:, :3]
        s.ajoute(nom, v, f, X[:, 6:], col(v, normales(v, f), relief(v, f, 10 * n)), "peau")
        if cri:
            s.P[-1].cri = X[:, 3:6]
            s._bouche = cKDTree(v), X[:, 3:6]
        return X, f

    def suit_la_bouche(s, noms, ou=None):
        """Ces pieces (dents, defenses) bougent avec la machoire quand il crie."""
        for p in s.P:
            if p.nom in noms:
                a, d = s._bouche
                p.cri = np.broadcast_to(d[a.query(ou if ou is not None else p.v.mean(0))[1]], p.v.shape)

    def dents(s, col=C("cfc09a")):
        for q in ("upper", "lower"):
            X, f, _ = serre(np.c_[s.v0, s.W0], s.G[f"helper-{q}-teeth"])
            s.ajoute("dents_" + q, X[:, :3], f, X[:, 3:], col, "peau")

    def yeux(s, col=C("4a3524"), blanc=C("d9cfc4"), r=.0065):
        g = (s.oeil[1, 0] - s.oeil[0, 0]) / .068
        for c, o in zip("rl", s.oeil):
            X, f, _ = serre(np.c_[s.v0, s.W0], s.G[f"helper-{c}-eye"])
            X, f = subdivise(X, f, 1)
            d = np.linalg.norm((X[:, :3] - o)[:, [0, 2]], axis=1)
            s.ajoute("oeil_" + c, X[:, :3], f, X[:, 3:], np.where(((X[:, 1] < o[1]) & (d < r * g))[:, None], col, blanc), "peau")

    def avant_bras(s, c, col, mat, d=.012, haut=.05):
        a = s.av[c]
        X, f, _ = s.coque((s.wb[c] > .5) & (a > haut) & (a < 1.12), d + .010 * doux(.35, .05, a) + .007 * doux(.9, 1.1, a), 4, .006)
        s.ajoute("avantbras_" + c, X[:, :3], f, X[:, 3:], patine(X[:, :3], col, 18, .18), mat)

    def coude(s, c, col, d=.017):
        X, f, _ = s.coque((s.wb[c] > .5) & (s.av[c] > -.14) & (s.av[c] < .12), d, 3)
        s.ajoute("coude_" + c, X[:, :3], f, X[:, 3:], patine(X[:, :3], col, 20, .2), "tissu")

    def epaulieres(s, col=ACIER, mat="acier", taille=1., lames=3, bord=None, motif=None, cotes="lr"):
        """Des lames qui se recouvrent, de l'epaule au milieu du bras. motif(lame, le long, autour) : gravure claire."""
        for c in cotes:
            g = 1 if c == "l" else -1
            a, b = s.J("upperarm_" + c), s.J("lowerarm_" + c)
            ax = U(b - a)
            de = U(np.array([g * .55, 0, 1.]) - ax * (np.array([g * .55, 0, 1.]) @ ax))
            fr = np.cross(ax, de) * g
            for k in range(lames):
                q0, q1, r0, r1 = ((-.27, .235, .070, .123), (.10, .36, .110, .115), (.25, .50, .104, .108))[k]
                nu, nv = (110, 48) if motif and k == 0 else (40, 12)
                th, w = np.meshgrid(np.linspace(-1.72, 1.72, nu), np.linspace(0, 1, nv), indexing="ij")
                r = (r0 + (r1 - r0) * (np.sin(w * np.pi / 2) if k == 0 else w)) * taille * s.k ** .5
                q = q0 + (q1 - q0) * w - (.10 * (th / 1.72) ** 2 * w if k == 0 else 0)
                r = r + .006 * (w > .88) * taille
                L = np.linalg.norm(b - a)
                v = a + ax * (q * L)[..., None] + de * (np.cos(th) * r)[..., None] + fr * (np.sin(th) * r * 1.02)[..., None]
                f = grille(nu, nv) if g > 0 else grille(nu, nv)[:, ::-1]
                X, f = epais(v.reshape(-1, 3), f, .007)
                W = {"clavicle_" + c: .45, "upperarm_" + c: .4, "spine_03": .15} if k == 0 else {"clavicle_" + c: .12, "upperarm_" + c: .88}
                cl = patine(X, col, 16, .15, k * 3)
                if bord is not None:
                    w2, t2 = np.r_[w.ravel(), w.ravel()], np.abs(np.r_[th.ravel(), th.ravel()])
                    cl = np.where(((w2 > .8) | (t2 > 1.52))[:, None], patine(X, bord, 16, .15), cl)
                if motif is not None:
                    q = motif(k, np.r_[w.ravel(), w.ravel()], np.r_[th.ravel(), th.ravel()])
                    cl[q] = np.minimum(cl[q] * 1.75, 1)
                s.ajoute(f"epaule{k}_{c}", X, f, W, cl, mat)

    # --- ceintures

    def carrure(s, d):
        """Le corps gonfle sur lequel se posent ceintures et baudriers."""
        s.BUSTE = (s.VT + s.NT * d)[(s.estbras < .35) & (s.zt > -.05) & (s.zt < .66)]

    def tour(s, n, h, incl=(0, 0), ep=.0):
        """Anneau pose sur les habits a la hauteur h ; incl = pente (x, y)."""
        M, h = s.BUSTE, float(s.z(h))
        th = np.arange(n) / n * 2 * np.pi
        tr = M[np.abs(M[:, 2] - (h + M[:, 0] * incl[0] + M[:, 1] * incl[1])) < .02]
        an, r = np.arctan2(tr[:, 0], -tr[:, 1]), np.hypot(tr[:, 0], tr[:, 1])
        R = np.array([r[np.abs((an - t + np.pi) % (2 * np.pi) - np.pi) < .14].max() + ep for t in th])
        o = np.c_[np.sin(th) * R, -np.cos(th) * R, np.zeros(n)]
        o = (o * 2 + np.roll(o, 1, 0) + np.roll(o, -1, 0)) / 4
        o[:, 2] = h + o[:, 0] * incl[0] + o[:, 1] * incl[1]
        return o

    def ceinture(s, nom, h, incl, ep, l, col=CUIR, boucle=None):
        p = s.tour(90, max(h, TAILLE - .02), incl, ep)
        p[:, 2] += h - max(h, TAILLE - .02)
        e = .006
        v, f = balaye(p, np.array([[-e, -l], [e * .7, -l], [e, -l * .6], [e, l * .6], [e * .7, l], [-e, l]]), True)
        s.ajoute(nom, v, f, s.poids(v * [.9, .9, 1]), patine(v, col, 22, .2), "cuir")
        if boucle is not None:
            q, e = p[2], .026
            car = np.array([[-e, 0, -e * .9], [e, 0, -e * .9], [e, 0, e * .9], [-e, 0, e * .9]]) + q + [0, -.009, 0]
            car = np.concatenate([np.linspace(car[k], car[(k + 1) % 4], 6, endpoint=False) for k in range(4)])
            v, f = balaye(car, np.array([[-.004, -.004], [.004, -.004], [.004, .004], [-.004, .004]]) * 1.2, True, [0, -1, 0])
            s.ajoute("boucle", v, f, s.poids(v), boucle, "acier")
            q = p[-9]
            v, f = balaye(np.c_[np.full(12, q[0]), np.full(12, q[1] - .012) - np.linspace(0, .018, 12), np.linspace(q[2], q[2] - .17, 12)],
                np.array([[-.004, -.016], [.004, -.016], [.004, .016], [-.004, .016]]), False, [1, 0, 0])
            s.ajoute("langue", v, f, {"pelvis": .55, "thigh_r": .45}, patine(v, col * .9, 22, .2), "cuir")
        return p

    def bourse(s, i=22, col=CUIR, r=(.03, .052, .058), nom="bourse"):
        """Pend a la ceinture ; i = place sur le tour (0 devant, 22 a gauche, 68 a droite)."""
        q = s.tour(90, TAILLE - .02, (0, 0), .03)[i]
        v, f = boule(q + [0, 0, -.055], r, 24, 12, .5)
        s.ajoute(nom, v, f, {"pelvis": .75, "thigh_l" if q[0] > 0 else "thigh_r": .25}, patine(v, col, 25, .22), "cuir")
        return q

    def baudrier(s, col=CUIR, centre=(.03, .0, .38), pente=(.62, 0, .78), nom="baudrier", l=.021, ep=.006):
        a, n = np.array([centre[0], centre[1], s.z(centre[2])]), U(np.array(pente))
        e1 = U(np.cross(n, [0, 1., 0]))
        e2 = np.cross(n, e1)
        q = s.BUSTE - a
        m = np.abs(q @ n) < .014
        x, y = q[m] @ e1, q[m] @ e2
        an, r, k = np.arctan2(y, x), np.hypot(x, y), 100
        th = np.arange(k) / k * 2 * np.pi - np.pi
        R = np.array([np.r_[r[np.abs((an - t + np.pi) % (2 * np.pi) - np.pi) < .16], 0].max() for t in th])
        R = np.interp(th, th[R > 0], R[R > 0], period=2 * np.pi) + ep
        R = (R + np.roll(R, 1) + np.roll(R, -1)) / 3
        p = a + (np.cos(th) * R)[:, None] * e1 + (np.sin(th) * R)[:, None] * e2
        T = np.roll(p, -1, 0) - np.roll(p, 1, 0)
        A = np.cross(T / np.linalg.norm(T, axis=1)[:, None], n)
        A *= np.sign(((p - p.mean(0)) * A).sum(1))[:, None]
        v = np.stack([p + A * i + n * j for i, j in ((-.006, -l), (.006, -l), (.006, l), (-.006, l))], 1).reshape(-1, 3)
        i, j = np.meshgrid(np.arange(k), np.arange(4), indexing="ij")
        i1, j1 = (i + 1) % k, (j + 1) % 4
        s.ajoute(nom, v, np.stack([i * 4 + j, i1 * 4 + j, i1 * 4 + j1, i * 4 + j1], -1).reshape(-1, 4), s.poids(v), patine(v, col, 22, .2), "cuir")

    # --- cou

    def echarpe(s, col, plis=None, nom="echarpe", gros=1.):
        """Gros plis qui tournent autour du cou."""
        base, n = s.J("neck_01"), 110
        th = np.arange(n) / n * 2 * np.pi
        for i, (rx, ry, hz, e, dev) in enumerate(plis or ((.150, .125, .006, .036, .0), (.118, .108, .040, .032, 1.7), (.168, .13, -.026, .028, 3.1), (.09, .092, .066, .024, 4.))):
            p = np.c_[np.sin(th) * rx * s.k, -np.cos(th) * ry * s.k - .012 + .012 * np.sin(th),
                hz - .055 * np.cos(th) * (1 - .25 * i % 2) + .012 * np.sin(3 * th + dev)] + [base[0], base[1] + .012, base[2] - .012]
            q = np.linspace(0, 2 * np.pi, 14, endpoint=False)
            e = (e * gros * (1 + .22 * np.sin(2 * th + dev) + .12 * np.sin(5 * th + dev)))[:, None]
            v, f = balaye(p, np.stack([np.cos(q) * e * .8, np.sin(q) * e * 1.05], -1), True)
            v += .004 * bruit(v * 40 + i * 9, 2)[:, None]
            s.ajoute(f"{nom}{i}", v, f, {"spine_03": .8, "neck_01": .2}, patine(v, col * (1.05 - .08 * i), 12, .2, i), "tissu")

    def fourrure(s, col, rangs=((.150, .130, -.030, .062), (.128, .112, .010, .055), (.102, .096, .042, .045)), nom="fourrure"):
        """Un col de poils : des meches courtes qui rayonnent autour du cou."""
        base, vf, cl, r = s.J("neck_01"), [], [], np.random.RandomState(5)
        for i, (rx, ry, h, L) in enumerate(rangs):
            for a in np.arange(84) / 84 * 2 * np.pi + i * .04:
                a += r.uniform(-.04, .04)
                d = np.array([np.sin(a), -np.cos(a), 0])
                o = base + d * [rx * s.k, ry * s.k, 0] + [0, 0, h - .030 * np.cos(a) - .012]
                u = np.linspace(0, 1, 6)[:, None]
                l = L * r.uniform(.8, 1.3)
                p = o - d * .035 + d * (u * (l + .035)) + np.array([0, 0, 1.]) * (.018 * np.sin(u * 2.6) - .55 * l * u ** 2) + np.cross(d, [0, 0, 1.]) * u ** 2 * r.uniform(-.025, .025)
                e = (.0125 * (1 - u[:, 0]) ** .7 + .001) * (L / .055)
                k = np.arange(6) / 6 * 2 * np.pi
                v, f = balaye(p, np.stack([np.cos(k) * e[:, None], np.sin(k) * e[:, None] * .6], -1), False, [0, 0, 1.])
                vf.append((v, f))
                cl.append(col * (r.uniform(.72, 1.15) + .35 * np.repeat(u[:, 0], 6))[:, None])
        v, f = ensemble(*vf)
        s.ajoute(nom, v, f, {"spine_03": .8, "neck_01": .2}, np.concatenate(cl), "cheveux")

    def touffes(s, nom, o, d, L, col, W, e=.012, seg=6, chute=.55, graine=5):
        """Du poil : a chaque racine o, une meche effilee de longueur L dans la direction d, qui retombe."""
        r, N = np.random.RandomState(graine), len(o)
        u, l = np.linspace(0, 1, seg)[None, :, None], (np.broadcast_to(L, N) * r.uniform(.75, 1.3, N))[:, None, None]
        d = d + r.uniform(-.22, .22, (N, 3))
        d /= np.linalg.norm(d, axis=1)[:, None]
        lar = np.cross(d, [0, 0, 1.]) + 1e-6
        lar /= np.linalg.norm(lar, axis=1)[:, None]
        p = o[:, None] + d[:, None] * (u * l) + np.array([0, 0, -1.]) * chute * l * u ** 2 + lar[:, None] * u ** 2 * r.uniform(-.4, .4, N)[:, None, None] * l
        k = np.arange(5) / 5 * 2 * np.pi
        g = (e * np.sin(np.pi * (.22 + .78 * u[..., 0])) ** .8 + .0008)[..., None] * np.ones((N, 1, 1))
        v = (p[:, :, None] + lar[:, None, None] * (np.cos(k) * g)[..., None] + np.cross(d, lar)[:, None, None] * (np.sin(k) * g * .45)[..., None]).reshape(-1, 3)
        i, j, h = np.meshgrid(np.arange(N) * seg * 5, np.arange(seg - 1) * 5, np.arange(5), indexing="ij")
        a, b = i + j + h, i + j + (h + 1) % 5
        teinte = col * (r.uniform(.60, 1.05, N)[:, None, None, None] + .70 * u[..., None] ** 1.5) * np.ones((1, 1, 5, 1))
        s.ajoute(nom, v, np.stack([a, b, b + 5, a + 5], -1).reshape(-1, 4), np.repeat(W, seg * 5, 0) if isinstance(W, np.ndarray) else W, teinte.reshape(-1, 3), "cheveux")

    def pelage(s, nom, masque, L, col, h=.02, espace=.022, tombe=.9, e=.012, graine=5):
        """Une fourrure posee sur le corps : des meches semees sur les sommets du masque, couchees vers le bas."""
        q, pris, r = np.nonzero(masque)[0], [], np.random.RandomState(graine)
        arbre, libre = cKDTree(s.VT[q]), np.ones(len(q), bool)
        for i in r.permutation(len(q)):
            if libre[i]:
                libre[arbre.query_ball_point(s.VT[q[i]], espace)] = False
                pris.append(q[i])
        n = s.NT[pris]
        d = n * .75 + np.array([0, 0, -tombe])
        s.touffes(nom, s.VT[pris] + n * (h[pris][:, None] if np.ndim(h) else h), d, L[pris] if np.ndim(L) else L, col, s.WT[pris], e, graine=graine)

    def corne(s, nom, base, axe, vers, L, r, W, col=C("d6c8a4"), courbe=1.1, n=24, mat="bois"):
        """Une corne, une defense ou une pointe : part selon axe, se courbe vers `vers`."""
        axe = U(np.asarray(axe, float))
        vers = np.asarray(vers, float)
        vers = U(vers - axe * (vers @ axe))
        u = np.linspace(0, 1, n)
        t = np.cos(u * courbe)[:, None] * axe + np.sin(u * courbe)[:, None] * vers
        p = base + np.r_[np.zeros((1, 3)), np.cumsum((t[1:] + t[:-1]) / 2, 0)] * L / (n - 1)
        k = np.arange(12) / 12 * 2 * np.pi
        e = r * (1 - u) ** .75 * (1 + .05 * np.sin(u * 60) * (u < .6)) + .0004
        v, f = balaye(p, np.stack([np.cos(k) * e[:, None], np.sin(k) * e[:, None]], -1), False, np.cross(axe, vers))
        q = np.repeat(u, 12)
        c = patine(v, col, 40, .16) * np.interp(q, [0, .12, .45, 1], [.45, .7, 1.05, 1.])[:, None]
        s.ajoute(nom, v, f, W, np.clip(c, 0, 1), mat)

    def fibule(s, x=.092, y=-.135, dz=-.062, col=C("c3c1b6"), r=1.):
        q = np.array([x * s.k, y, s.J("neck_01")[2] + dz])
        v, f = cylindre([(-.02, .027 * r), (0, .026 * r), (.012, .022 * r), (.018, .014 * r), (.02, .001)], 20)
        s.ajoute("fibule", np.c_[v[:, 0], -v[:, 2], v[:, 1]] + q, f, "spine_03", col, "acier")

    def capuche(s, col, ouverture=.92):
        """Capuche relevee : une coque qui suit le crane, ouverte en ovale sur le visage, rentree dans les plis du cou."""
        som, n, m = s.som, 56, 30
        w = np.linspace(0, 1, m)                               # du sommet vers le cou
        a = np.linspace(-1, 1, n)                              # tour, 0 = derriere
        c = np.array([0, som[1] + .012, s.ze])
        k = [0, .08, .2, .35, .5, .65, .8, 1]
        R, Z = np.interp(w, k, [.004, .062, .102, .126, .133, .127, .112, .104]) * s.tete_k, np.interp(w, k, [.158, .154, .124, .064, -.004, -.066, -.118, -.160]) * s.tete_k
        R, Z = (np.convolve(np.r_[x[:1], x[:1], x, x[-1:], x[-1:]], np.ones(5) / 5, "valid") for x in (R, Z))
        R[0] = .001
        O = ouverture * doux(.14, .34, w) * (1 - .62 * doux(.55, .95, w))        # demi-angle ouvert devant
        A, W_ = np.meshgrid(a, w, indexing="ij")
        T = A * (np.pi - O[None])
        bord = doux(.80, 1, np.abs(A)) * doux(.10, .22, W_)
        r = R[None] * (1 + .03 * np.sin(T * 5 + W_ * 6) * W_ + .05 * bord)
        y = np.cos(T) * r * 1.08 - (.034 * bord + .030 * np.exp(-((W_ - .2) / .12) ** 2) * doux(.6, 1, np.abs(A))) * s.tete_k
        pointe = np.exp(-((W_ - .16) / .12) ** 2) * np.exp(-(T / 1.1) ** 2)
        v = np.stack([np.sin(T) * r, y + .030 * pointe, Z[None] - .004 * np.sin(T * 4) * W_], -1).reshape(-1, 3) + c
        v += (.003 * bruit(v * 26, 2) * doux(.10, .35, W_.ravel()))[:, None]
        X, f = epais(v, grille(n, m), .009)
        t, q = np.r_[W_.ravel(), W_.ravel()], np.r_[np.abs(A).ravel(), np.abs(A).ravel()]
        k = doux(.62, 1., t)[:, None]
        cl = patine(X, col, 12, .2)
        cl[len(v):] *= .5
        cl[(q > .95) & (t > .15)] *= .8
        s.ajoute("capuche", X, f, s.os_seul("head", len(X)) * (1 - k) + s.os_seul({"spine_03": .5, "neck_01": .5}, len(X)) * k, cl, "tissu")

    def devant(s, x, h, d=0.):
        """Un point pose sur la poitrine : x, hauteur (du corps de reference), distance a la peau."""
        if not hasattr(s, "_devant"):
            q = s.VT[(s.NT[:, 1] < -.15) & (s.estbras < .35)]
            s._devant = cKDTree(q[:, [0, 2]]), q[:, 1]
        z = s.z(h)
        l, i = s._devant[0].query(np.stack([x, z], -1), k=8)
        p = 1 / (l + .004)
        return np.stack([x, (s._devant[1][i] * p).sum(-1) / p.sum(-1) - d, z], -1)

    def col_montant(s, col, dedans=None, haut=.105, ouverture=.80, evase=.55, mat="cuir", bord=None):
        """Grand col dresse, ouvert devant : ses pointes s'ecartent du visage."""
        base, n, m = s.J("neck_01"), 48, 12
        A, w = np.meshgrid(np.linspace(-1, 1, n) * (np.pi - ouverture), np.linspace(0, 1, m), indexing="ij")
        av = doux(1.0, np.pi - ouverture, np.abs(A))                             # 1 = les pointes, devant
        r = (.092 + haut * evase * w ** 1.4 * (.45 + .55 * av)) * s.k ** .5
        z = w * haut * (1. + .12 * av) - .020 - .070 * av * (1 - .35 * w)
        v = np.stack([np.sin(A) * r * 1.04, np.cos(A) * r * 1.06 + .008 - .012 * av, z], -1).reshape(-1, 3) + base
        X, f = epais(v, grille(n, m), .008)
        cl = patine(X, col, 14, .15)
        if dedans is not None:
            cl[len(v):] = patine(X[len(v):], dedans, 14, .15)
        if bord is not None:
            t, q = np.r_[w.ravel(), w.ravel()], np.abs(np.r_[A.ravel(), A.ravel()])
            cl[(t > .90) | (q > (np.pi - ouverture) * .955)] = bord
        s.ajoute("col", X, f, {"spine_03": .7, "neck_01": .3}, cl, mat)

    # --- tete

    def crane(s):
        """La tete nue et ses reperes : yeux, nez, bouche, menton, sommet. Rend (sommets+poids, faces, taille du visage)."""
        v0, W0, G, ix = s.v0, s.W0, s.G, s.ix
        fb = G["body"]
        m = (W0[:, ix["head"]] + W0[:, ix["neck_01"]]) > .35
        X, f, _ = serre(np.c_[v0, W0], fb[m[fb].all(1)])
        X, f = subdivise(X, f, 1)
        s._crane = X, f
        X, f = subdivise(X, f, 1)
        v, n = X[:, :3], normales(X[:, :3], f)
        oeil = np.array([v0[np.unique(G[f"helper-{c}-eye"])].mean(0) for c in "rl"])
        ze = oeil[0, 2]
        g = (oeil[1, 0] - oeil[0, 0]) / .068                    # taille du visage par rapport au Guerrier
        zb = v0[np.unique(G["helper-upper-teeth"])][:, 2].min()
        mil = abs(v[:, 0]) < .006 * g
        nez = v[mil & (v[:, 2] < ze) & (v[:, 2] > zb)]
        nez = nez[nez[:, 1].argmin()]
        bouche = v[mil & (abs(v[:, 2] - zb) < .006 * g) & (v[:, 1] < oeil[0, 1])]
        bouche = bouche[bouche[:, 1].argmin()]
        cou = v[mil & (v[:, 1] < oeil[0, 1] + .01) & (v[:, 2] < zb)]
        menton = cou[(cou[:, 2] + cou[:, 1] * 1.2).argmin()]
        s.som, s.ze, s.oeil, s.menton, s.bouche, s.nez = v[v[:, 2].argmax()], ze, oeil, menton, bouche, nez
        s.tete_k = (s.som[2] - ze) / .125
        return X, f, g

    def visage(s, image, reperes, cote=-1):
        """Un visage peint, plaque sur la tete repere par repere (x, hauteur depuis les yeux, en centiemes de tete ; pixel).
        Rend une fonction : sommets, normales -> couleurs, force (0 = hors du visage)."""
        from scipy.interpolate import RBFInterpolator
        x = Image.open(D / image).convert("RGBA")
        im = np.asarray(x)[..., :3].astype(float) / 255
        q, g, cy = s._crane[0][:, :3], s.tete_k, s.som[1] + .012
        n = normales(q, s._crane[1])
        av = q[n[:, 1] < -.05]
        R = np.array(reperes, float)
        P = np.c_[R[:, 0] * g / 100, s.ze + R[:, 1] * g / 100]
        d, i = cKDTree(av[:, [0, 2]]).query(P, k=6)
        y = np.array([av[k][av[k][:, 1] < av[k][:, 1].min() + .02 * g][:, 1].mean() for k in i])
        plan = lambda x, y, z: np.c_[np.arctan2(np.abs(x), -(y - cy)) * .12 * g, z]
        f = RBFInterpolator(plan(P[:, 0], y, P[:, 1]), R[:, 2:], kernel="thin_plate_spline", smoothing=1e-7)
        loin = R[:, 1].min() * g / 100, R[:, 1].max() * g / 100
        bout = plan(P[:, 0], y, P[:, 1])[:, 0].max()

        def peint(v, n):
            c, w = np.zeros((len(v), 3)), np.zeros(len(v))
            a = plan(*v.T)
            h = v[:, 2] - s.ze
            ok = (n[:, 1] < .35) & (h > loin[0] - .02 * g) & (h < loin[1] + .01 * g) & (a[:, 0] < bout * 1.02) & (v[:, 1] < cy)
            xy = f(a[ok])
            X, Y = np.clip(xy[:, 0], 0, im.shape[1] - 2), np.clip(xy[:, 1], 0, im.shape[0] - 2)
            i, j = X.astype(int), Y.astype(int)
            p, q = (X - i)[:, None], (Y - j)[:, None]
            c[ok] = ((im[j, i] * (1 - p) + im[j, i + 1] * p) * (1 - q) + (im[j + 1, i] * (1 - p) + im[j + 1, i + 1] * p) * q) ** 2.2
            w[ok] = (doux(.35, -.10, n[:, 1]) * doux(loin[0] - .02 * g, loin[0], h) * doux(loin[1] + .01 * g, loin[1] - .02 * g, h) * doux(bout * 1.02, bout * .86, a[:, 0]))[ok]
            return c, w
        return peint

    def tete(s, image, points, peau_, cote=-1, visage_k=1.15, sans_barbe=0.):
        """Le visage de la peinture, projete sur le vrai visage.
        points : oeil a gauche de l'image, oeil a droite, bout du nez, bouche, menton, oreille visible, en pixels de l'image."""
        v0, W0, G = s.v0, s.W0, s.G
        im = np.asarray(Image.open(D / image).convert("RGB")).astype(float) / 255
        X, f, g = s.crane()
        v, n = X[:, :3], normales(X[:, :3], f)
        oeil, ze, nez, bouche, menton = s.oeil, s.ze, s.nez, s.bouche, s.menton
        ore = v[(v[:, 0] * cote > 0) & (abs(v[:, 2] - ze) < .05 * g)]
        ore = ore[(ore[:, 0] * cote).argmax()]
        M3 = np.array([oeil[0] + [0, -.012, 0], oeil[1] + [0, -.012, 0], nez, bouche, menton, ore])
        A = np.c_[M3, np.ones(6)]
        poids_ = np.array([3, 3, 2, 2, 1, 1.])[:, None]
        proj = np.linalg.lstsq(np.r_[A * poids_, [[0, .0, .0, 0]]], np.r_[np.array(points, float) * poids_, [[0, 0]]], rcond=None)[0]

        def peint(q):
            xy = np.c_[q, np.ones(len(q))] @ proj
            x, y = np.clip(xy[:, 0], 0, im.shape[1] - 2), np.clip(xy[:, 1], 0, im.shape[0] - 2)
            i, j = x.astype(int), y.astype(int)
            a, b = (x - i)[:, None], (y - j)[:, None]
            return ((im[j, i] * (1 - a) + im[j, i + 1] * a) * (1 - b) + (im[j + 1, i] * (1 - a) + im[j + 1, i + 1] * a) * b) ** 2.2
        # la moitie du visage la mieux visible sert pour les deux cotes
        q, m = v.copy(), n.copy()
        m[:, 0] = np.where(v[:, 0] * cote < 0, -m[:, 0], m[:, 0])
        q[:, 0] = cote * np.abs(q[:, 0])
        face = doux(.05, .5, -m[:, 1] * .75 + cote * m[:, 0] * .45) * doux(menton[2] - .012, menton[2] + .004, v[:, 2])
        face = face * doux(s.som[2] - .055 * g, s.som[2] - .075 * g, v[:, 2])
        col = peau_ * np.where(v[:, 2] < menton[2], .72, .92)[:, None] * (1 - face[:, None]) + peint(q) * visage_k * face[:, None]
        s.ajoute("tete", v, f, X[:, 3:], col, "peau")
        print(s.nom, "visage : ecart", np.abs(A @ proj - points).max().round(1), "pixels")
        s.yeux()

    COURTS = (.66, .62, .46, -.05, -.12, .30, .05, -.75, -.95)

    def cheveux(s, col, ligne=COURTS, volume=1., nuque=0., arriere=False, cotes=0., degage=True, mat="cheveux"):
        """La calotte du crane, tiree en meches. ligne = bas des cheveux, du front a la nuque."""
        X1, f1 = s._crane
        q, som, ze = X1[:, :3], s.som, s.ze
        g = s.tete_k
        cy, H = som[1] + .012, som[2] - ze
        th = np.abs(np.arctan2(q[:, 0], -(q[:, 1] - cy)))
        lim = np.interp(th, [0, .5, .95, 1.25, 1.5, 1.75, 2.0, 2.5, 3.2], ligne) * H + ze
        large = np.abs(q[:, 0][q[:, 2] > ze + .06 * g]).max() * 1.02
        m = q[:, 2] > lim + .012 * bruit(q * 60, 2)
        if degage:
            m &= ~((np.abs(q[:, 0]) > large) & (q[:, 2] < ze + .03 * g))
        X, f, _ = serre(X1, f1[m[f1].all(1)])
        X, f = subdivise(X, f, 2)
        q = X[:, :3]
        n = normales(lisse(q, f, 8), f)
        th = np.arctan2(q[:, 0], -(q[:, 1] - cy))
        hz = (q[:, 2] - ze) / H
        lo = doux(0, .03, cKDTree(q[np.unique(bords(f))]).query(q)[0])
        dessus, avant, dos = doux(.45, 1., hz), doux(-.02, -.10, (q[:, 1] - som[1]) / g), doux(1.5, 2.3, np.abs(th))
        fil = q[:, 0] * 60 / g * dessus + th * 11 * (1 - dessus) + q[:, 1] * (4 if arriere else 22) / g * dessus
        if arriere:                     # peignes en arriere : tout converge vers la nuque
            c = q - [0, som[1] + .015, ze + .010 * g]
            fil = np.arctan2(np.abs(c[:, 0]), c[:, 1] * .50 + c[:, 2] * .87) * 8.5
        meche = np.abs((fil + (.5 if arriere else 1.3) * bruit(q * [30, 14, 14] / g, 2)) % 1 - .5) * 2
        e = (.006 + .020 * dessus + .016 * avant * dessus + .004 * (1 - dessus)) * (.35 + .65 * lo) * volume + .011 * (meche - .5) * lo * volume ** .5
        o = q + n * (e * g)[:, None]
        if arriere:
            o += np.array([0, .012, .010]) * (dessus * lo)[:, None] * g
        else:
            o += np.array([-.010, -.012, .006]) * (avant * dessus * lo)[:, None] * g
        bas = doux(.15, -.9, hz)
        o[:, 2] -= nuque * bas * dos * (.75 + .5 * meche)
        o += n * [1, 1, 0] * ((nuque * .28 * dos + cotes * (1 - dos)) * bas * (.6 + .6 * meche))[:, None]
        k = (bas * dos * min(1, nuque / .12))[:, None]
        W = X[:, 3:] * (1 - .5 * k) + s.os_seul({"neck_01": .5, "spine_03": .5}, len(o)) * .5 * k
        s.ajoute("cheveux", o, f, W, col * (.55 + .75 * meche + .18 * bruit(q * 40, 2))[:, None], mat)

    def meches(s, liste, col, r=.027, nom="meches"):
        """Des meches libres : (angle autour du crane, 0 = devant ; hauteur, 0 = yeux, 1 = sommet ; longueur ; decalage ; ecart)."""
        q = s._crane[0][:, :3]
        g, H, cy = s.tete_k, s.som[2] - s.ze, s.som[1] + .012
        th, hz = np.arctan2(q[:, 0], -(q[:, 1] - cy)), (q[:, 2] - s.ze) / H
        vf, cl = [], []
        for i, (a, h, L, dec, ecart) in enumerate(liste):
            j = np.argmin(((th - a + np.pi) % (2 * np.pi) - np.pi) ** 2 + (hz - h) ** 2)
            d = U(np.array([np.sin(a), -np.cos(a), 0]))
            c = np.array([np.cos(a), np.sin(a), 0])
            u = np.linspace(0, 1, 12)[:, None]
            p = q[j] + d * (.006 + (.012 + ecart) * np.sin(u * 2.4)) * g + c * dec * u ** 1.5 * g + np.array([0, 0, 1.]) * (.012 * np.sin(u * np.pi) - L * u ** 1.25) * g
            e = r * g * np.sin(np.pi * np.clip(.25 + .75 * u[:, 0], 0, 1)) ** .7 + .0008
            k = np.arange(8) / 8 * 2 * np.pi
            v, f = balaye(p, np.stack([np.cos(k) * e[:, None], np.sin(k) * e[:, None] * .26], -1), False, d)
            vf.append((v, f))
            cl.append(col * (.75 + .5 * np.tile(np.abs(np.sin(k)), 12) + .2 * np.sin(i * 7.))[:, None])
        v, f = ensemble(*vf)
        s.ajoute(nom, v, f, "head", np.concatenate(cl), "cheveux")

    def barbe(s, col, longueur=.02, volume=.014, haut=-.35, joues=1.5, W=None):
        """Barbe fournie : la peau du bas du visage gonflee en meches et tiree vers le bas."""
        X1, f1 = s._crane
        q, g = X1[:, :3], s.tete_k
        b, ze, cy = s.bouche, s.ze, s.som[1] + .012
        th = np.abs(np.arctan2(q[:, 0], -(q[:, 1] - cy)))
        H = ze - b[2]
        lim = b[2] + H * np.interp(th, [0, .25, .5, .8, 1.15, joues], [.34, .30, .02, .12, .70, 1.1])
        levres = (np.abs(q[:, 0]) / (.030 * g)) ** 2 + ((q[:, 2] - b[2] - .000 * g) / (.0085 * g)) ** 2 < 1
        m = (q[:, 2] < lim) & (q[:, 2] > s.menton[2] - .022 * g) & (th < joues) & ~levres
        X, f, _ = serre(X1, f1[m[f1].all(1)])
        X, f = subdivise(X, f, 2)
        q = X[:, :3]
        n = normales(lisse(q, f, 6), f)
        lo = doux(0, .016 * g, cKDTree(q[np.unique(bords(f))]).query(q)[0])
        th = np.arctan2(q[:, 0], -(q[:, 1] - cy))
        meche = np.abs((th * 7 + 1.2 * bruit(q * [26, 26, 12] / g, 2)) % 1 - .5) * 2
        bas = doux(b[2] + .01 * g, s.menton[2], q[:, 2]) * np.exp(-(th / .85) ** 2)
        o = q + n * ((volume * (.35 + .65 * lo) * (.5 + .7 * bas) + .008 * (meche - .5) * lo) * g)[:, None]
        o[:, 2] -= longueur * bas * (.75 + .4 * meche)
        o[:, 1] -= longueur * .22 * bas
        s.ajoute("barbe", o, f, X[:, 3:], col * (.55 + .75 * meche + .18 * bruit(q * 40, 2))[:, None], "cheveux")

    def moustache(s, col, L=.075, r=.013):
        """Deux touffes qui partent sous le nez et retombent de chaque cote de la bouche."""
        g, b, z = s.tete_k, s.bouche, s.nez
        o = np.array([0, b[1] - .004 * g, b[2] + (z[2] - b[2]) * .52])
        vf, cl = [], []
        for c in (1, -1):
            for i, (dx, dz) in enumerate(((1., 1.), (.82, .72), (.62, 1.25))):
                u = np.linspace(0, 1, 14)[:, None]
                p = o + np.c_[c * (.003 + dx * L * .62 * u ** .8), -.010 * np.sin(u * np.pi) + .050 * u ** 2 - .004 * i, .006 * np.sin(u * 3) - dz * L * u ** 1.9] * g
                e = r * g * np.sin(np.pi * np.clip(.22 + .78 * u[:, 0], 0, 1)) ** .8 + .0008
                k = np.arange(8) / 8 * 2 * np.pi
                v, f = balaye(p, np.stack([np.cos(k) * e[:, None], np.sin(k) * e[:, None]], -1), False, [0, -1., 0])
                vf.append((v, f))
                cl.append(col * (.7 + .55 * np.tile(np.abs(np.sin(k)), 14))[:, None])
        v, f = ensemble(*vf)
        s.ajoute("moustache", v, f, "head", np.concatenate(cl), "cheveux")

    def hache(s, L=.62, col=FER, bord=None, manche=C("4d3324"), taille=1.):
        """Hache de guerre : un grand tranchant en croissant, une pointe derriere."""
        s.tenue = t = s.poing("r", penche=.10)
        haut = L * .72
        v, f = s.tige(t, np.linspace(-L * .32, haut, 26), [s.rond(.0165 + .0018 * (k % 2) * (k < 12)) for k in range(26)])
        s.ajoute("manche", v, f, "hand_r", patine(v, manche, 40, .3), "bois")
        z = haut - .075 * taille
        nu, nv = 14, 21
        u, w = np.meshgrid(np.linspace(0, 1, nu), np.linspace(-1, 1, nv), indexing="ij")
        x = (.012 + .165 * u - .030 * u * w ** 2) * taille                      # du manche vers le tranchant
        h = z + w * np.interp(u, [0, .25, .6, 1], [.034, .040, .078, .135]) * taille - .022 * u ** 2 * taille
        e = np.interp(u, [0, .75, .90, 1], [.017, .010, .007, .0008]) * taille
        o, a, l, p = t
        face = lambda g: (o + a * h[..., None] + l * x[..., None] + p * (g * e)[..., None]).reshape(-1, 3)
        F = grille(nu, nv)
        v = np.r_[face(1), face(-1)]
        N = nu * nv
        tour_ = np.r_[np.arange(nv), np.arange(1, nu) * nv + nv - 1, N - 2 - np.arange(nv - 1), np.arange(nu - 2, 0, -1) * nv]
        f = np.r_[F, F[:, ::-1] + N, np.c_[tour_, np.roll(tour_, -1), np.roll(tour_, -1) + N, tour_ + N]]
        cl = patine(v, col, 30, .12)
        uu, ww = np.r_[u.ravel(), u.ravel()], np.r_[w.ravel(), w.ravel()]
        cl[uu < .72] *= .62
        if bord is not None:
            cl[(uu < .72) & ((np.abs(uu - .66) < .05) | (np.abs(ww) > .86))] = bord
        s.ajoute("tranchant", v, f, "hand_r", cl, "acier")
        q = [s.tige((o + a * z, -l, a, p), [-.03 * taille, .02 * taille, .085 * taille], [np.array([[-j, -i], [j, -i], [j, i], [-j, i]]) for j, i in ((.040 * taille, .024 * taille), (.036 * taille, .022 * taille), (.002, .001))]),
            s.tige(t, [haut - .005, haut, haut + .045 * taille], [s.rond(x) for x in (.018, .022, .001)])]
        v, f = ensemble(*q)
        s.ajoute("douille", v, f, "hand_r", patine(v, bord if bord is not None else col, 30, .15), "acier")
        s.arme = ("manche", "tranchant", "douille")

    def tresse(s, nom, pts, r, col, W, bague=None, n=None):
        """Une natte le long de pts : des meches qui se croisent."""
        pts = np.asarray(pts, float)
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
        n = n or max(6, int(L[-1] / (r * .8)))
        vf, cl, pw = [], [], []
        for k in range(n):
            u = (k + .5) / n
            p = np.array([np.interp(u * L[-1], L, pts[:, i]) for i in range(3)])
            t = U(np.array([np.interp(min(u + .05, 1) * L[-1], L, pts[:, i]) - np.interp(max(u - .05, 0) * L[-1], L, pts[:, i]) for i in range(3)]))
            cote = U(np.cross(t, [0, -1., 0]))
            av = np.cross(cote, t)
            e = r * (1 - .35 * u) * (1.15 if k == n - 1 else 1)
            g = 1 if k % 2 else -1
            v, f = boule(np.zeros(3), (e * .78, e * .72, e * 1.25), 10, 8)
            a = g * .62
            v = np.c_[v[:, 0] * np.cos(a) + v[:, 2] * np.sin(a), v[:, 1], -v[:, 0] * np.sin(a) + v[:, 2] * np.cos(a)]
            v = p + (v[:, :1] + g * e * .34) * cote + v[:, 1:2] * av + v[:, 2:] * t
            vf.append((v, f))
            cl.append(patine(v, col * (.95 + .2 * (k % 2)), 60, .3))
        v, f = ensemble(*vf)
        s.ajoute(nom, v, f, W(v) if callable(W) else W, np.concatenate(cl), "cheveux")
        if bague is not None:
            u = .86
            p = np.array([np.interp(u * L[-1], L, pts[:, i]) for i in range(3)])
            v, f = cylindre([(-r * .7, r * .9), (-r * .7, r * 1.08), (r * .7, r * 1.08), (r * .7, r * .9)], 14)
            s.ajoute(nom + "_bague", v + p, f, W(v + p) if callable(W) else W, bague, "acier")

    # --- armes, tenues par les vraies mains

    def poing(s, c, avance=.93, creux=.030, penche=.24):
        """Le repere d'un objet tenu : centre de la paume, axe du manche, largeur, plat."""
        h, m, i, p = (s.J(n + c) for n in ("hand_", "middle_01_", "index_01_", "pinky_01_"))
        d = U(m - h)
        a = i - p
        a = U(a - d * (a @ d))
        n = np.cross(d, a)
        n *= np.sign(n @ (s.J("middle_03_" + c) - m))
        k = np.linalg.norm(m - h) / .1035
        o = h + (m - h) * avance + n * creux * k
        a = U(a * .97 + d * penche)
        l = U(d - a * (d @ a))
        return o, a, l, np.cross(a, l)

    def tige(s, tenue, ts, profils):
        """Balaye des profils le long du manche."""
        o, a, l, p = tenue
        k, nu = len(profils[0]), len(ts)
        v = np.concatenate([o + a * t + l * np.asarray(q)[:, :1] + p * np.asarray(q)[:, 1:] for t, q in zip(ts, profils)])
        i, j = np.meshgrid(np.arange(nu - 1), np.arange(k), indexing="ij")
        l_ = (j + 1) % k
        return v, np.stack([i * k + j, (i + 1) * k + j, (i + 1) * k + l_, i * k + l_], -1).reshape(-1, 4)

    @staticmethod
    def rond(r, k=12):
        t = np.arange(k) / k * 2 * np.pi
        return np.c_[np.cos(t), np.sin(t)] * r

    def epee(s, L=.84, l=.036, col=FER, manche=C("4a2f22")):
        s.tenue = t = s.poing("r")
        o, a, lar, _ = t
        u = np.linspace(0, 1, 30)
        w = l * (1 - .28 * u) * np.where(u > .86, np.sqrt(np.clip((1 - u) / .14, 0, 1)) * .96 + .02, 1)
        sec = lambda w, e: np.array([[-w, 0], [-w * .45, e], [-w * .16, e * .55], [w * .16, e * .55], [w * .45, e], [w, 0], [w * .45, -e], [w * .16, -e * .55], [-w * .16, -e * .55], [-w * .45, -e]])
        v, f = s.tige(t, .075 + u * L, [sec(x, .0045) for x in w])
        s.ajoute("lame", v, f, "hand_r", col, "acier")
        v, f = s.tige(t, np.linspace(-.075, .065, 16), [s.rond(.0145 + .002 * (k % 2)) for k in range(16)])
        s.ajoute("poignee", v, f, "hand_r", manche, "cuir")
        gx = np.linspace(-.115, .115, 17)
        v, f = balaye(o + a * .070 + lar * gx[:, None] + a * (.14 * gx ** 2)[:, None], np.array([s.rond(.0105 + .005 * abs(x) / .115 + .006 * (abs(x) < .02), 8) for x in gx]), False, a)
        s.ajoute("garde", v, f, "hand_r", C("a8abad"), "acier")
        v, f = s.tige(t, -.075 - np.linspace(0, .045, 8), [s.rond(.004 + .021 * np.sin(x * np.pi) ** .6) for x in np.linspace(.12, .98, 8)])
        s.ajoute("pommeau", v, f, "hand_r", C("b0b3b5"), "acier")
        s.arme = ("lame", "poignee", "garde", "pommeau")

    def ecu(s, bois=C("6d4b34"), jante=ACIER, rond=False):
        """Bouclier a planches cercle de fer : en pointe, ou rond."""
        h, cb = s.J("hand_l"), s.J("lowerarm_l")
        _, a, _, _ = s.poing("l", penche=0)
        d = U(s.J("middle_01_l") - h)
        n = np.cross(d, a)
        n *= np.sign(n @ (s.J("middle_03_l") - s.J("middle_01_l")))
        oe = h + (cb - h) * .18 - n * .075
        up = U(a * .96 + d * .10)
        nr = U(-n - up * (-n @ up))
        dx = np.cross(up, nr)
        dx *= np.sign(dx @ d)
        W = "hand_l"
        nu, nv = 33, 41
        if rond:
            T, V_ = np.meshgrid(np.linspace(0, 2 * np.pi, 49)[:-1], np.linspace(.02, 1, 16), indexing="ij")
            xx, yy = np.cos(T) * V_ * .27, np.sin(T) * V_ * .27
            R_, bombe, F = .27 * (1 - V_), .030 * (1 - V_ ** 2), grille(48, 16, True)
            larg = .034
        else:
            U_, V_ = np.meshgrid(np.linspace(-1, 1, nu), np.linspace(0, 1, nv), indexing="ij")
            yy = .30 - .66 * V_
            lg = .232 * np.where(V_ < .45, 1 + .03 * V_ / .45, 1.03 * np.sqrt(np.clip(1 - np.clip((V_ - .45) / .55, 0, 1) ** 2.1, 0, 1)))
            yy = yy + np.where(V_ < .06, -.028 * (np.abs(U_) * (1 - np.abs(U_))) * 4 + .018 * np.abs(U_) ** 3, 0) * (1 - V_ / .06)
            xx = U_ * lg
            bombe = -.055 * (xx / .23) ** 2 + .012
            R_ = np.minimum((1 - np.abs(U_)) * lg, np.minimum(V_ * .66, (1 - V_) * .66))
            F, larg = grille(nu, nv)[:, ::-1], .030
        cercle = R_ < larg
        pts = (oe + dx * xx[..., None] + up * yy[..., None] + nr * (bombe + .007 * cercle)[..., None]).reshape(-1, 3)
        n0 = normales(pts, F).mean(0)
        if n0 @ nr < 0:
            F = F[:, ::-1]
        X, f = epais(pts, F, .016)
        pl = np.floor((xx + .3) / .062)
        planche = bois * (1 + .16 * np.sin(pl * 37.7) + .10 * np.sin(yy * 46 + pl * 9 + 3 * np.sin(yy * 9)) - .55 * (np.abs((xx + .3) / .062 - pl - .5) > .44))[..., None]
        cl = np.where(cercle[..., None], jante * (1 + .12 * bruit(pts * 20, 3).reshape(xx.shape))[..., None], planche).reshape(-1, 3)
        s.ajoute("ecu", X, f, W, np.r_[cl, cl * .85], "bois")
        v, f = cylindre([(0, .060), (.014, .058), (.030, .046), (.046, .028), (.052, .001)], 24)
        k = 1.25 if rond else 1.
        s.ajoute("umbo", oe + nr * (v[:, 2:] * k + (.028 if rond else 0)) + dx * v[:, :1] * k + up * v[:, 1:2] * k, f, W, jante, "acier")

    def javelot(s):
        """Dresse le long de z, la main au milieu ; place par les gestes."""
        v, f = cylindre([(-.80, .002), (-.79, .011), (-.10, .013), (-.09, .017), (.09, .017), (.10, .013), (.62, .012), (.63, .002)])
        s.ajoute("hampe", v, f, "hand_r", np.where((abs(v[:, 2]) < .095)[:, None], C("8a3230"), C("7a5636")), "bois")
        v, f = cylindre([(.60, .013), (.68, .015), (.70, .030), (.74, .032), (.90, .001)])
        v[:, 1] *= .45
        s.ajoute("fer", v, f, "hand_r", FER, "acier")
        s.jet = ("hampe", "fer")

    def arc(s, L=1.36, bois=C("6e4c33"), nom="arc"):
        """Arc droit dans le plan (y, z), poignee a l'origine, tir vers -y ; la corde se pose a part (voir archer.py)."""
        u = np.linspace(-1, 1, 41)
        x = np.abs(u)
        p = np.c_[np.zeros(41), -.035 + .20 * x ** 1.9 - .10 * doux(.82, 1, x), u * L / 2]
        r = .016 * (1 - .55 * x) + .004 * (x < .10)
        q = np.linspace(0, 2 * np.pi, 10, endpoint=False)
        v, f = balaye(p, np.stack([np.cos(q) * r[:, None], np.sin(q) * r[:, None] * 1.3], -1), False, [1., 0, 0])
        cl = np.where((np.repeat(x, 10) < .10)[:, None], C("4a3226"), patine(v, bois, 20, .2))
        s.ajoute(nom, v, f, "hand_l", cl, "bois")
        s.bouts_arc = p[0], p[-1]
        i, j = np.meshgrid(np.arange(4), np.arange(5), indexing="ij")
        l = (j + 1) % 5
        s.ajoute("corde", np.zeros((25, 3)), np.stack([i * 5 + j, i * 5 + l, (i + 1) * 5 + l, (i + 1) * 5 + j], -1).reshape(-1, 4), "hand_l", C("cfc4a8"), "bois")

    def fleche(s, nom="fleche"):
        """Fleche le long de -y, encoche a l'origine."""
        v, f = cylindre([(0, .001), (.004, .0065), (.70, .0065), (.70, .015), (.76, .001)], 8)
        a = [(v, f)]
        for k in range(3):
            t = k * 2 * np.pi / 3
            p = np.array([[.006, .02], [.034, .04], [.034, .13], [.006, .17]])
            e = np.array([np.cos(t), np.sin(t)])
            w = np.array([-e[1], e[0]]) * .0015
            v = np.array([[*(e * r + w * g), z] for g in (1, -1) for r, z in p])
            a.append((v, [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]))
        v, f = ensemble(*a)
        cl = np.where((np.arange(len(v)) >= 40)[:, None], C("d8d0bd"), np.where((v[:, 2] > .69)[:, None], FER, C("8a6a47")))
        s.ajoute(nom, np.c_[v[:, 0], -v[:, 2], v[:, 1]], f, "hand_r", cl, "bois")

    def carquois(s, col=CUIR, droite=True):
        g = -1 if droite else 1
        bas = np.array([-g * .10 * s.k, .20, s.z(.26)])
        haut = np.array([g * .20 * s.k, .20, s.z(.70)])
        t = U(haut - bas)
        cote = U(np.cross(t, [0, 1., 0]))
        av = np.cross(cote, t)
        L = np.linalg.norm(haut - bas)
        v, f = cylindre([(0, .001), (0, .044), (.05, .050), (L - .06, .058), (L - .05, .063), (L, .063), (L, .054), (L - .08, .050)], 18)
        pose = lambda v: bas + v[:, :1] * cote + v[:, 1:2] * av * .8 + v[:, 2:] * t
        cl = patine(v, col, 22, .2)
        cl[(v[:, 2] > L - .065) | (np.abs(v[:, 2] - .1) < .06)] *= .7
        s.ajoute("carquois", pose(v), f, "spine_03", cl, "cuir")
        a, r = [], np.random.RandomState(3)
        for k in range(9):
            q = r.uniform(-.032, .032, 2)
            h = L + r.uniform(.07, .14)
            v, f = cylindre([(L - .1, .005), (h, .005), (h, .001)], 6)
            a.append((v + [*q, 0], f))
            for m in range(2):
                e = np.array([np.cos(k + m * 1.57), np.sin(k + m * 1.57), 0]) * .021
                p = np.array([[*q, h - .01]]) + np.array([-e, e, e * 1. + [0, 0, -.075], -e + [0, 0, -.075]])
                n = np.cross(e, [0, 0, 1.]) / .021 * .002
                a.append((np.r_[p + n, p - n], [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]))
        v, f = ensemble(*a)
        s.ajoute("fleches", pose(v), f, "spine_03", patine(v, C("d9d0ba"), 30, .25), "bois")

    # --- vrai tissu (voir tissu.py) : la forme de depart, que la gravite et les gestes modelent ensuite

    def jupe(s, nom, col, h=TAILLE - .01, longueur=.395, evase=(.36, .42), nu=64, nv=13, mat="tissu", ouvert=0., ep=-.004, repete=1., **reglages):
        """Jupe, robe ou bas de manteau, cousu a la ceinture. ouvert = demi-angle laisse libre devant."""
        r = s.tour(120, h, (0, 0), ep)
        th = np.arange(nu) / nu * 2 * np.pi if not ouvert else np.linspace(ouvert, 2 * np.pi - ouvert, nu)
        r = np.stack([np.interp(th, np.arange(120) / 120 * 2 * np.pi, r[:, i], period=2 * np.pi) for i in range(2)], 1)
        t = np.linspace(0, 1, nv)
        L = longueur * (s.z(h) - s.z(-.746)) / (h + .746)
        p = np.stack([r[:, None, 0] * (1 + evase[0] * t), r[:, None, 1] * (1 + evase[1] * t) + .004 * t, np.broadcast_to(s.z(h) - L * t, (nu, nv))], -1).reshape(-1, 3)
        T, th = np.tile(t, nu), np.repeat(th, nv)
        uv = np.c_[th / (2 * np.pi), 1 - T] if mat.startswith("tex:") else np.c_[th / (2 * np.pi) * 1.25, T * longueur] * 5.2
        s.tissus.append(Tissu(nom, p, nu, nv, not ouvert, s.poids(p), col(p, T, (th + np.pi) % (2 * np.pi) - np.pi) if callable(col) else col, mat, uv, 2,
            ("bassin", "cuisse_l", "cuisse_r", "mollet_l", "mollet_r", *(("pied_l", "pied_r") if longueur > .6 else ())), **{"pli": 2e-3, "frein": 3., "vent": .4, "iters": 8, **reglages}))

    def pan(s, nom, c0, etoffe, demi=.60, longueur=.56, evase=(.32, .62), nu=13, nv=20, h=TAILLE - .005, ep=.012, dents=None, **reglages):
        """Un pan d'etoffe qui pend de la ceinture, centre sur l'angle c0 (0 = devant). dents = bas dechire : longueur de chaque fil."""
        r = s.tour(120, h, (0, 0), ep)
        th = c0 + np.linspace(-demi, demi, nu)
        q = np.stack([np.interp(th, np.arange(120) / 120 * 2 * np.pi, r[:, i], period=2 * np.pi) for i in range(2)], 1)
        t = np.linspace(0, 1, nv)
        L = longueur * (np.ones(nu) if dents is None else np.asarray(dents))[:, None]
        p = np.stack([q[:, None, 0] * (1 + evase[0] * t), q[:, None, 1] * (1 + evase[1] * t), r[0, 2] - L * t], -1).reshape(-1, 3)
        uv = np.c_[np.repeat(np.linspace(0, 1, nu), nv), 1 - (L * t / L.max()).ravel()]
        s.tissus.append(Tissu(nom, p, nu, nv, False, s.poids(p), np.ones(3), etoffe, uv, 2, ("bassin", "cuisse_l", "cuisse_r", "mollet_l", "mollet_r"),
            **{"pli": 3e-3, "frein": 2.6, "vent": .5, "iters": 12, **reglages}))

    def cape(s, col, longueur=1.10, large=.185, evase=.34, nu=30, nv=30, mat="tissu", nom="cape", recul=.012, **reglages):
        base, B = s.J("neck_01"), s.BUSTE
        zb = s.ref(B[:, 2])
        dos = lambda x: B[(abs(B[:, 0] - x) < .03) & (zb > .44) & (zb < .56)][:, 1].max()
        t = np.linspace(0, 1, nv)
        L = longueur * (base[2] - s.z(-.746)) / (.686 + .746)
        p = []
        for x in np.linspace(-1, 1, nu):
            y0, z0 = dos(x * .17 * s.k) + recul, base[2] - .045 - .035 * x ** 2
            p.append(np.c_[x * s.k * (large + evase * t ** .8), y0 + .10 * t + .020 * np.cos(x * 13) * np.minimum(1, t * 3), z0 - L * t * (1 + .035 * np.sin(x * 7) + .03 * np.sin(x * 17 + 1))])
        p = np.concatenate(p)
        T, X = np.tile(t, nu), np.repeat(np.linspace(-1, 1, nu), nv)
        c = patine(p, col, 7, .22) * (1.05 - .30 * doux(.5, 0, T))[:, None] if not callable(col) else col(p, T, X)
        s.tissus.append(Tissu(nom, p, nu, nv, False, s.os_seul("spine_03", len(p)), c, mat, np.c_[(X + 1) / 2, 1 - T], 1, None,
            **{"pli": 6e-3, "frein": 1., "vent": 1.3, "iters": 10, **reglages}))

    def mantelet(s, nom, col, longueur=.30, r0=.088, haut=-.005, nu=48, nv=10, mat="tissu", ouvert=0., **reglages):
        """Petite cape ronde sur les epaules, cousue autour du cou."""
        b = s.J("neck_01")
        th = np.arange(nu) / nu * 2 * np.pi if not ouvert else np.linspace(ouvert, 2 * np.pi - ouvert, nu)
        t = np.linspace(0, 1, nv)
        L = longueur * s.k
        A, T = np.meshgrid(th, t, indexing="ij")
        r = r0 * s.k + L * .82 * T
        p = np.stack([np.sin(A) * r * 1.12, -np.cos(A) * r * .92 + .005, haut - .055 * np.cos(A) * (1 - T) - L * .50 * T], -1).reshape(-1, 3) + b
        s.tissus.append(Tissu(nom, p, nu, nv, not ouvert, s.os_seul({"spine_03": .8, "neck_01": .2}, len(p)), col(p, T.ravel(), A.ravel()) if callable(col) else col, mat,
            np.c_[A.ravel() / (2 * np.pi), 1 - T.ravel()], 1, ("torse", "poitrine", "epaules", "bras_l", "bras_r", "avant_l", "avant_r"),
            **{"pli": 3e-3, "frein": 2.5, "vent": .6, "iters": 10, "gonfle": .026, "tient": .16, **reglages}))

    def capsules(s, M):
        """Le corps, vu par le tissu : des boudins (debut, fin, rayon, rayon)."""
        OS, k = s.OS, s.k
        p = lambda n, q=None: M[n][0] @ ((q if q is not None else OS[n][0]) - OS[n][0]) + M[n][1]
        g, j = s.ventre, s.jambe_k
        r = {"bassin": (p("thigh_l"), p("thigh_r"), .135 * g, .135 * g), "torse": (p("pelvis"), p("spine_03"), .182 * g, .178 * g)}
        e = OS["spine_03"][1]
        r["poitrine"] = (p("spine_03", e + [-.09 * k, -.02, 0]), p("spine_03", e + [.09 * k, -.02, 0]), .172 * g, .172 * g)
        a, z = OS["clavicle_l"][0], OS["upperarm_l"][0]
        r["epaules"] = (p("spine_03", z * [-1, 1, 1] + [0, .01, -.02]), p("spine_03", z + [0, .01, -.02]), .075 * k, .075 * k)
        o = OS["pelvis"][0]
        r["ceinture"] = (p("pelvis", o + [-.05 * k, .02, .10]), p("pelvis", o + [.05 * k, .02, .10]), .20 * g, .20 * g)
        for c in "lr":
            r["cuisse_" + c] = (p("thigh_" + c), p("calf_" + c), .145 * j, .100 * j)
            r["mollet_" + c] = (p("calf_" + c), p("foot_" + c), .112 * j, .09 * j)
            r["pied_" + c] = (p("foot_" + c) + [0, 0, .02], p("ball_" + c) + [0, 0, .03], .10 * j, .09 * j)
            r["bras_" + c] = (p("upperarm_" + c), p("lowerarm_" + c), .095 * k, .07 * k)
            r["avant_" + c] = (p("lowerarm_" + c), p("hand_" + c), .065 * k, .055 * k)
        return r

    def pret(s):
        """A appeler quand tout est habille : mesures dont le tissu a besoin."""
        m = (abs(s.zt - .30) < .02) & (s.estbras < .35)
        s.ventre = np.clip(np.ptp(s.VT[m][:, 1]) / PROFONDEUR, .8, 1.35)
        s.jambe_k = s.jambe
        s.bas = min(p.v[:, 2].min() for p in s.P if p.nom == "bottes")
        return s
