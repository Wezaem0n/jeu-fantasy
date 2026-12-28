"""L'Occultiste d'Alexandre : manteau noir a revers violets, col dresse, dague courbe et flammes violettes a la main."""
from gestes import *
from matieres import broderie
from roublard import dague

NOIR, CUIRN, VIOLET, LISERE = C("3d3745"), C("383238"), C("523d64"), C("77608c")
H = {"macrodetails/caucasian-male-young": 1, "macrodetails/universal-male-young-averagemuscle-averageweight": .8,
    "macrodetails/universal-male-young-maxmuscle-averageweight": .2, "macrodetails/proportions/male-young-averagemuscle-averageweight-idealproportions": .5}
OUVERT = .50                            # demi-angle ouvert du bas du manteau


def pans(d, L, H_):
    """Le bas du manteau : presque noir, borde de violet, une volute a chaque coin."""
    d.rectangle((0, 0, L, H_), fill=(62, 55, 72))
    o, b = (116, 92, 140), L * OUVERT / (2 * np.pi)
    for g, x0 in ((1, b), (-1, L - b)):
        d.rectangle(sorted((x0, x0 + g * 34)) and (min(x0, x0 + g * 34), 0, max(x0, x0 + g * 34), H_), fill=(84, 64, 104))
        d.line((x0 + g * 44, 0, x0 + g * 44, H_ - 70), fill=o, width=5)
        for k in range(4):
            r, y = 46 - 9 * k, H_ - 130 - k * 88
            x = x0 + g * (66 + r)
            d.arc((x - r, y - r, x + r, y + r), 20 if g > 0 else -110, 290 if g > 0 else 160, fill=o, width=6)
            d.ellipse((x - 6, y - 6, x + 6, y + 6), fill=o)
    d.rectangle((0, H_ - 26, L, H_), fill=(84, 64, 104))
    d.line((0, H_ - 38, L, H_ - 38), fill=o, width=4)


def manteau(a):
    """Le haut du manteau, ouvert sur le gilet, et ses revers."""
    z, x = a.zt, np.abs(a.VT[:, 0]) / a.k
    ouvre = np.interp(z, [.18, .30, .50, .62, .72], [.066, .066, .080, .090, .085])
    m = a.torse(TAILLE - .035, 1.985, .70) & ~((a.NT[:, 1] < 0) & (a.VT[:, 1] < a.J("spine_03")[1]) & (a.estbras < .5) & (x < ouvre))
    X, f, u = a.coque(m, .030 + .007 * bruit(a.VT * [18, 18, 13], 2), 5, .010)
    c = patine(X[:, :3], NOIR, 12, .16)
    bout = np.maximum(*(a.av[k][u] * (a.wb[k][u] > .5) for k in "lr"))
    c[bout > .42] = patine(X[bout > .42, :3], CUIRN, 16, .2)
    for q, l in ((.42, .026), (.95, .040)):
        c[np.abs(bout - q) < l] = LISERE * .8
    a.ajoute("manteau", X[:, :3], f, X[:, 3:], c, "tissu")
    h, w = np.linspace(.250, .665, 34), np.linspace(0, 1, 9)
    larg = np.interp(h, [.25, .40, .575, .60, .612, .665], [.012, .042, .098, .102, .072, .060])
    for g, n in ((1, "l"), (-1, "r")):
        Q, W_ = np.meshgrid(np.arange(34), w, indexing="ij")
        xx = np.interp(h, [.18, .30, .50, .62, .72], [.058, .058, .072, .082, .078])[Q] + larg[Q] * W_
        v = a.devant(g * xx * a.k, h[Q], .046 + .010 * np.sin(W_ * np.pi)).reshape(-1, 3)
        F = grille(34, 9) if g < 0 else grille(34, 9)[:, ::-1]
        X, f = epais(v, F, .006)
        k = np.r_[W_.ravel(), W_.ravel()]
        hh = np.r_[Q.ravel(), Q.ravel()]
        c = patine(X, VIOLET, 14, .16)
        c[(k > .86) | (k < .08) | (np.abs(hh - 27.5) < 1.2) & (k > .5)] = LISERE
        a.ajoute("revers_" + n + "_col", X, f, a.poids(X), c, "tissu")


def habille():
    a = Atelier("occultiste", H, tete=1.17)
    a.pantalon(C("2f2b2e"), h=.010)
    a.bottes(C("3b3231"), C("463b39"))
    a.mains(C("dcc0b4"), "peau", .001)

    def gilet(v, u):
        c = patine(v, VIOLET, 14, .16)
        x, h = np.abs(v[:, 0]) / a.k, a.zt[u]
        av = v[:, 1] < 0
        c[av & (x < .006)] *= .35
        c[av & (np.abs(x - .052) < .004)] *= .55
        attache = av & (x < .036) & (np.abs((h / .062) % 1 - .5) < .13) & (h > .25) & (h < .62)
        c[attache] = C("9d97a4")
        c[attache & (x < .008)] = C("5f5966")
        c[h > .640] = C("2b2630")
        return c
    a.haut("gilet", gilet, manches=0, h=.018, plis=.003, cou=.735, liss=5)
    manteau(a)
    a.carrure(.040)
    a.epaulieres(CUIRN, "cuir", 1.04, 2, bord=C("5b4569"))
    a.jupe("basques", lambda p, t, th: patine(p, VIOLET * .92, 14, .18) * np.where((t > .88) | (np.abs(th) < .05), .6, 1)[:, None], longueur=.27, evase=(.26, .30), nv=9, ep=-.016, tient=.03)
    a.jupe("jupe", np.ones(3), longueur=.66, evase=(.42, .50), nu=61, nv=20, ouvert=OUVERT, ep=.000, mat=broderie("manteau_occultiste", pans), pli=3e-3, frein=2.2, vent=.7, iters=11, gonfle=.026, tient=.03)
    a.ceinture("ceinture0", TAILLE + .012, (0, .0), .010, .022, col=C("40342f"), boucle=C("b4b0ac"))
    a.ceinture("ceinture1", TAILLE - .03, (-.24, .1), .018, .016, col=C("40342f"))
    a.bourse(20, C("4a3a34"))
    a.col_montant(C("39333f"), VIOLET, bord=LISERE * .8)
    a.tete("visage_occultiste.png", np.array([[40.5, 43], [54, 43.5], [49, 54], [46, 59.5], [46, 69], [24, 44]]) * 8, C("d8beb2"), cote=-1)
    noir = C("2c2a31")
    a.cheveux(noir, (.70, .62, .40, -.05, -.30, -.10, -.35, -.95, -1.1), 1.0, nuque=.045, cotes=.012, degage=False)
    a.meches([(-.95, .72, .130, -.012, .010), (-.62, .84, .105, -.030, .012), (-.30, .93, .070, -.034, .014), (.05, .95, .060, .024, .014), (.40, .90, .085, .034, .012), (.75, .80, .120, .020, .012),
        (1.10, .66, .140, .008, .010), (-1.30, .60, .150, .004, .012), (1.45, .55, .155, -.012, .014), (-1.7, .5, .16, .015, .016), (1.85, .45, .165, .016, .018), (-2.1, .42, .17, -.012, .02),
        (2.3, .40, .175, -.010, .022), (-2.5, .38, .175, .012, .024), (2.8, .36, .18, .006, .024), (3.14, .5, .20, -.008, .024)], noir * 1.05)
    dague(a, .44, C("8567ad"), courbe=-.085, manche=C("5a2730"), l=.025)
    return a.pret()


class SesGestes(Gestes):
    """La dague basse a droite, la flamme violette levee a gauche ; le sort part de la flamme."""
    CAMPE = .12
    MARCHE_BRAS = {"clavicle_l": .7, "upperarm_l": .8, "lowerarm_l": .85, "hand_l": .9, "clavicle_r": .3, "upperarm_r": .3, "lowerarm_r": .3, "hand_r": .6, **DR, **DL}

    def ouvre(s, M):
        """La main gauche ouverte."""
        return melange(s.C1, M, s.C1.pose("Spell_Simple_Shoot", .1), DL)

    def main_l(s, M, poignet, doigts, paume=(0, 0, 1), coude=(.7, .4, -1)):
        """Place la main gauche : direction des doigts, puis de la paume."""
        a = s.a
        o, ax, l, p = a.poing("l", penche=0)
        d = U(a.J("middle_01_l") - a.J("hand_l"))
        n = np.cross(d, ax)
        n *= np.sign(n @ (a.J("middle_03_l") - a.J("middle_01_l")))
        y, z = U(np.asarray(doigts, float)), np.asarray(paume, float)
        z = U(z - y * (z @ y))
        R = np.c_[y, z, np.cross(y, z)] @ np.c_[d, n, np.cross(d, n)].T
        return s.bras(M, "l", poignet, coude, R)

    def garde(s, t):
        M = melange(s.C1, s.C1.pose("Idle_Loop", t), s.C1.pose("Sword_Idle", t * 1.6667 / 2.5), {**{n: s.CAMPE for n in (*TRONC, *JAMBES)}, **DR, "hand_r": .5, "lowerarm_r": .25, "upperarm_r": .15})
        e = M["upperarm_l"][1]
        v = .008 * np.sin(t / 2.5 * 2 * np.pi)
        return s.main_l(s.ouvre(M), e + [.17, -.27, -.10 + v], (.10, -.55, .75), (-.2, .6, .8))

    def attaque(s, t):
        """Un coup d'estoc, tout le corps derriere la pointe."""
        k = float(np.interp(t, [0, .14, .27, .50, .85], [0, -.35, 1, .9, 0]))
        M = s.serre(s.C1.pose("Punch_Cross", np.interp(t, [0, .10, .20, .28, .42, .55, .85], [0, .09, .16, .29, .45, .60, 1.])))
        M = s.tourne(M, {"spine_01": (13 * k, 0, 0), "spine_03": (0, 0, 14 * k), "head": (-8 * k, 0, -8 * k)})
        M = melange(s.C1, M, s.R0, {"clavicle_l": .8, "upperarm_l": .75, "lowerarm_l": .75, "hand_l": .8, **DL})
        d = float(doux(.08, .24, t) * (1 - doux(.55, .85, t)))
        axe = np.array([-.10, -.62, .78]) * (1 - d) + np.array([.10, -1, .02]) * d
        return s.prise(M, "r", s.tenu(M, "r", s.a.tenue[0])[1] + [0, -.04 * d, -.05 * d], axe, np.array([.35, -.6, -.6]) * (1 - d) + np.array([.35, 0, -1]) * d, (-.8, .3, -.7))

    def tir(s, t):
        k = float(np.interp(t, [0, .13, LACHE, .42, .8], [0, -.8, 1, 1, 0]))
        M = s.tourne(s.R0, {"spine_01": (6 * k, 0, 0), "spine_02": (4 * k, 0, -16 * k), "head": (0, 0, 14 * k)})
        e = M["upperarm_l"][1]
        a, b = e + [.10, -.10, .02], e + [-.06, -.55, .02]
        p = a + (b - a) * float(doux(.11, LACHE, t))
        g = float(np.interp(t, [0, .12, LACHE, .45, .8], [0, 1, 1, 1, 0]))
        d = float(doux(.11, LACHE, t))
        N = s.main_l(M, p, np.array([.05, -.45, .9]) * (1 - d) + np.array([-.08, -.8, .6]) * d, np.array([-.1, -.2, .9]) * (1 - d) + np.array([0, -.9, -.4]) * d, (.6, .3, -1))
        return melange(s.C1, M, N, g)

    def tenus(s, g, t, M):
        return {n: s.au_sol(t, M) for n in s.a.arme} if g == "chute" else {}

    def volutes(s, g, t, M):
        """Les rubans de flamme violette autour de la main gauche (voir planche.py) : (position, rayon, force)."""
        d = TEMPS[g][1]
        force = {"repos": 1., "marche": 1., "attaque": .6, "touche": .7}.get(g)
        if g == "chute":
            force = float(1 - doux(.1, .45, t))
        if g == "tir":
            force = float(np.interp(t, [0, .12, LACHE, LACHE + .06, .5, .8], [1, 1.5, 1.7, .5, .3, 1]))
        if not force:
            return None
        R, q = s.tenu(M, "l", s.a.poing("l", creux=.055, penche=0)[0])
        r = []
        n = {"repos": 2, "marche": 1}.get(g, 1)
        for k, (cote, haut, large) in enumerate(((0, .46, .030), (2.2, .36, .026), (4.3, .30, .022), (5.4, .20, .024))):
            u = np.linspace(0, 1, 120)
            ph = 2 * np.pi * (n * t / d) + k * 2.1
            a = .018 + .065 * u                                                  # le ruban ondule de plus en plus en montant
            x = np.stack([np.cos(cote) * .035 * (1 - .4 * u) + a * np.sin(u * 6.5 - ph), np.sin(cote) * .035 * (1 - .4 * u) + a * np.cos(u * 5.2 - ph + k), -.045 + haut * u * force ** .5], -1)
            x[:, 1] += .12 * u * (g == "marche")
            r.append(np.c_[q + x, large * (.25 + 1.05 * np.sin(np.pi * np.clip(.22 + .78 * u, 0, 1)) ** .9) * force ** .4, (1 - .55 * u ** 1.5) * doux(0, .08, u) * doux(1, .85, u) * min(1, force)])
        return np.concatenate(r)
