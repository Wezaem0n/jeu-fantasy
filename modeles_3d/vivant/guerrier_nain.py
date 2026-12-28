"""Le Guerrier nain d'Alexandre : armure bleue bordee de bronze, col de fourrure, grande barbe tressee, hache et bouclier rond."""
from gestes import *

BLEU, BRONZE, POIL = C("3b5f7d"), C("94693f"), C("40332c")
H = {**HOMME, "macrodetails/universal-male-young-maxmuscle-averageweight": .55, "macrodetails/universal-male-young-maxmuscle-maxweight": .45, "macrodetails/universal-male-young-averagemuscle-averageweight": 0,
    "torso/torso-scale-horiz-incr": .3, "nose/nose-scale-horiz-incr": .8, "nose/nose-scale-vert-incr": .3, "chin/chin-width-incr": .5}


def trapu(v):
    """Un corps de nain : jambes courtes, tronc large, bras epais et a peine raccourcis."""
    x, y, z = v.T
    a = np.abs(x)
    X = np.interp(a, [0, .17, .60], [0, .204, .595])
    X = np.where(a > .6, .595 + (a - .6) * .9, X)
    Y = y * np.interp(a, [0, .20, .36], [1.18, 1.16, 1.02])
    k = np.array([-.82, -.70, .115, .69, .94])
    Z = np.interp(z, k, np.cumsum(np.r_[-.82, np.diff(k) * [1.05, .64, .85, .92]]))
    return np.c_[np.sign(x) * X, Y, Z]


def gravure(k, w, th):
    """L'entrelacs de la grande plaque : des losanges qui se croisent."""
    if k > 0:
        return np.zeros(len(w), bool)
    a, b = th / 1.5, (w - .42) * 3.4
    trait = lambda x, y, r: np.abs(np.abs(x) + np.abs(y) - r) < .06
    return (np.abs(b) < 1) & (np.abs(a) < .95) & (trait(a - .32, b * .55, .42) | trait(a + .32, b * .55, .42))


def habille():
    a = Atelier("guerrier_nain", H, tete=(1.10, 1.08, 1.40), mains=1.24, forme=trapu)
    a.mailles()
    a.pantalon(C("4a3b33"))
    a.bottes(C("4b3a30"), C("66503f"))
    a.genouilleres(BLEU)
    a.mains(CUIRF)
    for c in "lr":
        a.avant_bras(c, BLEU, "acier")
        a.coude(c, CUIRF)

    def plastron(v, u):
        c = patine(v, BLEU, 14, .16)
        x, h = np.abs(v[:, 0]) / a.k, a.zt[u]
        c[np.abs(x - .098 - .10 * (h - .4)) < .012] = BRONZE
        c[(h > .625) | (h < .245)] = BRONZE * .9
        c[(np.abs(h - .40) < .010)] = BRONZE
        rivet = (np.abs(x - .098 - .10 * (h - .4)) < .008) & (np.abs((h / .055) % 1 - .5) < .14)
        c[rivet] = C("c9a46a")
        r = (np.abs((v[:, 0] - .06) - (a.zt[u] - .52)) < .006) & (np.abs(h - .52) < .045) & (v[:, 1] < 0)       # une vieille entaille
        c[r] *= .4
        return c
    a.haut("plastron", plastron, manches=0, h=.040, mat="acier", plis=0, cou=.660, liss=10, ep=.010)
    a.carrure(.050)
    a.epaulieres(BLEU, "acier", 1.22, 2, bord=BRONZE, motif=gravure)
    a.jupe("jupe", lambda p, t, th: np.where((t > .84)[:, None], patine(p, BRONZE * .9, 14, .15), 1.), longueur=.45, evase=(.14, .18), nv=11, mat="mailles")
    a.ceinture("ceinture0", TAILLE + .005, (0, .0), .012, .036, col=C("5a3c2c"), boucle=C("c9a46a"))
    a.bourse(68)
    a.fourrure(C("85705a"))
    a.tete("visage_guerrier_nain.png", np.array([[112, 110], [165, 112], [148, 145], [143, 177], [143, 215], [45, 118]]) * 3, C("cf8f6b"), cote=-1, visage_k=1.05)
    a.cheveux(POIL, (.78, .74, .58, .16, .02, .30, .05, -.85, -1.0), 1.15, nuque=.05, arriere=True)
    a.barbe(POIL, .150, .042, joues=1.45)
    a.moustache(POIL * 1.1)
    m, g, n = a.menton, a.tete_k, a.J("neck_01")
    bague = C("77726a")
    def W(v):
        k = doux(m[2] - .34 * g, m[2] - .03 * g, v[:, 2])[:, None]
        return a.os_seul("head", len(v)) * k + a.os_seul("spine_03", len(v)) * (1 - k)
    poitrine = lambda x, h, d: a.devant(np.array(x), np.array(h), d)
    a.tresse("natte", [m + [0, -.045, -.05], m + [0, -.085, -.115], poitrine(0., .50, .125), poitrine(0., .40, .110), poitrine(0., .32, .105)], .040, POIL, W, bague)
    for c, l in ((1, "l"), (-1, "r")):
        a.tresse("natte_" + l, [m + [c * .060, -.010, .000], m + [c * .085, -.055, -.075], poitrine(c * .10, .52, .110), poitrine(c * .105, .44, .098)], .029, POIL * 1.05, W, bague)
        t = a.som + [c * .098 * g, -.035 * g, -.085 * g]
        a.tresse("tempe_" + l, [t, t + [c * .012, -.010, -.09 * g], t + [c * .030, -.040, -.18 * g], t + [c * .034, -.085, -.27 * g]], .019, POIL * 1.05, W, bague)
    a.hache(.66, FER, BRONZE, taille=1.12)
    a.ecu(BLEU * .9, BRONZE, rond=True)
    return a.pret()


class SesGestes(Gestes):
    """Il abat sa hache de haut en bas, et la lance au loin."""

    def attaque(s, t):
        u = np.interp(t, [0, .10, .18, .28, .42, .60, .85], [.56, .78, .90, 1.147, 1.23, 1.30, 1.50]) % .9667
        M = s.serre(s.C2.pose("TreeChopping_Loop", u))
        return s.tourne(melange(s.C1, M, s.R0, {"upperarm_l": .5, "lowerarm_l": .7, "hand_l": 1}), {"spine_01": (float(np.interp(t, [0, .16, .28, .5, .85], [0, -8, 14, 10, 0])), 0, 0)})

    def tenus(s, g, t, M):
        if g == "chute":
            return {n: s.au_sol(t, M) for n in s.a.arme}
        return {n: None for n in s.a.arme} if g == "tir" and t > LACHE else {}
