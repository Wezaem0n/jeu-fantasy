"""Fil [02] : combat de masse au-dela de 20 unites. Compare le modele de masse (1 round, moral 1re perte / 50 %)
au moteur sur 20 a 60 unites par camp (plan elargi), puis teste un front limite. Provisoire. Lancer : python3 calage_masse_grand.py [n]"""
import sys, random, time
sys.path.insert(0, "/mnt/project-files/combat")
import sim_combat as S, sim_raids as R, calage_masse as CM
CM.MORAL = "moteur"
cas = [("garde", 30, [("gobelin", 24)]), ("garde", 40, [("orc", 12)]), ("garde", 40, [("gobelin", 40)]), ("garde", 50, [("orc", 16)]),
       ("veteran", 8, [("orc", 30)]), ("garde", 60, [("hobgobelin", 25)]), ("garde", 60, [("ogre", 4), ("orc", 10)]), ("veteran", 10, [("gobelin", 60)])]
n = int(sys.argv[1]) if len(sys.argv) > 1 else 60
S.TAILLE = 70
rng = random.Random(4); e = 0
print(f"{'Garnison':12} {'Raid':18} {'moteur':>7} {'masse':>6} {'s/combat':>8}")
for dn, dk, compo in cas:
    t = time.time(); mot = R.essai(dn, dk, compo, 0, n)[0]; dt = (time.time() - t) / n
    m = sum(CM.masse([(dn, dk)], compo, rng, 1) == "victoire" for _ in range(400)) / 400; e += abs(m - mot)
    print(f"{dn + ' ' + str(dk):12} {' + '.join(f'{a} {k}' for a, k in compo):18} {mot:7.0%} {m:6.0%} {dt:8.2f}", flush=True)
print(f"Ecart moyen : {e / len(cas):.0%}")
