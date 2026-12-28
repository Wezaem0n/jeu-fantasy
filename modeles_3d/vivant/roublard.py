"""La Roublarde d'Alexandre : capuche verte, corset de cuir, dague en main et arc dans le dos."""
from gestes import *
from archer import Archer

VERT, CUIRN, CUIRB = C("47593b"), C("4a3a34"), C("5d4232")
H = {"macrodetails/caucasian-female-young": 1, "macrodetails/universal-female-young-averagemuscle-averageweight": 1,
    "macrodetails/proportions/female-young-averagemuscle-averageweight-idealproportions": .5}


def dague(a, L=.34, col=FER, courbe=.0, manche=C("4a2f22"), l=.021):
    """Une lame courte, droite ou courbe."""
    a.tenue = t = a.poing("r")
    o, ax, lar, p = t
    u = np.linspace(0, 1, 20)
    w = l * (1 + .25 * np.sin(u * np.pi * .8)) * np.where(u > .6, np.sqrt(np.clip((1 - u) / .4, 0, 1)) + .03, 1)
    v, f = a.tige(t, .062 + u * L, [np.array([[-x, 0], [0, .0042], [x, 0], [0, -.0042]]) + [courbe * q ** 2, 0] for x, q in zip(w, u)])
    a.ajoute("lame", v, f, "hand_r", col, "acier")
    v, f = a.tige(t, np.linspace(-.062, .055, 14), [a.rond(.0135 + .002 * (k % 2)) for k in range(14)])
    a.ajoute("poignee", v, f, "hand_r", manche, "cuir")
    v, f = ensemble(a.tige(t, [.052, .056, .068, .072], [np.c_[np.cos(q) * r * 2.6, np.sin(q) * r] for q in [np.arange(12) / 12 * 2 * np.pi] for r in (.006, .017, .017, .006)]),
        a.tige(t, [-.085, -.080, -.066, -.060], [a.rond(r) for r in (.003, .017, .017, .010)]))
    a.ajoute("garde", v, f, "hand_r", C("a39a86"), "acier")
    a.arme = ("lame", "poignee", "garde")


def habille():
    a = Atelier("roublard", H, tete=1.18, mains=1.10)
    a.haut("chemise", C("44583c"), manches=1.92, h=.011, plis=.007)
    a.pantalon(C("403c3b"), h=.010)
    a.bottes(C("56392d"), C("664632"), haut=-.345)
    a.mains(CUIRF)
    for c in "lr":
        a.avant_bras(c, CUIRB, "cuir", .010, .12)
    # le corset de cuir et ses basques
    def corset(v, u):
        c = patine(v, CUIRN, 20, .22)
        x = np.abs(v[:, 0]) / a.k
        th = np.arctan2(v[:, 0], -v[:, 1])
        c[np.abs((th * 5.5 / np.pi) % 1 - .5) < .035] *= .45                    # coutures
        c[(v[:, 1] < 0) & (x < .009)] *= .35
        lacet = (v[:, 1] < 0) & (x < .040) & (x > .010) & (np.abs((a.zt[u] / .042) % 1 - .5) < .14) & (a.zt[u] > .27)
        c[lacet] = C("9a8a6c")
        c[a.zt[u] > .625] *= .7
        return c
    a.haut("corset", corset, manches=0, h=.021, plis=.002, cou=.655, liss=5)
    a.carrure(.032)
    a.epaulieres(C("4b3930"), "cuir", .93, bord=C("6b5140"))
    a.jupe("jupe", lambda p, t, th: patine(p, CUIRN, 20, .2) * np.where((t > .86) | (np.abs((th * 4 / np.pi) % 1 - .5) > .46), .5, 1)[:, None], longueur=.20, evase=(.34, .38), nv=9, mat="cuir", tient=.03)
    a.ceinture("ceinture0", TAILLE + .012, (0, .0), .008, .021, boucle=C("b9b3a2"))
    a.ceinture("ceinture1", TAILLE - .03, (.24, .1), .014, .016)
    a.bourse(68, r=(.028, .042, .046))
    a.baudrier(CUIR)
    a.tete("visage_roublard.png", np.array([[28, 42], [45, 41.5], [35, 53.5], [37, 58.5], [40, 67.5], [62, 47]]) * 8, C("dda681"), cote=1)
    a.cheveux(C("3a2820"), (.60, .40, .10, -.45, -.75, -.9, -.9, -.95, -1.0), .35, cotes=.010, degage=False)
    a.capuche(VERT)
    a.echarpe(VERT * .92, ((.135, .118, .000, .032, .2), (.112, .104, .034, .026, 1.7)))
    def plis(v, u):
        c = patine(v, VERT, 12, .2)
        c[(a.zt[u] < .565) & (a.estbras[u] < .5)] *= .75
        return c
    b = np.maximum(a.bras["l"] * (a.wb["l"] > .3), a.bras["r"] * (a.wb["r"] > .3))
    th = np.arctan2(a.VT[:, 0], -a.VT[:, 1])
    a.haut("mantelet", plis, manches=.27, bas=.545, cou=.735, h=.050 - .012 * doux(.0, .3, b) + .008 * np.sin(th * 7 + a.VT[:, 2] * 30), plis=.012, liss=7, ep=.012, frequence=11)
    dague(a)
    a.arc(1.10)
    a.fleche()
    return a.pret()


class SesGestes(Archer):
    """Dague au contact ; pour tirer, elle prend l'arc qu'elle a dans le dos."""
    CAMPE = .45
    DOS = True
    REPOS_BOUCLIER = {}

    def attaque(s, t):
        return s.sur_place(s.serre(s.C2.pose("Sword_Regular_A", np.interp(t, [0, .08, .20, .27, .33, .45, .60, .85], [0, .05, .15, .22, .28, .36, .43, .43]))))
