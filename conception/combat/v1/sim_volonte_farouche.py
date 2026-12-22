"""Fil [02] : mesure de « Volonte farouche » (proposition de [04], demande de [05], 15 dec.).
Une fois entre deux repos longs, un heros qui tombe a 0 PV reste a 1 PV ; pas contre la mort par degats massifs.
Regle de mort : Mort rare (Provisoire), fiches monstres D&D 2024. Rencontres : cas conformes de sim_letalite.py + 33 combats de test.
Lancer : python3 sim_volonte_farouche.py [n]"""
import sys, random
sys.path.insert(0, "/mnt/project-files/combat"); sys.path.insert(0, "/mnt/project-files/combat/v1")
import sim_combat as S
import sim_letalite as L
import combats_test_v1 as T
S.MORT = "rare"

class VF(S.Combat):
    actif = False
    def blesser(s, c, d, crit=False, source=None):
        if VF.actif and c.heros and c.pv > 0 and c.pv - d <= 0 and -(c.pv - d) < 2 * c.pvbase and not c.charges.get("vf"):
            c.charges["vf"] = 1; c.pv = 1; return
        S.Combat.blesser(s, c, d, crit, source=source)

def jouer(heros_f, compo, n, graine, vf):
    rng = random.Random(graine); VF.actif = vf; v = rm = 0
    for _ in range(n):
        h = heros_f()
        c = VF(h, [m for nom, k in compo for m in S.M(rng, nom, k)], rng)
        r = c.jouer(); v += r == "victoire"; rm += any(x.mort for x in h)
    return v / n, 1000 * rm / n

if __name__ == "__main__":
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 2000
    lignes = []
    cas = [(f"{nom} {h} D&D{niv}", (lambda h=h, niv=niv: [L.HEROS[x](niv) for x in h]), compo) for nom, h, niv, compo in L.CAS if not nom.startswith("Trop")]
    cas += [(f"{tid} {titre[:40]}", (lambda h=h, niv=niv: [T.HEROS[x][1](niv) for x in h]), compo)
            for tid, titre, h, niv, compo, _ in T.TESTS]
    sv = sm = av = am = 0
    for i, (nom, hf, compo) in enumerate(cas):
        v0, m0 = jouer(hf, compo, n, 500 + i, False)
        v1, m1 = jouer(hf, compo, n, 500 + i, True)
        sv += v1 - v0; sm += m0 - m1; av += v0; am += m0
        lignes.append(f"{nom:52} vict. {v0:6.1%} -> {v1:6.1%}   morts/1000 {m0:5.1f} -> {m1:5.1f}")
    lignes.append(f"Moyenne sur {len(cas)} rencontres : victoires +{100 * sv / len(cas):.1f} points ; morts/1000 {am / len(cas):.2f} -> {(am - sm) / len(cas):.2f}")
    open("/mnt/project-files/combat/v1/resultats_volonte_farouche.txt", "w").write("\n".join(lignes) + "\n")
    print("\n".join(lignes))
