"""Fil [02] : combat de masse (2.11) compare au moteur (sim_raids.py, sans mur, moral normal). Provisoire.
Modele de masse : chaque pile inflige par round  n x attaques x %toucher x degats moyens ; pertes = degats cumules / PV moyens
(reste reporte) ; moral teste a 25 % puis 50 % de pertes (Sagesse DD 10) ; rate = la pile fuit (defaite si toutes fuient).
Variante 'manche' : 10 rounds d'un coup (regle ecrite dans 2.11). Lancer : python3 calage_masse.py
"""
import sys, random
sys.path.insert(0, "/mnt/project-files/combat")
import sim_combat as S, sim_raids as R

def stats(nom):
    f = S.FICHES[nom]; dv = f["dv"]; pv = dv[0] * (dv[1] + 1) / 2 + dv[2]
    dm = f["dmg"][0] * (f["dmg"][1] + 1) / 2 + f["dmg"][2]
    return dict(ca=f["ca"], att=f["att"], dmg=dm, na=f.get("kw", {}).get("nb_att", 1), pv=pv, sag=f.get("kw", {}).get("sag", 0), xp=f["xp"])

MORAL = "25-50"
def masse(camp_a, camp_b, rng, pas=1, front=1.0):
    piles = [[dict(stats(nom), nom=nom, n=k, n0=k, dmg_cum=0.0, fuit=False, t25=False, t50=False) for nom, k in c] for c in (camp_a, camp_b)]
    for _ in range(40 // pas):
        vivants = [[p for p in c if p["n"] > 0 and not p["fuit"]] for c in piles]
        if not vivants[0]: return "defaite"
        if not vivants[1]: return "victoire"
        coups = []
        for i in (0, 1):
            cibles = vivants[1 - i]
            for p in vivants[i]:
                c = max(cibles, key=lambda q: q["n"])          # vise la plus grosse pile
                pr = S.chance(p["att"], c["ca"])
                nb = int(round(p["n"] * p["na"] * front)) * pas
                touches = sum(1 for _ in range(nb) if rng.random() < pr)
                coups.append((c, touches * p["dmg"]))
        for c, d in coups:
            c["dmg_cum"] += d
            morts = int(c["dmg_cum"] // c["pv"]); c["dmg_cum"] -= morts * c["pv"]; c["n"] = max(0, c["n"] - morts)
        for camp in piles:
            for p in camp:
                perte = 1 - p["n"] / p["n0"]
                for seuil, cle in (((1e-9, "t25"), (0.5, "t50")) if MORAL == "moteur" else ((0.25, "t25"), (0.5, "t50"))):
                    if perte >= seuil and not p[cle] and p["n"] > 0:
                        p[cle] = True
                        if rng.random() >= S.chance(p["sag"], 10): p["fuit"] = True
    return "nul"

cas = [("garde", 4, [("gobelin", 2)]), ("garde", 4, [("gobelin", 4)]), ("garde", 2, [("gobelin", 4)]), ("garde", 4, [("orc", 1)]),
       ("garde", 8, [("orc", 2)]), ("garde", 4, [("orc", 2)]), ("garde", 18, [("ogre", 1)]), ("garde", 9, [("ogre", 1)]),
       ("garde", 12, [("hobgobelin", 4)]), ("veteran", 1, [("orc", 7)]), ("veteran", 1, [("orc", 4)]), ("veteran", 2, [("ogre", 3)]),
       ("veteran", 4, [("ogre", 6)]), ("veteran", 6, [("ogre", 9)]), ("veteran", 3, [("ogre", 9)]), ("garde", 20, [("gobelin", 15)]),
       ("garde", 20, [("orc", 6)]), ("veteran", 5, [("orc", 18)])]
if __name__ == "__main__":
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 300
    rng = random.Random(9); e1 = e10 = 0
    print(f"{'Garnison':12} {'Raid':16} {'moteur':>7} {'masse 1 rd':>10} {'masse 10 rd':>11}")
    for dn, dk, compo in cas:
        mot = R.essai(dn, dk, compo, 0, n)[0]
        m1 = sum(masse([(dn, dk)], compo, rng, 1) == "victoire" for _ in range(n)) / n
        m10 = sum(masse([(dn, dk)], compo, rng, 10) == "victoire" for _ in range(n)) / n
        e1 += abs(m1 - mot); e10 += abs(m10 - mot)
        print(f"{dn + ' ' + str(dk):12} {' + '.join(f'{m} {k}' for m, k in compo):16} {mot:7.0%} {m1:10.0%} {m10:11.0%}", flush=True)
    print(f"Ecart moyen au moteur : manche de 1 round {e1 / len(cas):.0%}, manche de 10 rounds {e10 / len(cas):.0%}")
    MORAL = "moteur"; rng = random.Random(9); e = 0
    print("Variante : moral teste au premier mort puis a la moitie (comme le moteur), manche de 1 round")
    for dn, dk, compo in cas:
        mot = R.essai(dn, dk, compo, 0, n)[0]
        m1 = sum(masse([(dn, dk)], compo, rng, 1) == "victoire" for _ in range(n)) / n; e += abs(m1 - mot)
        print(f"{dn + ' ' + str(dk):12} {' + '.join(f'{m} {k}' for m, k in compo):16} {mot:7.0%} {m1:10.0%}", flush=True)
    print(f"Ecart moyen au moteur : {e / len(cas):.0%}")
