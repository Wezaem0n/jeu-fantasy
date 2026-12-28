"""La Clerc d'Alexandre : mailles, tabard creme au soleil d'or, tresse blonde, masse et ecu."""
from gestes import *
from matieres import broderie

CREME, OR_, BLOND = C("d8ccb2"), C("d2a548"), C("c4a573")
H = {"macrodetails/caucasian-female-young": 1, "macrodetails/universal-female-young-averagemuscle-averageweight": .4,
    "macrodetails/universal-female-young-maxmuscle-averageweight": .6, "macrodetails/proportions/female-young-maxmuscle-averageweight-idealproportions": .4}


def soleil(d, L, H_):
    """Le devant et le dos du tabard : un pan creme borde d'or, le soleil devant."""
    d.rectangle((0, 0, L, H_), fill=(216, 204, 178))
    for m in (10, 34):
        d.rectangle((m, -40, L - m, H_ - m), outline=(196, 156, 76), width=12 if m == 10 else 4)


def buste(a):
    """Le haut du tabard, pose sur les mailles ; le soleil est peint sur la poitrine."""
    x, z = np.abs(a.VT[:, 0]) / a.k, a.zt
    large = np.interp(z, [.2, .45, .60, .70], [.150, .150, .125, .095])
    m = (a.estbras < .30) & (z > TAILLE - .02) & (z < .672) & (x < large) & (np.abs(a.NT[:, 1]) > .12)
    X, f, u = a.coque(m, .040, 14, .006)
    v = X[:, :3]
    c = patine(v, CREME, 12, .10)
    bord = np.abs(np.abs(v[:, 0]) / a.k - np.interp(a.zt[u], [.2, .45, .60, .70], [.150, .150, .125, .095]) + .014) < .011
    c[bord] = OR_
    o = np.array([0, a.z(.515)])
    q = v[:, [0, 2]] - o
    r, t = np.hypot(*q.T), np.arctan2(q[:, 1], q[:, 0])
    rayon = .036 + .042 * np.abs(((t * 8 / np.pi) % 1) - .5) * 2 * (.65 + .35 * (np.floor(t * 8 / np.pi) % 2))
    devant = v[:, 1] < a.J("spine_03")[1] - .02
    c[devant & (r < rayon)] = C("d9ab4c")
    c[devant & (r < .034)] = C("eec766")
    c[devant & (np.abs(r - .034) < .004)] = C("a87830")
    a.ajoute("tabard", v, f, X[:, 3:], c, "tissu")


def masse(a):
    """Manche ferre, tete a six ailettes."""
    a.tenue = t = a.poing("r")
    v, f = a.tige(t, np.linspace(-.17, .44, 30), [a.rond(.0135 + .0016 * (k % 2) * (k < 14)) for k in range(30)])
    a.ajoute("manche", v, f, "hand_r", np.where((np.arange(len(v)) // 12 < 14)[:, None], C("4a2f22"), C("6d4b34")), "bois")
    p = [a.tige(t, [-.20, -.19, -.17, -.155], [a.rond(r) for r in (.004, .021, .021, .015)]), a.tige(t, [.40, .41, .43, .56, .585, .64], [a.rond(r) for r in (.016, .024, .021, .021, .024, .002)])]
    for k in range(6):
        g = k * np.pi / 3
        e, n = np.array([np.cos(g), np.sin(g)]), np.array([-np.sin(g), np.cos(g)])
        prof = [np.array([e * .012 + n * .005, e * r + n * .003, e * r - n * .003, e * .012 - n * .005]) for r in (.024, .066, .074, .052, .024)]
        p.append(a.tige(t, [.425, .455, .495, .535, .565], prof))
    v, f = ensemble(*p)
    a.ajoute("tete_masse", v, f, "hand_r", patine(v, C("868d92"), 30, .16), "acier")
    a.arme = ("manche", "tete_masse")


def habille():
    a = Atelier("clerc", H, tete=1.20, mains=1.12)
    a.mailles()
    a.pantalon(C("4d3d33"))
    a.bottes(C("5a4334"), C("6f5139"))
    a.genouilleres()
    a.mains(CUIRF)
    a.avant_bras("r", ACIER, "acier")
    a.avant_bras("l", C("6a4631"), "cuir", .009)
    a.coude("r", CUIRF)
    a.coude("l", CUIRF)
    a.epaulieres()
    a.carrure(.042)
    buste(a)
    a.ceinture("ceinture0", TAILLE + .012, (0, .0), .008, .021, boucle=C("b9b3a2"))
    a.ceinture("ceinture1", TAILLE - .03, (.22, .1), .014, .016)
    a.bourse(68, r=(.03, .046, .05))
    # un col de mailles sous l'armure
    a.echarpe(C("73777a"), ((.108, .104, .012, .026, .4), (.092, .092, .044, .020, 2.)), "col", .9)
    a.tete("visage_clerc.png", np.array([[39, 40], [54.5, 41], [49, 50], [46, 57], [46.5, 66.5], [22.5, 45]]) * 8, C("e9bd9a"))
    a.cheveux(BLOND, (.74, .55, .12, -.25, -.35, -.10, -.25, -.85, -1.0), 1.1, arriere=True, degage=False)
    k, n = a.k, a.J("neck_01")
    p = a.som
    a.tresse("tresse", [p + [-.085, .010, -.15], p + [-.115, -.030, -.215], n + [-.120, -.085, .010], n + [-.105, -.150, -.075], n + [-.090, -.170, -.17], n + [-.085, -.168, -.26]], .027, BLOND,
        lambda v: a.os_seul("head", len(v)) * doux(n[2] - .03, n[2] + .05, v[:, 2])[:, None] + a.os_seul("spine_03", len(v)) * (1 - doux(n[2] - .03, n[2] + .05, v[:, 2]))[:, None], C("7a5232"))
    masse(a)
    a.ecu()
    a.jupe("jupe", lambda p, t, th: np.where((t > .86)[:, None], patine(p, C("a9854a"), 14, .15), 1.), mat="mailles")
    # les deux pans du tabard
    etoffe = broderie("tabard_clerc", soleil, (512, 1024))
    r = a.tour(120, TAILLE - .005, (0, 0), .012)
    for nom, c0 in (("pan_devant", 0), ("pan_dos", np.pi)):
        nu, nv = 13, 20
        th = c0 + np.linspace(-.60, .60, nu)
        q = np.stack([np.interp(th, np.arange(120) / 120 * 2 * np.pi, r[:, i], period=2 * np.pi) for i in range(2)], 1)
        t = np.linspace(0, 1, nv)
        pt = np.stack([q[:, None, 0] * (1 + .32 * t), q[:, None, 1] * (1 + .62 * t), np.broadcast_to(r[0, 2] - .56 * t, (nu, nv))], -1).reshape(-1, 3)
        uv = np.c_[np.repeat(np.linspace(0, 1, nu), nv), 1 - np.tile(t, nu)]
        a.tissus.append(Tissu(nom, pt, nu, nv, False, a.poids(pt), np.ones(3), etoffe, uv, 2, ("bassin", "cuisse_l", "cuisse_r", "mollet_l", "mollet_r"),
            sur="jupe", pli=3e-3, frein=2.6, vent=.5, iters=12, gonfle=.046 if c0 == 0 else .055, tient=.06 if c0 == 0 else .10))
    return a.pret()


class SesGestes(Gestes):
    """Elle frappe a la masse et leve la main vers le ciel pour ses sorts."""

    def tir(s, t):
        k = float(np.interp(t, [0, .14, LACHE, .45, .8], [0, .75, 1, 1, 0]))
        M = s.tourne(s.R0, {"spine_01": (-5 * k, 0, 0), "spine_03": (-6 * k, 0, 0), "head": (-6 * k, 0, 0)})
        e = M["upperarm_r"][1]
        N = s.prise(M, "r", e + [-.10, -.20, .40], (.06, -.10, 1), (.3, -1, 0), (-1, .2, -.3))
        return melange(s.C1, M, N, k)

    def tenus(s, g, t, M):
        return {n: s.au_sol(t, M) for n in s.a.arme} if g == "chute" else {}
