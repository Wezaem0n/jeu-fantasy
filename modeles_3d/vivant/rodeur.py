"""Le Rodeur d'Alexandre : barbe rousse, cape de feuillage, cuir cloute, arc long et carquois."""
from gestes import *
from archer import Archer
from roublard import dague

VERT, BRUN, ROUX = C("6d7a3e"), C("7d5138"), C("a4552a")
H = {"macrodetails/caucasian-male-young": 1, "macrodetails/universal-male-young-maxmuscle-averageweight": .8, "macrodetails/universal-male-young-averagemuscle-averageweight": .2,
    "torso/torso-scale-horiz-incr": .35, "macrodetails/proportions/male-young-maxmuscle-averageweight-idealproportions": .3, "chin/chin-width-incr": .3}


def feuillage(p, t=None, x=None, taches=True):
    """Vert mousse, tache de feuilles claires et rousses."""
    c = patine(p, VERT, 8, .25)
    if taches:
        a, b = bruit(p * 27 + 3, 2), bruit(p * 29 + 40, 2)
        c = c * (1 - .55 * doux(.22, .32, a))[:, None] + C("8b9247") * (.55 * doux(.22, .32, a))[:, None]
        c = c * (1 - .50 * doux(.34, .42, b))[:, None] + C("80602f") * (.50 * doux(.34, .42, b))[:, None]
    if t is not None:
        c = c * (1.05 - .25 * doux(.5, 0, t))[:, None]
    return c


def habille():
    a = Atelier("rodeur", H)
    a.haut("chemise", C("a89572"), manches=1.92, h=.012, plis=.010, ep=.006)
    a.mailles(.62)
    a.pantalon(C("6b5a40"), h=.015)
    a.bottes(C("6b4d38"), C("7a5a3e"))
    a.mains(C("d49a76"), "peau", .001)
    for c in "lr":
        a.avant_bras(c, C("704832"), "cuir", .011, .16)
    def gilet(v, u):
        c = patine(v, BRUN, 18, .2)
        th, z, x = np.arctan2(v[:, 0], -v[:, 1]), a.zt[u], np.abs(v[:, 0]) / a.k
        c[np.abs((th * 4.5 / np.pi) % 1 - .5) < .03] *= .5
        clou = (np.abs((th * 13 / np.pi) % 1 - .5) < .13) & (np.abs((z / .066) % 1 - .5) < .10)
        c[clou] = C("b39a6e")
        c[(v[:, 1] < 0) & (x < .009)] *= .35
        c[(v[:, 1] < 0) & (x < .042) & (x > .010) & (np.abs((z / .075) % 1 - .5) < .10) & (z > .27)] = C("3d2a20")
        return c
    a.haut("gilet", gilet, manches=0, h=.036, plis=.002, cou=.665, liss=5, ep=.010)
    a.carrure(.046)
    a.epaulieres(C("6d4631"), "cuir", 1.03, 2, bord=C("8a6444"))
    def basques(p, t, th):
        c = patine(p, BRUN * .85, 20, .2)
        q = (np.abs(((th * 9 / np.pi + t * 3) % 1) - .5) < .07) | (np.abs(((th * 9 / np.pi - t * 3) % 1) - .5) < .07)
        c[q] *= .55
        return np.where((t > .66)[:, None], patine(p, C("5d6b3a"), 14, .2), c)
    a.jupe("jupe", basques, longueur=.42, evase=(.34, .40), mat="tissu")
    a.ceinture("ceinture0", TAILLE + .012, (0, .0), .008, .022, boucle=C("b9b3a2"))
    a.ceinture("ceinture1", TAILLE - .03, (-.2, .1), .014, .016)
    a.bourse(68)
    a.baudrier(CUIR)
    a.baudrier(CUIR * .9, (-.03, 0, .38), (-.62, 0, .78), "baudrier2")
    a.tete("visage_rodeur.png", np.array([[42.5, 41], [56, 41], [51, 51.5], [48, 58.5], [48, 69], [23, 44]]) * 8, C("d49a76"), visage_k=1.12)
    a.cheveux(ROUX, (.74, .66, .50, .10, -.05, .26, -.02, -.85, -1.0), 1.2, nuque=.085, arriere=True)
    a.barbe(ROUX * .95, .050, .019)
    a.cape(feuillage, 1.12, .19, .36, recul=.02)
    a.mantelet("mantelet", lambda p, t, th: feuillage(p) * np.where(t > .90, .7, 1)[:, None], .30)
    a.echarpe(VERT * .85, ((.130, .118, .022, .034, .4), (.108, .102, .052, .026, 2.)), "col")
    a.fibule(0, -.150, -.055, C("b99a56"), 1.05)
    a.carquois(C("6f4934"))
    dague(a, .50, l=.024)
    a.arc(1.50)
    a.fleche()
    return a.pret()


class SesGestes(Archer):
    """L'arc long a la main gauche ; au contact, il degaine sa lame courte."""
    CAMPE = .1
    REPOS_EPEE = {}
    REPOS_BOUCLIER = {**DL}

    def garde(s, t):
        M = super().garde(t)
        M = melange(s.C1, M, s.C1.pose("Sword_Idle", 0), DR)
        e = M["upperarm_l"][1]
        return s.prise(M, "l", e + [.13, -.26, -.36], (.12, -.10, 1), (.15, -1, 0), (.8, .5, -.6))

    MARCHE_BRAS = {"clavicle_l": .6, "upperarm_l": .75, "lowerarm_l": .8, "hand_l": 1, **DR, **DL}

    def tenus(s, g, t, M):
        r = super().tenus(g, t, M)
        # la lame reste au fourreau hors du corps a corps
        if g not in ("attaque",) or not .02 < t < .78:
            r.update({n: None for n in s.a.arme})
        return r
