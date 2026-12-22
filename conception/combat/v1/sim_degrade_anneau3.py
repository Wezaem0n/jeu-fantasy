"""Fil [02] : degrade de menace dans l'anneau 3 (proposition de [03], 10 dec.). Provisoire.
Bord (13-14 cases) au budget D&D 4, milieu (15-16) au budget D&D 4,5, coeur (17-18) au budget D&D 5 (4 heros, moyen et difficile).
Mesure : defaites du duo et du trio au rang 4 (niveau 21 atteint sans repos long, ou avant 21) et au rang 5 (rang applique apres le repos long).
Lancer : python3 sim_degrade_anneau3.py [n] -> resultats_degrade_anneau3.txt"""
import sys
sys.path.insert(0, "/mnt/project-files/combat"); sys.path.insert(0, "/mnt/project-files/combat/v1")
import sim_combat as S
from sim_entree_anneau import xp_ajuste, EQUIPES
from combats_test_v1 import jouer_test
S.MORT = "rare"
PAR_HEROS = {4: (250, 375), 4.5: (375, 562.5), 5: (500, 750)}   # D&D 2014, moyen et difficile ; 4,5 = moyenne des deux
ZONES = {"bord (13-14 cases), budget D&D 4": (4, [[("ogre", 2)], [("ettin", 1)], [("ours", 3)], [("hibours", 1), ("ogre", 1)], [("manticore", 1), ("ogre", 1)], [("troll", 1)]]),
         "milieu (15-16 cases), budget D&D 4,5": (4.5, [[("ours", 4)], [("troll", 1)], [("hibours", 2)], [("manticore", 2)], [("veteran", 2)], [("ettin", 1), ("ogre", 1)]]),
         "cœur (17-18 cases), budget D&D 5": (5, [[("ogre", 3)], [("hibours", 2)], [("manticore", 2)], [("veteran", 2)], [("troll", 1)], [("ettin", 2)], [("ours", 5)]])}
def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    L = [f"Dégradé de l'anneau 3 ({n} combats par case, Mort rare). Défaites moyennes (min-max) par zone, taille d'équipe et rang."]
    for zone, (b, groupes) in ZONES.items():
        moy, dif = 4 * PAR_HEROS[b][0], 4 * PAR_HEROS[b][1]
        gs = [g for g in groupes if 0.75 * moy <= xp_ajuste(g) <= 1.4 * dif]
        L.append(f"\n== {zone} : moyenne {moy:.0f}, difficile {dif:.0f} XP ajustés ; groupes : " + ", ".join(" + ".join(f"{k} {nm}" for nm, k in g) for g in gs))
        for rang in (4, 5):
            for taille in ("duo", "trio"):
                d, pire = [], None
                for i, g in enumerate(gs):
                    for nom_eq, eq in EQUIPES.items():
                        if not nom_eq.startswith(taille): continue
                        r = jouer_test(eq, rang, g, 9000 + 37 * i + rang, n); d.append(r["defaite"])
                        if pire is None or r["defaite"] > pire[0]: pire = (r["defaite"], nom_eq, " + ".join(f"{k} {nm}" for nm, k in g))
                L.append(f"  rang {rang}, {taille:4} : {sum(d) / len(d):6.1%} de défaites (de {min(d):.0%} à {max(d):.0%}) ; pire cas {pire[1]} contre {pire[2]}")
    open("/mnt/project-files/combat/v1/resultats_degrade_anneau3.txt", "w").write("\n".join(L) + "\n")
    print("\n".join(L))
if __name__ == "__main__":
    main()
