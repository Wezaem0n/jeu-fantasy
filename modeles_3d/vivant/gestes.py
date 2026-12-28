"""Les gestes : quels mouvements humains, a quel moment, et ce que tiennent les mains.

`Gestes` est le jeu de gestes d'un combattant a l'epee et au bouclier (le Guerrier) ; chaque heros
en change ce qu'il faut. L'attaque porte vers 0,28 s et le tir part a LACHE : le jeu compte dessus.
"""
from atelier import *
from mouvement import *
from mouvement import _Ro
from tissu import anime

LACHE = .2
JAMBES = ("pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r", "ball_l", "ball_r")
TRONC = ("spine_01", "spine_02", "spine_03")
DR, DL = ({f"{d}_{c}": 1 for d in DOIGTS} for c in "rl")
# geste : (images, duree a l'ecran, tours a jouer avant de photographier, vent)
TEMPS = {"repos": (12, 2.5, 2, (0, .3, 0)), "marche": (16, .70, 6, (0, 2.2, .15)), "attaque": (14, .85, 1, (0, .2, 0)),
    "touche": (5, .40, 1, (0, .2, 0)), "chute": (12, 1., 1, (0, .2, 0)), "tir": (12, .80, 1, (0, .2, 0))}
SIX = tuple(TEMPS)
TEMPS["entree"] = (16, 1.9, 1, (0, 1.2, 0))         # seulement les grands mechants : leur entree en scene


def instants(g):
    """Les moments photographies de chaque geste."""
    n, d, tours, _ = TEMPS[g]
    if g in ("repos", "marche"):
        return [i * d / n for i in range(n)]
    return [d * (i + (1 if g == "chute" else .5)) / n for i in range(n)]


class Gestes:
    REPOS_EPEE = {"clavicle_r": 1, "upperarm_r": .8, "lowerarm_r": .75, "hand_r": 1, **DR}
    REPOS_BOUCLIER = {"clavicle_l": .7, "upperarm_l": .6, "lowerarm_l": .65, "hand_l": 1, **DL}
    MARCHE_BRAS = {"clavicle_r": .4, "upperarm_r": .35, "lowerarm_r": .3, "hand_r": .6, "clavicle_l": .5, "upperarm_l": .55, "lowerarm_l": .6, "hand_l": 1, **DR, **DL}
    CAMPE = .30                         # 1 = jambes flechies, en garde

    def __init__(s, a):
        s.a = a
        s.C1, s.C2 = Cible(a.OS, Source(D / "mouvements_1.glb")), Cible(a.OS, Source(D / "mouvements_2.glb"))
        s.SOL = 0.
        s.R0 = s.repos(0)
        s.SOL = min(peau(p.v, p.W, a.NOMS, a.OS, s.R0)[:, 2].min() for p in a.P if p.nom == "bottes")

    # --- les six gestes

    def garde(s, t):
        """La tenue de repos, avant de poser les mains."""
        C1 = s.C1
        A, B, E = C1.pose("Idle_Loop", t), C1.pose("Sword_Idle", t * 1.6667 / 2.5), s.C2.pose("Idle_Shield_Loop", t)
        M = melange(C1, A, B, {**{n: s.CAMPE for n in (*TRONC, *JAMBES)}, **s.REPOS_EPEE})
        return melange(C1, M, E, s.REPOS_BOUCLIER)

    def repos(s, t):
        return s.tourne(s.garde(t % 2.5), {"spine_02": (-6, 0, 0), "neck_01": (-6, 0, 0), "head": (-9, 0, 0)})

    def marche(s, t):
        ph = t / .70 % 1
        M = melange(s.C1, s.C1.pose("Walk_Loop", ph * 1.3333), s.C1.pose("Jog_Fwd_Loop", ph * .9333), .13)
        return s.tourne(melange(s.C1, M, s.R0, s.MARCHE_BRAS), {"neck_01": (-3, 0, 0), "head": (-5, 0, 0)})

    def attaque(s, t):
        return s.serre(s.C1.pose("Sword_Attack", np.interp(t, [0, .08, .19, .25, .33, .42, .60, .85], [.05, .17, .31, .38, .47, .58, .95, 1.45])))

    def touche(s, t):
        return s.serre(s.C1.pose("Hit_Chest", np.interp(t, [0, .12, .4], [.03, .13, .33])))

    def chute(s, t):
        M = s.serre(s.C1.pose("Death01", np.interp(t, [0, .2, .55, 1.], [.15, .65, 1.25, 2.4])))
        k = doux(.15, .8, t) * np.array([1, 1, 0]) * M["pelvis"][1]
        return {n: (R, P - k) for n, (R, P) in M.items()}

    def tir(s, t):
        return s.serre(s.C2.pose("OverhandThrow", np.interp(t, [0, .16, .22, .34, .8], [.1, .30, .385, .55, 1.2])))

    FONDUS = {"attaque": (.1, .18), "touche": (.06, .14), "chute": (.12, 0), "tir": (.1, .42)}

    def pose(s, g, t):
        """Le geste, fondu depuis et vers le repos."""
        M = getattr(s, g)(t)
        if g not in s.FONDUS:
            return M
        (e, f), d = s.FONDUS[g], TEMPS[g][1]
        k = float(np.clip(max(1 - t / e if e else 0, (t - (d - f)) / f if f else 0), 0, 1))
        return melange(s.C1, M, s.R0, k) if k > 0 else M

    def filme(s, g):
        """Toutes les images d'un geste : (temps, squelette, tissus)."""
        n, d, tours, vent = TEMPS[g]
        ts = instants(g)
        decale = d * (tours - 1) if g in ("repos", "marche") else 0
        r = anime(s.a, s.C1, lambda t: s.pose(g, t), d, tours=tours, vent=vent, rendu=[t + decale for t in ts], sol=s.SOL + .012, tient=.14 if g == "chute" else 0.)
        return [(t, M, N) for t, (_, M, N) in zip(ts, r)]

    # --- les mains

    def serre(s, M):
        """Les doigts restent fermes comme au repos."""
        return melange(s.C1, M, s.R0, {**DR, **DL})

    def sur_place(s, M, part=.65):
        """Retient l'elan vers l'avant : c'est le jeu qui avance le personnage."""
        k = part * (M["pelvis"][1] - s.a.OS["pelvis"][0]) * [1, 1, 0]
        return {n: (R, P - k) for n, (R, P) in M.items()}

    def tourne(s, M, angles):
        return tourne(s.C1, M, angles)

    def recompose(s, M, neufs):
        """Remplace des rotations (dans le monde) ; le reste du corps suit."""
        N, OS = {}, s.a.OS
        for n in s.C1.ordre:
            tete, _, par = OS[n]
            if par is None:
                N[n] = M[n]
                continue
            R = neufs[n] if n in neufs else N[par][0] @ M[par][0].T @ M[n][0]
            N[n] = (R, M[n][1] if n == "pelvis" else N[par][0] @ (tete - OS[par][0]) + N[par][1])
        return N

    def bras(s, M, c, poignet, coude=(0, .5, -1), main=None):
        """Plie le bras pour amener le poignet a un point ; coude = de quel cote il se plie."""
        e, k, h = (M[n + c][1] for n in ("upperarm_", "lowerarm_", "hand_"))
        L1, L2 = np.linalg.norm(k - e), np.linalg.norm(h - k)
        d = np.asarray(poignet) - e
        L = min(np.linalg.norm(d), (L1 + L2) * .995)
        d = U(d)
        x = (L1 ** 2 - L2 ** 2 + L ** 2) / (2 * L)
        p = np.asarray(coude, float)
        k2 = e + d * x + U(p - d * (p @ d)) * np.sqrt(max(L1 ** 2 - x ** 2, 0))
        R1 = aligne(k - e, k2 - e) @ M["upperarm_" + c][0]
        R2 = aligne(h - k, e + d * L - k2) @ M["lowerarm_" + c][0]
        R3 = main if main is not None else R2 @ M["lowerarm_" + c][0].T @ M["hand_" + c][0]
        return s.recompose(M, {"upperarm_" + c: R1, "lowerarm_" + c: R2, "hand_" + c: R3})

    def prise(s, M, c, paume, axe, avant, coude=(0, .5, -1)):
        """Amene la paume a un point, le manche tenu dirige selon axe, les doigts vers avant."""
        o, a, l, p = s.a.poing(c, penche=0)
        axe = U(np.asarray(axe, float))
        av = np.asarray(avant, float)
        av = U(av - axe * (av @ axe))
        R = np.c_[axe, av, np.cross(axe, av)] @ np.c_[a, l, p].T
        return s.bras(M, c, np.asarray(paume) - R @ (o - s.a.OS["hand_" + c][0]), coude, R)

    def tenu(s, M, c, o):
        """Position et rotation d'un point du poing."""
        R, P = M["hand_" + c]
        return R, R @ (o - s.a.OS["hand_" + c][0]) + P

    def cri(s, g, t):
        """Bouche ouverte, de 0 a 1 (pour ceux dont la peau sait le faire)."""
        return 0.

    # --- ce qu'il tient : nom -> None (cache), (rotation, position, origine) ou sommets

    def au_sol(s, t, M, c="r", tenue=None, debut=.45):
        """L'arme echappe a la main du heros qui tombe et se couche a plat a cote d'elle."""
        o, a, l, p = tenue or s.a.tenue
        R, q = s.tenu(M, c, o)
        k = float(doux(debut, debut + .3, t))
        h = U((R @ a) * [1, 1, 0])
        couche = np.c_[h, np.cross([0, 0, 1.], h), [0, 0, 1.]] @ np.c_[a, l, p].T
        d = _Ro.from_matrix(R.T @ couche).as_rotvec()
        return R @ _Ro.from_rotvec(d * k).as_matrix(), np.array([q[0], q[1], q[2] * (1 - k) + (s.SOL + .03) * k]) + h * .05 * k, o

    def tenus(s, g, t, M):
        a = s.a
        jet = getattr(a, "jet", ())
        if g == "chute":
            return {**{n: None for n in jet}, **{n: s.au_sol(t, M) for n in a.arme}}
        if g != "tir" or not jet:
            return {n: None for n in jet}
        if t > LACHE:
            return {n: None for n in (*jet, *a.arme)}
        _, paume = s.tenu(M, "r", a.tenue[0])
        z = U(np.array([.10, -1, np.interp(t, [0, .1, LACHE], [.25, .30, .02])]))
        x = U(np.cross([0, 0, 1.], z))
        return {**{n: None for n in a.arme}, **{n: (np.c_[x, np.cross(z, x), z], paume, np.zeros(3)) for n in jet}}
