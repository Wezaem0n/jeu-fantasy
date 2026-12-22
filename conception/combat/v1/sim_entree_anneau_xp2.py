"""Fil [02] : entrees des anneaux 2 et 3 avec l'XP de combat x2 (demande de [00], 10 dec.). Provisoire.
Hypothese : le joueur garde le calendrier de journee_type_j1_j30 ([01]) ; a nombre de rencontres egal, niveau = sqrt(2 (L^2 - 1) + 1)
(formule de [01] : niveau = sqrt(rencontres / 1,3 / 0,12 + 1), XP doublee). Entree anneau 2 : niveau 10 -> 14,1 (D&D 3) ;
anneau 3 : niveau 20 -> 28,3 (D&D 6). Second cas : le joueur entre plus tot, au meme niveau qu'avant (rien ne change).
Lancer : python3 sim_entree_anneau_xp2.py [n] -> resultats_entree_anneau_xp2.txt"""
import sys, math
sys.path.insert(0, "/mnt/project-files/combat"); sys.path.insert(0, "/mnt/project-files/combat/v1")
import sim_combat as S
import sim_entree_anneau as A
from combats_test_v1 import jouer_test
S.MORT = "rare"
def niv_xp2(L): return math.sqrt(2 * (L * L - 1) + 1)
def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    L = ["Entrées d'anneau avec XP x2 (même calendrier, donc héros plus hauts). Mort rare, " + str(n) + " combats par case."]
    for p in (2, 3):
        vise, _, groupes = A.ANNEAUX[p]
        lv = niv_xp2(10 * (p - 1)); dnd = math.ceil(lv / 5)
        moy, dif = 4 * A.SEUILS[vise][0], 4 * A.SEUILS[vise][1]
        L.append(f"\n== Anneau {p} : entrée au niveau {lv:.1f} (D&D {dnd}) au lieu de {10 * (p - 1)} (D&D {2 * p - 2}) ; groupes pour 4 héros D&D {vise} ==")
        L.append(f"{'groupe':30} {'équipe':12} {'jauge':>5} {'bande':12} {'vict.':>6} {'déf.':>6} {'morts/1000':>10}")
        defs = {"duo": [], "trio": []}
        for i, g in enumerate(groupes):
            xa = A.xp_ajuste(g)
            if xa < 0.75 * moy or xa > 1.4 * dif: continue
            for nom_eq, eq in A.EQUIPES.items():
                r = jouer_test(eq, dnd, g, 5000 + 10 * p + i, n)
                jg = S.jauge(dnd, len(eq), g)
                defs[nom_eq.split()[0]].append(r["defaite"])
                txt = " + ".join(f"{k} {nm}" for nm, k in g)
                L.append(f"{txt:30} {nom_eq:12} {jg:5.2f} {S.bande(jg):12} {r['victoire']:6.1%} {r['defaite']:6.1%} {r['rencontres_avec_mort_pour_1000']:10.1f}")
        for k, v in defs.items():
            L.append(f"  {k} : défaite moyenne {sum(v) / len(v):.1%}, de {min(v):.0%} à {max(v):.0%}")
    open("/mnt/project-files/combat/v1/resultats_entree_anneau_xp2.txt", "w").write("\n".join(L) + "\n")
    print("\n".join(L))
if __name__ == "__main__":
    main()
