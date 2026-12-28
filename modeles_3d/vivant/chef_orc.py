"""Le chef orc, grand mechant de la horde : colosse vert, defenses, epauliere a cornes, peinture de guerre, hache enorme."""
from gestes import *
from matieres import broderie

VERT, ROUGE, OS_, NOIR = C("626a42"), C("83392f"), C("d6c8a4"), C("2b2523")
X = "expression/units/caucasian/"
H = {"macrodetails/caucasian-male-young": 1, "macrodetails/universal-male-young-maxmuscle-maxweight": .55, "macrodetails/universal-male-young-maxmuscle-averageweight": .45,
    "torso/torso-vshape-incr": .6, "torso/torso-muscle-dorsi-incr": .7, "torso/torso-muscle-pectoral-incr": .8,
    **{f"armslegs/{c}-{m}-muscle-incr": k for c in "lr" for m, k in (("upperarm", .8), ("upperarm-shoulder", .9), ("lowerarm", .9))},
    "neck/neck-scale-horiz-incr": 1, "neck/neck-scale-depth-incr": .8,
    "chin/chin-width-incr": 1, "chin/chin-prominent-incr": .5, "chin/chin-prognathism-incr": 1, "chin/chin-bones-incr": .8,
    "nose/nose-scale-horiz-incr": 1, "nose/nose-flaring-incr": 1, "nose/nose-width1-incr": 1, "nose/nose-width2-incr": .6, "nose/nose-point-up": .7, "nose/nose-scale-depth-decr": .5,
    "forehead/forehead-trans-backward": .8, "forehead/forehead-scale-vert-decr": .6, "eyebrows/eyebrows-trans-forward": 1, "eyebrows/eyebrows-angle-down": 1,
    X + "eyebrows-left-down": .9, X + "eyebrows-right-down": .9, X + "nose-left-elevation": .5, X + "nose-right-elevation": .5,
    "mouth/mouth-scale-horiz-incr": 1, "mouth/mouth-lowerlip-volume-incr": .8, "mouth/mouth-angles-down": .8, "cheek/l-cheek-bones-incr": 1, "cheek/r-cheek-bones-incr": 1,
    "ears/l-ear-shape-pointed": 1, "ears/r-ear-shape-pointed": 1, "ears/l-ear-scale-incr": 1, "ears/r-ear-scale-incr": 1, "ears/l-ear-wing-incr": .5, "ears/r-ear-wing-incr": .5,
    "head/head-square": .5}


def colosse(v):
    """Epaules immenses, cou de taureau, bras longs, jambes courtes."""
    x, y, z = v.T
    a = np.abs(x)
    X_ = np.interp(a, [0, .10, .207, .70], [0, .122, .262, .790])
    Y = y * np.interp(z, [-.2, .2, .5, .75], [1.04, 1.10, 1.20, 1.05]) * np.interp(a, [.20, .32], [1, 1.02])
    k = np.array([-.82, -.70, .115, .69, .80, .96])
    Z = np.interp(z, k, np.cumsum(np.r_[-.82, np.diff(k) * [1.1, .96, 1.10, .78, 1.0]]))
    return np.c_[np.sign(x) * X_, Y, Z] * 1.10


CORPS = dict(tete=(1.36, 1.34, 1.32), mains=1.24, forme=colosse)


def oreilles(a):
    """Etire les oreilles de l'homme en longues oreilles d'orc, pointues, couchees vers l'arriere."""
    for c, g in (("l", 1), ("r", -1)):
        i, d = cible(f"ears/{c}-ear-scale-incr")
        d = np.linalg.norm(d, axis=1)
        i = i[d > .35 * d.max()]
        q = a.v0[i]
        d = U(np.array([g * .80, .42, .42]))
        t = (q - q.mean(0)) @ d
        k = np.clip((t - np.quantile(t, .35)) / np.ptp(t), 0, 1)[:, None]
        axe = q[t > np.quantile(t, .9)].mean(0)
        a.v0[i] = q + d * k ** 1.2 * .110 + ((axe - q) - d * ((axe - q) @ d)[:, None]) * k * .55


# le visage peint du gobelin du jeu, etire sur cette tete : (x, hauteur, en centiemes de tete), pixel de la peinture
REPERES = ((-5.1, -.4, 121, 121), (-3.6, -.9, 135, 127), (-7.7, -.7, 109, 118), (0, -4.7, 163, 160), (-3.9, -5., 138, 150), (0, -1.2, 159, 127), (0, 1.5, 157, 113),
    (0, -8.9, 153, 177), (-5.5, -8.9, 114, 170), (0, -11.5, 145, 198), (0, -13.2, 143, 210), (-9.5, -11.5, 90, 182), (-9., 2.4, 98, 104), (-5.5, 1.8, 119, 104), (-3., 1., 143, 114),
    (0, 6, 150, 82), (0, 10.5, 137, 50), (-10., 4., 80, 96), (-8., -4., 101, 143), (-11., -5., 80, 140), (-9, 9, 88, 60))


def olive(c):
    """La peau bleue de la peinture devient vert olive : memes ombres et memes lumieres, les tons chauds restent."""
    L = c @ np.array([.30, .55, .15]) / .215
    chaud = np.clip((c[:, 0] - c[:, 2] * 1.05) / (c.max(1) + .01) * 2.2, 0, 1)[:, None]
    v = VERT * np.clip(L, .04, 1.9)[:, None] ** .92 * np.where(L[:, None] > 1, [1.02, 1., .90], [1., .96, .90])
    return v * (1 - .45 * chaud) + np.clip(c, 0, 1) * .45 * chaud


def peau_verte(a):
    """La peau peinte : muscles ombres, orbites sombres, levres, griffes, cicatrices et peinture de guerre."""
    g, peinture = a.tete_k, a.visage("visage_chef_orc.png", REPERES)
    bouts = cKDTree(np.array([a.OS[f"{d}_03_{c}"][1] for d in ("index", "middle", "ring", "pinky", "thumb") for c in "lr"]))

    def f(v, n, r):
        x, h = v[:, 0], a.ref(v[:, 2])
        c = patine(v, VERT, 9, .16)
        c = np.where((bruit(v * 5 + 3, 2) > .25)[:, None], c * [1.08, 1.0, .82], c)
        c *= (1 + .16 * np.clip(r, 0, 1))[:, None] * np.where(r < 0, 1 + .60 * r, 1)[:, None]
        ventre = np.exp(-(x / .16) ** 2) * doux(.15, -.35, n[:, 1]) * doux(.62, .45, h)
        c *= (1 + .16 * ventre)[:, None]
        tete = doux(a.menton[2] - .03 * g, a.menton[2] + .01 * g, v[:, 2])
        p, w = peinture(v, n)
        w = w[:, None]
        c = c * (1 - w) + olive(p) * w
        ore = (doux(.108, .150, np.abs(x) / g) * tete * .45)[:, None]
        c = c * (1 - ore) + C("8a5f42") * ore
        # peinture de guerre : un bandeau rouge sur les yeux, trois griffes sur le torse, des anneaux sur le bras
        us = bruit(v * 42, 3)
        trait = lambda d, l: doux(.0035, -.0035, np.abs(d) - l - .004 * us)
        bande = trait((v[:, 2] - a.ze) / g - .004, .021) * (tete > .5) * doux(.096, .088, np.abs(x) / g) * (n[:, 1] < .55) * (v[:, 1] < a.som[1] + .03)
        for k in (-1, 0, 1):
            t = (h - .53) / .10
            bande = np.maximum(bande, trait(x / a.k - .085 - .040 * k + .030 * t, .0105 * np.sqrt(np.clip(1 - t ** 2, 0, 1)) - .006 * (np.abs(t) >= 1)) * (np.abs(t) < 1.1) * (n[:, 1] < -.1) * (v[:, 1] < 0))
        e, co = a.J("upperarm_r"), a.J("lowerarm_r")
        b = le_long(v, e, co)
        bras = np.linalg.norm(v - (e + np.clip(b, 0, 1)[:, None] * (co - e)), axis=1) < .17
        bande = np.maximum(bande, bras * (x < 0) * np.maximum(trait((b - .54) * .3, .012), trait((b - .70) * .3, .006)))
        k = (bande * doux(-.50, -.36, us))[:, None] * .88
        c = c * (1 - k) + ROUGE * (np.clip(c.max(1) / VERT.max(), .25, 1.25) * (1 + .25 * us))[:, None] * k
        # cicatrices claires
        for p, q, l in (((-.15, .42), (-.03, .36), .004), ((-.13, .39), (-.02, .335), .0035), ((.020, .27), (.10, .33), .004)):
            p, q = np.array(p), np.array(q)
            w = np.c_[x / a.k, h] - p
            t = w @ (q - p) / ((q - p) @ (q - p))
            m = (np.abs(w @ np.array([-(q - p)[1], (q - p)[0]]) / np.linalg.norm(q - p)) < l) & (t > 0) & (t < 1) & (v[:, 1] < 0) & (n[:, 1] < 0)
            c[m] = C("a3a06a")
        t = (v[:, 2] - a.ze) / g
        m = (np.abs(x / g - .036 - .20 * t) < .0028) & (np.abs(t + .008) < .055) & (n[:, 1] < -.2) & (tete > .5)
        c[m] = C("b39a72")
        c[bouts.query(v)[0] < .021] = C("2f2a22")
        return np.clip(c, 0, 1)
    return f


def defenses(a):
    """Deux grandes defenses qui sortent de la machoire du bas ; celle de gauche est cerclee de fer."""
    g, b = a.tete_k, a.bouche
    for c, L in ((1, .078), (-1, .070)):
        o = np.array([c * .036 * g, b[1] + .012 * g, b[2] - .010 * g])
        a.corne(f"defense{c}", o, (c * .28, -.62, .55), (c * .1, .35, 1), L * g, .0135 * g, "head", C("ddd0a8"), .9)
    for c in (1, -1):
        o = np.array([c * .017 * g, b[1] + .006 * g, b[2] - .004 * g])
        a.corne(f"croc{c}", o, (c * .05, -.45, .9), (0, .2, 1), .022 * g, .006 * g, "head", C("d6c8a4"), .4)
    a.dents()
    a.suit_la_bouche(("defense1", "defense-1", "croc1", "croc-1", "dents_lower"), b + [0, 0, -.030 * g])


def grande_hache(a, L=1.02):
    """Une hache a deux mains : un croissant ebreche plus large que sa tete, un pic derriere."""
    a.tenue = t = a.poing("r", penche=.06, creux=.034)
    o, ax, l, p = t
    k = 1.10
    bas, haut = -.34 * k, .74 * k
    v, f = a.tige(t, np.linspace(bas, haut, 40), [a.rond(.0195 + .0022 * (i % 2) * ((i < 9) | (13 < i < 19))) for i in range(40)])
    q = np.repeat(np.arange(40), 12)
    cl = patine(v, C("4a3427"), 40, .3)
    cl[(q < 9) | ((q > 13) & (q < 19))] = patine(v, ROUGE * .55, 40, .3)[(q < 9) | ((q > 13) & (q < 19))]
    a.ajoute("manche", v, f, "hand_r", cl, "bois")
    z, T = haut - .17, 2.05
    nu, nv = 18, 45
    u, w = np.meshgrid(np.linspace(0, 1, nu), np.linspace(-1, 1, nv), indexing="ij")
    x = (.014 + .150 * u - .050 * u * w ** 2 + .018 * u * np.maximum(w, 0) ** 3) * T
    h = z + w * np.interp(u, [0, .22, .55, 1], [.038, .040, .085, .150]) * T - .018 * u ** 2 * T
    r = np.random.RandomState(4)
    for m in (-.72, -.30, .12, .52, .80):                                       # les ebrechures du tranchant
        x -= T * .016 * r.uniform(.6, 1.2) * np.exp(-((w - m) / .035) ** 2) * doux(.80, 1, u)
    e = np.interp(u, [0, .70, .86, 1], [.019, .012, .009, .0008]) * T * .8
    face = lambda s: (o + ax * h[..., None] + l * x[..., None] + p * (s * e)[..., None]).reshape(-1, 3)
    F, N = grille(nu, nv), nu * nv
    v = np.r_[face(1), face(-1)]
    b = np.r_[np.arange(nv), np.arange(1, nu) * nv + nv - 1, N - 2 - np.arange(nv - 1), np.arange(nu - 2, 0, -1) * nv]
    f = np.r_[F, F[:, ::-1] + N, np.c_[b, np.roll(b, -1), np.roll(b, -1) + N, b + N]]
    uu, ww = np.r_[u.ravel(), u.ravel()], np.r_[w.ravel(), w.ravel()]
    cl = patine(v, C("a9aba8"), 26, .20)
    corps_ = uu < .74 + .03 * bruit(v * 30, 2)
    cl[corps_] = patine(v, C("4b4a4c"), 22, .30)[corps_]
    rouille = (bruit(v * 16 + 7, 3) > .22) & corps_
    cl[rouille] = cl[rouille] * .5 + C("6b3d2a") * .5
    marque = (np.abs(np.abs(ww * .9) + np.abs(uu - .42) * 2.4 - .42) < .075) & (uu < .66)      # la marque du clan
    cl[marque] = ROUGE * 1.05
    a.ajoute("tranchant", v, f, "hand_r", cl, "acier")
    v, f = ensemble(a.tige(t, [z - .085, z - .075, z + .075, z + .085], [a.rond(i) for i in (.021, .031, .031, .021)]), a.tige(t, [haut - .01, haut, haut + .10], [a.rond(i) for i in (.021, .027, .001)]))
    a.ajoute("douille", v, f, "hand_r", patine(v, C("5b595a"), 30, .2), "acier")
    a.corne("pic", o + ax * z - l * .02, -l, -ax, .20, .030, "hand_r", C("77767a"), .75, mat="acier")
    a.arme = ("manche", "tranchant", "douille", "pic")
    a.bas_du_manche = bas


def banniere(d, L, H_):
    """Une vieille banniere rouge : crasse en bas, et la marque du clan, une gueule a deux defenses."""
    for y in range(H_):
        k = max(0, (y / H_ - .45) / .55) ** 1.6
        d.line((0, y, L, y), fill=tuple(int(a * (1 - k) + b * k) for a, b in zip((124, 52, 42), (58, 36, 28))))
    d.rectangle((0, 0, 14, H_), fill=(64, 40, 32))
    d.rectangle((L - 14, 0, L, H_), fill=(64, 40, 32))
    x, y, n = L / 2, H_ * .42, (30, 24, 22)
    d.polygon([(x - 170, y - 80), (x - 40, y - 125), (x + 40, y - 125), (x + 170, y - 80), (x + 100, y + 60), (x, y + 105), (x - 100, y + 60)], fill=n)
    for c in (1, -1):
        d.polygon([(x + c * 36, y - 50), (x + c * 122, y - 78), (x + c * 74, y - 14)], fill=(150, 70, 50))
        d.polygon([(x + c * 40, y + 34), (x + c * 100, y + 40), (x + c * 165, y - 110), (x + c * 80, y + 4)], fill=(188, 172, 134))


def crane_de_ceinture(a):
    """Un petit crane en guise de boucle : le trophee du chef."""
    q = a.tour(90, TAILLE + .010, (0, 0), .035)[0]
    v, f = boule(np.zeros(3), (.052, .046, .050), 80, 56)
    m, h = boule(np.array([0, -.012, -.048]), (.030, .030, .030), 24, 16, .8)
    v, f = ensemble((v, f), (m, h))
    c = patine(v, OS_, 40, .15)
    d = np.minimum(np.hypot((np.abs(v[:, 0]) - .021) / .014, (v[:, 2] + .006) / .015), np.hypot(v[:, 0] / .006, (v[:, 2] + .030) / .009))
    c[(d < 1) & (v[:, 1] < 0)] = C("241b17")
    c[(v[:, 2] < -.050) & (v[:, 1] < 0) & (np.abs((v[:, 0] / .011) % 1 - .5) > .40)] *= .35
    a.ajoute("crane_ceinture", v + q + [0, .004, 0], f, {"pelvis": .6, "spine_01": .4}, c, "bois")


def chignon(a):
    """Crane rase, une touffe noire tiree en queue haute, cerclee d'os."""
    g, s = a.tete_k, a.som
    a.cheveux(NOIR, (.86, .86, .90, .80, .62, .50, .42, .30, .22), .55, arriere=True)
    o = s + np.array([0, .075, -.012]) * g
    ax = U(np.array([0, .55, 1.]))
    v, f = cylindre([(-.024, .030), (-.024, .036), (.020, .033), (.020, .026)], 18)
    x = np.array([1., 0, 0])
    R = np.c_[x, np.cross(ax, x), ax]
    a.ajoute("bague_chignon", (v * g) @ R.T + o, f, "head", OS_, "bois")
    r = np.random.RandomState(8)
    t, k = r.uniform(0, 2 * np.pi, 90), np.sqrt(r.uniform(0, 1, 90))
    dirs = ax + (np.cos(t) * k)[:, None] * x * .50 + (np.sin(t) * k)[:, None] * R[:, 1] * .50
    a.touffes("queue", o + (np.cos(t) * k * .018 * g)[:, None] * x + (np.sin(t) * k * .018 * g)[:, None] * R[:, 1], dirs, .20 * g, NOIR * 1.5, "head", .011 * g, 9, .95)


def habille():
    a = Atelier("chef_orc", H, **CORPS)
    oreilles(a)
    a.crane()
    a.chair(a.ref(a.v0[:, 2]) > .10, peau_verte(a), cri=1.75)
    a.yeux(C("241a10"), C("e8b430"), .0042)
    defenses(a)
    chignon(a)
    a.pantalon(C("43362c"), h=.014)
    a.bottes(C("3f322a"), haut=-.40)
    a.pelage("fourrure_bottes", (np.abs(a.zt + .43) < .055), .085, C("6b5a48"), .012, .028, 1.3, .014)
    a.genouilleres(C("55545a"))
    for c in "lr":
        a.avant_bras(c, C("55545a") if c == "l" else C("4a3529"), "acier" if c == "l" else "cuir", .013, .22)
        i, j = a.J("lowerarm_" + c), a.J("hand_" + c)
        de = U(np.cross(j - i, [0, 0, 1.]) * (-1 if c == "l" else 1) + np.array([0, 0, .05]))
        if c == "l":
            for k in range(3):
                q = i + (j - i) * (.42 + .20 * k)
                l = a.VT[(a.wb[c] > .5) & (np.abs(a.av[c] - .42 - .2 * k) < .05)]
                a.corne(f"pointe{k}", q + de * (((l - q) @ de).max() - .004), de, i - j, .070, .016, "lowerarm_l", C("8d8c8e"), .35, mat="acier")
    a.carrure(.020)
    a.baudrier(C("4a3327"), (.03, 0, .38), (.70, 0, .72), "baudrier", .030, .008)
    a.baudrier(C("5a3d2c"), (-.03, 0, .38), (-.70, 0, .72), "baudrier2", .026, .012)
    a.ceinture("ceinture0", TAILLE + .010, (0, .0), .012, .052, col=C("4a3327"))
    a.ceinture("ceinture1", TAILLE - .005, (0, .0), .022, .016, col=C("6b4a34"))
    etoffe = broderie("banniere_orc", banniere, (512, 768))
    a.pan("pan_devant", 0, etoffe, .50, .62, dents=.86 + .14 * np.abs(np.sin(np.arange(13) * 1.9)), gonfle=.03, tient=.05)
    a.pan("pan_dos", np.pi, etoffe, .62, .60, dents=.84 + .16 * np.abs(np.sin(np.arange(13) * 2.3 + 1)), gonfle=.035, tient=.08)
    crane_de_ceinture(a)
    # la peau de loup sur les epaules, et l'epauliere a cornes
    h = a.zt
    dos = a.VT[:, 1] > a.J("spine_03")[1] - .02
    col_ = (h > .585) & (h < .75) & (a.estbras < .72) & ((np.abs(a.VT[:, 0]) > .075 * a.k) | dos)
    a.pelage("loup", col_ | (dos & (h > .47) & (a.estbras < .5)), .105, C("574c43"), .020 + .016 * dos, .0165, .70, .0125)
    a.epaulieres(ROUGE, "acier", 1.36, 3, bord=C("55545a"), cotes="l")
    for p in a.P:                                                               # la peinture s'ecaille, le fer apparait
        if p.nom.startswith("epaule"):
            m = (bruit(p.v * 60 + 3, 3) > .46) | (bruit(p.v * [150, 150, 26] + 9, 2) > .55)
            p.col[m] = C("77767a") * .9
    e, b = a.J("upperarm_l"), a.J("lowerarm_l")
    ax = U(b - e)
    de = U(np.array([.55, 0, 1.]) - ax * (np.array([.55, 0, 1.]) @ ax))
    fr = np.cross(ax, de)
    W = {"clavicle_l": .45, "upperarm_l": .4, "spine_03": .15}
    for k, (q, th, L, r) in enumerate(((-.02, .0, .27, .036), (.05, .85, .16, .028), (.05, -.85, .16, .028))):
        n = de * np.cos(th) + fr * np.sin(th)
        a.corne(f"corne{k}", e + ax * q * .33 + n * .175, n + ax * .55, np.array([0, 0, 1.]), L, r, W, OS_, 1.15)
    grande_hache(a)
    a.javelot()
    return a.pret()


class SesGestes(Gestes):
    """La hache posee sur l'epaule ; il l'abat a deux mains, et rugit quand il entre en scene."""

    @staticmethod
    def de_face(M):
        """Repere horizontal des epaules : milieu, et rotation (x = sa gauche, -y = devant lui)."""
        g, d = M["upperarm_l"][1], M["upperarm_r"][1]
        x = U((g - d) * [1, 1, 0])
        return (g + d) / 2, np.c_[x, np.cross([0, 0, 1.], x), [0, 0, 1.]]

    def epaule(s, M, leve=0.):
        """La main droite tient le manche devant l'epaule, le fer derriere lui."""
        _, R = s.de_face(M)
        return s.prise(M, "r", M["upperarm_r"][1] + R @ np.array([-.05, -.27, .035 + leve]), R @ np.array([-.16, .86, .50]), R @ np.array([0, -.4, 1.]), (-.9, .3, -.7))

    def repos(s, t):
        t = t % 2.5
        w = 2 * np.pi * t / 2.5
        M = melange(s.C1, s.C1.pose("Idle_Loop", t), s.C1.pose("Sword_Idle", t * 1.6667 / 2.5), {**{n: .75 for n in JAMBES}, **{n: .35 for n in TRONC}, "upperarm_l": .2, **DL, "hand_l": .6})
        M = s.tourne(M, {"spine_01": (4, 0, 0), "spine_02": (4 + 1.2 * np.sin(w), 0, 0), "neck_01": (-6, 0, 0), "head": (-14 - 1.5 * np.sin(w + .6), 0, 0), "upperarm_l": (0, -13 - 2 * np.sin(w), 0), "lowerarm_l": (-14, 0, 0)})
        return s.epaule(M, leve=.008 * np.sin(w))

    def marche(s, t):
        ph = t / .70 % 1
        w = 2 * np.pi * ph
        M = melange(s.C1, s.C1.pose("Walk_Loop", ph * 1.3333), s.C1.pose("Jog_Fwd_Loop", ph * .9333), .16)
        M = melange(s.C1, M, s.R0, {"hand_l": .7, "lowerarm_l": .35, **DR, **DL})
        M = s.tourne(M, {"spine_01": (6, 3 * np.sin(w), 0), "spine_02": (6, 3 * np.sin(w), 0), "neck_01": (-9, -3 * np.sin(w), 0), "head": (-17, -3 * np.sin(w), 0), "upperarm_l": (0, -15, 0)})
        return s.epaule(M, leve=.012 * np.sin(2 * w))

    def poing_ferme(s, M):
        """La main gauche se referme sur le manche."""
        return melange(s.C1, M, s.C2.pose("Idle_Shield_Loop", 0), DL)

    def fend(s, M, bras, fer, r=.60, cote=0.):
        """Les deux mains sur le manche. bras, fer : ou en sont les bras et la hache, en degres (0 = vers le ciel, 90 = devant)."""
        C0, R = s.de_face(M)
        arc = lambda a: np.array([0, -np.sin(np.radians(a)), np.cos(np.radians(a))])
        axe, tr = arc(fer) + [cote, 0, 0], arc(fer + 90)
        p = C0 + R @ (arc(bras) * r + [cote * .5, 0, .04])
        M = s.prise(s.poing_ferme(M), "r", p, R @ axe, R @ tr, (-.9, .3, -.4))
        return s.prise(M, "l", p - R @ U(axe) * .24, R @ axe, R @ tr, (.9, .3, -.4))

    def attaque(s, t):
        u = np.interp(t, [0, .10, .18, .28, .42, .60, .85], [.56, .78, .90, 1.147, 1.23, 1.30, 1.50]) % .9667
        M = melange(s.C1, s.R0, s.serre(s.C2.pose("TreeChopping_Loop", u)), {n: .9 for n in (*JAMBES, *TRONC, "neck_01", "head")})
        c = float(np.interp(t, [0, .17, .28, .45, .85], [0, -16, 16, 14, 0]))
        M = s.tourne(M, {"spine_01": (c * .6, 0, 0), "spine_02": (c * .6, 0, 0), "neck_01": (-c * .5, 0, 0), "head": (-c * .7, 0, 0)})
        f = lambda *v: float(np.interp(t, [0, .10, .17, .23, .28, .46, .85], v))
        return s.sur_place(s.fend(M, f(40, 5, -8, 60, 128, 130, 90), f(-40, -48, -62, 25, 112, 116, 40), f(.45, .52, .56, .60, .60, .58, .5), -.10), .5)

    def touche(s, t):
        k = float(np.interp(t, [0, .10, .4], [0, 1, 0]))
        M = melange(s.C1, s.R0, super().touche(t), {n: .75 for n in (*TRONC, "neck_01", "head", "upperarm_l", "lowerarm_l")})
        return s.epaule(s.tourne(M, {"spine_01": (-8 * k, 0, 0), "spine_02": (-6 * k, 0, -9 * k), "head": (-6 * k, 0, 8 * k)}), leve=-.04 * k)

    def tir(s, t):
        M = super().tir(t)
        return melange(s.C1, M, s.R0, {"upperarm_l": .55, "lowerarm_l": .6, "hand_l": .8})

    def entree(s, t):
        """Il se ramasse, se dresse d'un coup, leve sa hache et rugit, puis se met en garde."""
        f = lambda T, V: float(doux(0, 1, np.interp(t, T, V)))
        bas, haut, vise = f([0, .22, .34, .52], [.6, 1, 1, 0]), f([.32, .56], [0, 1]), f([1.42, 1.66], [0, 1])
        r = np.interp(t, [.5, .6, 1.3, 1.45], [0, 1, 1, 0]) * np.sin(t * 34) * 1.6
        B = s.repos(t)
        A = melange(s.C1, B, s.C1.pose("Crouch_Idle_Loop", 0), {n: .8 for n in JAMBES})
        A = s.tourne(A, {"spine_01": (14, 0, 0), "spine_02": (14, 0, 0), "head": (6, 0, 0)})
        A = s.fend(A, 118, 60, .42, .55)
        M = melange(s.C1, B, A, bas)
        k = haut * (1 - vise)
        M = s.tourne(M, {"spine_01": (-9 * k + 5 * vise, r, 10 * vise), "spine_02": (-9 * k + 4 * vise, 0, r + 8 * vise), "spine_03": (-8 * k, 0, 0), "neck_01": (-2 * k, 0, -8 * vise), "head": (6 * k, 0, r * 1.5 - 8 * vise)})
        eg, ed = M["upperarm_l"][1], M["upperarm_r"][1]
        N = s.prise(M, "r", ed + [-.34, -.10, .42], (-.30, .10, 1), (.55, -1, 0), (-1, .2, -.2))
        N = s.bras(N, "l", eg + [.44, -.26, -.12], (.7, .5, -.6))
        M = melange(s.C1, M, N, haut)
        C0, R = s.de_face(M)
        p, axe = C0 + R @ np.array([-.26, -.46, -.50]), R @ U(np.array([.66, -.10, .75]))
        V = s.prise(s.poing_ferme(M), "r", p, axe, R @ np.array([.75, 0, -.66]), (-.9, .4, -.3))
        V = s.prise(V, "l", p + axe * .40, axe, R @ np.array([-.75, 0, .66]), (.9, .4, -.5))
        return melange(s.C1, M, V, vise)

    FONDUS = {**Gestes.FONDUS, "attaque": (.13, .22), "tir": (.12, .42)}

    def cri(s, g, t):
        if g == "entree":
            return float(np.interp(t, [.40, .58, 1.35, 1.55, 1.9], [0, 1, 1, .3, .25])) * (1 + .06 * np.sin(t * 40))
        return float(np.interp(t, *{"attaque": ([.08, .22, .40, .62], [0, .75, .75, 0]), "touche": ([0, .08, .25, .4], [0, .4, .4, 0]), "chute": ([0, .15, .6, 1], [0, .6, .5, .25]),
            "tir": ([.08, .2, .35, .5], [0, .5, .5, 0])}.get(g, ([0, 1], [0, 0]))))

    def tenus(s, g, t, M):
        a = s.a
        if g == "chute":
            return {**{n: None for n in a.jet}, **{n: s.au_sol(t, M) for n in a.arme}}
        if g != "tir":
            return {n: None for n in a.jet}
        # le javelot part de la main droite, la hache passe dans la gauche
        o, x, l, p = a.tenue
        O, X, L, P = a.poing("l", penche=.06, creux=.034)
        R, q = s.tenu(M, "l", O)
        hache = R @ np.c_[X, L, P] @ np.c_[x, l, p].T, q, o + x * .18
        javelot = super().tenus(g, t, M)
        return {**{n: javelot[n] for n in a.jet}, **{n: hache for n in a.arme}}
