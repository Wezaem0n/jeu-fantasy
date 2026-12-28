"""Le Magicien d'Alexandre : robe bleue galonnee d'or, mantelet, livre a la ceinture, baton au cristal."""
from gestes import *
from matieres import broderie

BLEU, OR_, BARBE = C("42587c"), C("b4985f"), C("c3bcb0")
H = {"macrodetails/caucasian-male-young": .45, "macrodetails/caucasian-male-old": .55,
    "macrodetails/universal-male-young-averagemuscle-averageweight": .45, "macrodetails/universal-male-old-averagemuscle-averageweight": .55}


def rinceaux(d, x0, x1, y, h, col, pas=46):
    """Une frise de volutes."""
    n = max(1, int((x1 - x0) / pas))
    for k in range(n):
        x = x0 + (k + .5) * (x1 - x0) / n
        d.arc((x - h * .42, y - h * .42, x + h * .42, y + h * .42), 20 + 180 * (k % 2), 290 + 180 * (k % 2), fill=col, width=5)
        d.ellipse((x - 5, y - 5, x + 5, y + 5), fill=col)


def robe(d, L, H_):
    b, f, o = (66, 88, 124), (49, 66, 97), (184, 156, 100)
    d.rectangle((0, 0, L, H_), fill=b)
    # le pan central, plus clair, borde d'or et pointu en bas
    for s in (0, L):
        g = L * .085
        d.rectangle((s - g * 2.1, 0, s + g * 2.1, H_), fill=f)
        d.polygon([(s - g, 0), (s + g, 0), (s + g, H_ * .74), (s, H_ * .92), (s - g, H_ * .74)], fill=(80, 105, 142), outline=o, width=12)
        for x in (s - g * 2.1, s + g * 2.1):
            d.line((x, 0, x, H_), fill=o, width=16)
    d.rectangle((L * .18, H_ * .855, L * .82, H_), fill=f)
    d.line((L * .18, H_ * .855, L * .82, H_ * .855), fill=o, width=10)
    rinceaux(d, L * .18, L * .82, H_ * .92, H_ * .10, o)
    d.line((0, H_ - 8, L, H_ - 8), fill=o, width=22)


def mante(d, L, H_):
    b, f, o = (69, 92, 129), (49, 67, 99), (184, 156, 100)
    d.rectangle((0, 0, L, H_), fill=b)
    d.rectangle((0, H_ * .74, L, H_), fill=f)
    d.line((0, H_ * .74, L, H_ * .74), fill=o, width=16)
    d.line((0, H_ - 12, L, H_ - 12), fill=o, width=30)
    rinceaux(d, 0, L, H_ * .86, H_ * .15, o, 60)
    for s in (0, L):
        d.line((s - 22, 0, s - 22, H_), fill=o, width=22)
        d.line((s + 22, 0, s + 22, H_), fill=o, width=22)


def baton(a):
    """Bois noueux tenu a mi-hauteur ; la tete s'ouvre autour d'un cristal."""
    a.tenue = t = a.poing("r", penche=0)
    bas, haut = -1.13, .52
    u = np.linspace(bas, haut, 60)
    onde = lambda u, k: .010 * np.sin(u * 7 + k) + .006 * np.sin(u * 17 + 2 * k)
    noeud = 1 + .22 * np.exp(-((u[:, None] - np.array([-.75, -.3, .22, .45])) / .025) ** 2).sum(1)
    r = (.0125 + .007 * doux(-1.1, .5, u)) * noeud
    prof = [a.rond(x, 10) + [onde(q, 0) - onde(0, 0), onde(q, 1.7) - onde(0, 1.7)] for x, q in zip(r, u)]
    v = [a.tige(t, u, prof)]
    for k, (e, h) in enumerate(((1, .36), (-1, .30), (0, .22))):       # trois branches tordues
        w = np.linspace(0, 1, 18)
        x = e * (.062 * np.sin(w * np.pi * .82)) + .012 * np.sin(w * 6 + k)
        y = (.05 * np.sin(w * np.pi) if e == 0 else .014 * np.sin(w * 5 + k * 2))
        v.append(a.tige(t, haut - .02 + w * h, [a.rond(.0175 * (1 - .72 * q) + .002, 8) + [i + onde(haut, 0), j + onde(haut, 1.7)] for q, i, j in zip(w, x, y)]))
    v, f = ensemble(*v)
    o, ax, l, p = t
    a.ajoute("baton", v, f, "hand_r", patine(v * [1, 1, 1], C("6a4c37"), 34, .32), "bois")
    c, fc = cylindre([(-.055, .001), (-.02, .020), (.012, .022), (.06, .001)], 6)
    a.ajoute("cristal", o + ax * (haut + .125 + c[:, 2:]) + l * c[:, :1] + p * c[:, 1:2], fc, "hand_r", C("dfeaf6"), "lueur")
    a.arme = ("baton", "cristal")


def livre(a):
    """Le grimoire pendu a la hanche gauche."""
    q = a.tour(90, TAILLE - .02, (0, 0), .085)[24]
    n = U(np.array([q[0], q[1] * .35, 0]))
    x, z = np.cross([0, 0, 1.], n), np.array([0, 0, 1.])
    for nom, e, l, h, col, dz in (("livre", .030, .078, .098, C("6a3f28"), 0), ("pages", .022, .074, .093, C("d9caa2"), .003)):
        v, f = boule(np.zeros(3), (1, 1, 1), 24, 12, .22)
        v = v * [e, l, h] + ([0, .007, 0] if nom == "pages" else 0)
        a.ajoute(nom, q + n * v[:, :1] + x * v[:, 1:2] + z * (v[:, 2:] - .125 + dz), f, {"pelvis": .7, "thigh_l": .3}, patine(v, col, 40, .14), "cuir")
    v, f = cylindre([(0, .036), (.004, .036), (.006, .026), (.003, .024)], 20)
    a.ajoute("fermoir", q + n * (v[:, 2:] + .029) + x * v[:, :1] + z * (v[:, 1:2] - .125), f, {"pelvis": .7, "thigh_l": .3}, OR_, "acier")


def habille():
    a = Atelier("magicien", H, tete=1.17)
    a.pantalon(C("4a3a30"))
    a.bottes(C("5a4030"))
    a.carrure(.036)
    # la robe : le haut, les manches larges, puis la jupe en vrai tissu
    def haut(v, u):
        c = patine(v, BLEU, 12, .16)
        x, z = np.abs(v[:, 0]), a.zt[u]
        devant = (v[:, 1] < 0) & (a.estbras[u] < .5)
        c[devant & (x < .058)] = C("506a8f")
        c[devant & (np.abs(x - .062) < .008)] = OR_
        bout = np.maximum(*(a.av[k][u] * (a.wb[k][u] > .5) for k in "lr"))
        c[bout > .80] = C("314362")
        c[np.abs(bout - .80) < .022] = OR_
        c[bout > .955] = OR_
        return c
    a.haut("robe_haut", haut, manches=2.02, h=.020, plis=.008, evase=.062, ep=.010, liss=6)
    a.mains(C("d9a582"), "peau", .001)
    a.ceinture("ceinture0", TAILLE + .012, (0, .0), .010, .022, boucle=C("c0a060"))
    a.ceinture("ceinture1", TAILLE - .03, (.22, .1), .016, .016)
    a.bourse(68)
    livre(a)
    a.echarpe(BLEU * .92, ((.128, .118, .030, .030, .4), (.150, .135, .000, .034, 2.), (.100, .098, .062, .022, 3.)), "col")
    a.fibule(0, -.150, -.085, OR_, 1.05)
    a.tete("visage_magicien.png", np.array([[23, 38.5], [40.5, 38.5], [29.5, 50], [32, 56.5], [33, 68], [55.5, 43]]) * 8, C("d6a481"), cote=1, visage_k=1.08)
    a.cheveux(C("a9a49d"), (.70, .72, .60, .10, -.05, .34, .05, -.80, -1.05), 1.15, nuque=.03, arriere=True)
    a.barbe(BARBE, .040, .013)
    baton(a)
    blanc = np.ones(3)
    a.jupe("jupe", blanc, longueur=.80, evase=(.55, .62), nu=72, nv=24, mat=broderie("robe_magicien", robe), pli=3e-3, frein=2.4, vent=.5, iters=12, gonfle=.015)
    a.mantelet("mantelet", blanc, .315, mat=broderie("mantelet_magicien", mante, (1536, 384)))
    return a.pret()


class SesGestes(Gestes):
    """Il s'appuie sur son baton, marche avec, l'abat, et lance ses sorts de la main gauche."""
    CAMPE = 0.
    REPOS_EPEE = {**DR}
    MARCHE_BRAS = {**DR, **DL}
    HAUTEUR = 1.13                      # de la main au bas du baton

    def plante(s, M, x, y, bas, penche=0., coude=(-.3, .6, -1)):
        """La main tient le baton dont le bout est pose en `bas` (y, hauteur au-dessus du sol)."""
        pied = np.array([x, bas[0], s.SOL + bas[1]])
        dy = y - bas[0]
        o = pied + [penche * 0, dy, np.sqrt(s.HAUTEUR ** 2 - dy ** 2)]
        return s.prise(M, "r", o, o - pied, (.35, -1, 0), coude)

    def garde(s, t):
        M = melange(s.C1, s.C1.pose("Idle_Loop", t), s.C1.pose("Sword_Idle", 0), {**DR, "hand_r": 1})
        M = melange(s.C1, M, s.C2.pose("Idle_Shield_Loop", t), {"upperarm_l": .35, "lowerarm_l": .35})
        return s.plante(M, -.40, -.20, (-.22, 0))

    def marche(s, t):
        ph = t / .70 % 1
        M = melange(s.C1, s.C1.pose("Walk_Loop", ph * 1.3333), s.C1.pose("Jog_Fwd_Loop", ph * .9333), .10)
        M = s.tourne(melange(s.C1, M, s.R0, s.MARCHE_BRAS), {"neck_01": (-3, 0, 0), "head": (-5, 0, 0)})
        # le baton se plante un pas sur deux : le bout recule avec le sol, puis repart devant
        q = (ph + .30) % 1
        bout = np.interp(q, [0, .55, 1], [-.56, .16, -.56])
        leve = .10 * np.sin(np.pi * np.clip((q - .55) / .45, 0, 1))
        return s.plante(M, -.40, np.interp(q, [0, .55, 1], [-.36, -.10, -.36]), (bout, leve))

    def attaque(s, t):
        u = np.interp(t, [0, .10, .18, .28, .42, .60, .85], [.56, .78, .90, 1.147, 1.23, 1.30, 1.50]) % .9667
        return s.serre(s.tourne(s.C2.pose("TreeChopping_Loop", u), {"spine_01": (float(np.interp(t, [0, .16, .28, .5, .85], [0, -8, 16, 12, 0])), 0, 0)}))

    def tir(s, t):
        k = float(np.interp(t, [0, .12, LACHE, .42, .8], [0, -.45, 1, 1, 0]))
        M = s.tourne(s.R0, {"spine_01": (6 * k, 0, 0), "spine_02": (4 * k, 0, -14 * k), "head": (0, 0, 12 * k)})
        h = max(k, 0) + .5 * max(-k, 0)
        x = np.array([-.40, -.20, s.SOL + 1.13]) * (1 - h) + np.array([-.38, -.30, s.a.z(.60)]) * h
        M = s.prise(M, "r", x, (.10 * h, -.32 * max(k, 0) + .25 * max(-k, 0), 1), (.35, -1, 0), (-.6, .5, -.8))
        e = M["upperarm_l"][1]
        a, b = e + [.05, -.22, -.22], e + [-.08, -.56, .02]
        g = float(np.interp(t, [0, .12, LACHE, .45, .8], [0, .8, 1, 1, 0]))
        p = a + (b - a) * float(doux(.10, LACHE, t))
        M = melange(s.C1, M, s.C1.pose("Spell_Simple_Shoot", .1), DL)
        N = s.bras(M, "l", p, (.6, .3, -1), aligne(M["middle_01_l"][1] - M["hand_l"][1], np.array([-.1, -.75, .65])) @ M["hand_l"][0])
        return melange(s.C1, M, N, g)

    def tenus(s, g, t, M):
        return {n: s.au_sol(t, M) for n in s.a.arme} if g == "chute" else {}
