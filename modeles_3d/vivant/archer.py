"""Les gestes de ceux qui tirent a l'arc : aucun mouvement filme ne le montre, les bras sont donc poses a la main."""
from gestes import *


class Archer(Gestes):
    DOS = False                         # True : l'arc est dans le dos, sauf pour tirer

    def tir(s, t):
        """De profil, l'arc tendu vers la cible ; la fleche part a LACHE."""
        k = float(doux(0, .10, t) * (1 - doux(.50, .8, t)))
        M = s.tourne(s.R0, {"pelvis": (0, 0, -52 * k), "spine_02": (0, 0, -14 * k), "spine_03": (-3 * k, 0, -10 * k), "neck_01": (0, 0, 36 * k), "head": (0, 0, 40 * k)})
        e = M["upperarm_l"][1]
        L = np.linalg.norm(s.a.J("hand_l") - s.a.J("lowerarm_l")) + np.linalg.norm(s.a.J("lowerarm_l") - s.a.J("upperarm_l"))
        g = np.array([e[0] * .6, e[1] - L * .98, e[2] + .015])                # la poignee, droit devant
        leve = float(doux(0, .09, t))
        N = s.prise(M, "l", g - [0, 0, .25 * (1 - leve)], (.10, -.12 * (1 - leve), 1), (0, -1, 0), (1, .1, -.9))
        tete = N["head"][1]
        joue = np.array([tete[0] - .035 * s.a.k, tete[1] - .075, g[2] + .035])
        repos = g + [0, .17, 0]                                                 # la corde au repos
        tend = float(doux(.04, .155, t)) if t <= LACHE else 0.
        main = repos + (joue - repos) * tend if t <= LACHE else joue + np.array([-.05, .10, -.02]) * float(doux(LACHE, .30, t))
        N = s.prise(N, "r", main, (.15, 0, 1), (0, -1, 0), (-1, .5, .35))
        s._corde = N, repos + (joue - repos) * tend
        return melange(s.C1, M, N, k)

    def arc_en_main(s, M):
        """L'arc suit la main gauche : son plan est celui du manche et de l'avant-bras."""
        o, a, l, p = s.a.poing("l", penche=0)
        R, q = s.tenu(M, "l", o)
        z, av = R @ a, R @ l
        return np.c_[np.cross(-av, z), -av, z], q

    def arc_au_dos(s, M):
        a = s.a
        R, P = M["spine_03"]
        z = U(np.array([.55, 0, .83]))
        B = np.c_[np.cross([0, 1., 0], z), [0, 1., 0], z] @ np.diag([1, -1, 1]) @ np.diag([-1, 1, 1])
        return R @ B, R @ (np.array([0, .215 + .03 * a.k, a.z(.40)]) - a.OS["spine_03"][0]) + P

    def corde(s, R, q, encoche=None):
        """La corde, d'un bout a l'autre de l'arc, par l'encoche si elle est tendue."""
        b0, b1 = (R @ b + q for b in s.a.bouts_arc)
        m = encoche if encoche is not None else (b0 + b1) / 2
        p = np.array([b0, b0 + (m - b0) * .5, m, m + (b1 - m) * .5, b1])
        t = np.arange(5) / 5 * 2 * np.pi
        c = np.stack([np.cos(t), np.sin(t), t * 0], -1) * .0038
        return (p[:, None] + c).reshape(-1, 3)

    def tenus(s, g, t, M):
        a = s.a
        r = {}
        if g == "tir" and .02 < t < .72:
            R, q = s.arc_en_main(M)
            f = None
            if t <= LACHE:
                R2, m = s.tenu(M, "r", a.poing("r", penche=0)[0])
                f = m + [0, -.02, 0]
                d = U(q + [0, 0, .02] - f)                                      # la fleche vise a travers la poignee
                x = U(np.cross(-d, [0, 0, 1.]))
                r["fleche"] = np.c_[x, -d, np.cross(x, -d)], f, np.zeros(3)
            else:
                r["fleche"] = None
            r.update({n: None for n in a.arme})
        else:
            R, q = s.arc_au_dos(M) if s.DOS else s.arc_en_main(M)
            f = None
            r["fleche"] = None
            if g == "chute":
                r.update({n: s.au_sol(t, M) for n in a.arme})
                if not s.DOS:
                    o, ax, l, p = a.poing("l", penche=0)
                    R2, q, _ = s.au_sol(t, M, "l", (o, ax, l, p))
                    z, av = R2 @ ax, R2 @ l
                    R = np.c_[np.cross(-av, z), -av, z]
        r["arc"] = R, q, np.zeros(3)
        r["corde"] = s.corde(R, q, f)
        return r
