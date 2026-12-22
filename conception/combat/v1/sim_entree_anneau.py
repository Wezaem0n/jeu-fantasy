"""Fil [02] : mortalite a l'entree d'un anneau (question de [01], journee_type_j1_j30.md). Provisoire.
Les groupes de l'anneau p sont prevus pour 4 heros au niveau 10p-5 (D&D 2p-1), en rencontre moyenne (60 %) ou difficile (40 %).
Le joueur entre dans l'anneau p au niveau 10(p-1) (D&D 2p-2, D&D 1 pour p=1) avec 2 ou 3 heros.
On mesure victoire, defaite et morts pour 1000 (Mort rare) et on regarde ce que montre la jauge R15 (3 bandes) au duo ou au trio.
Lancer : python3 sim_entree_anneau.py [n]  ->  resultats_entree_anneau.txt"""
import sys, random
sys.path.insert(0, "/mnt/project-files/combat"); sys.path.insert(0, "/mnt/project-files/combat/v1")
import sim_combat as S
from combats_test_v1 import jouer_test

S.MORT = "rare"
SEUILS = {1: (50, 75), 2: (100, 150), 3: (150, 225), 5: (500, 750), 7: (750, 1100), 9: (1100, 1600), 10: (1200, 1900), 11: (1600, 2400)}   # D&D 2014, moyen et difficile par heros
def xp_ajuste(compo):
    n = sum(k for _, k in compo); m = 1 if n == 1 else 1.5 if n == 2 else 2
    return sum(S.FICHES[nom]["xp"] * k for nom, k in compo) * m

ANNEAUX = {  # p : (niveau D&D vise, niveau D&D d'entree, groupes candidats du bestiaire de sim_combat)
    1: (1, 1, [[("loup", 2)], [("gobelin", 3)], [("orc", 1), ("gobelin", 1)], [("zombie", 3)], [("loup", 3)], [("orc", 2)], [("gobelin", 4)]]),
    2: (3, 2, [[("orc", 3)], [("loup", 6)], [("worg", 3)], [("araignee", 2)], [("ogre", 1), ("orc", 1)], [("hobgobelin", 4)], [("gnoll", 4)], [("orc", 4)]]),
    3: (5, 4, [[("ogre", 3)], [("hibours", 2)], [("manticore", 2)], [("veteran", 2)], [("troll", 1)], [("ettin", 2)], [("ours", 5)]]),
    4: (7, 6, [[("ettin", 2)], [("manticore", 3)], [("hibours", 3)], [("veteran", 3)], [("geant_pierre", 1)], [("geant_collines", 1), ("ogre", 2)], [("troll", 2)]]),
    5: (9, 8, [[("troll", 2)], [("geant_collines", 2)], [("manticore", 4)], [("ettin", 3)], [("jeune_dragon_vert", 1), ("ogre", 1)], [("geant_pierre", 1), ("ogre", 2)]]),
    6: (11, 10, [[("troll", 2)], [("ettin", 3)], [("manticore", 5)], [("geant_collines", 2)], [("geant_pierre", 2)], [("troll", 3)], [("geant_collines", 3)],
                 [("jeune_dragon_vert", 1), ("troll", 1)]]),
}
EQUIPES = {"duo G+C": "GC", "duo G+M": "GM", "trio G+M+C": "GMC", "trio G+C+R": "GCR"}

def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    L = [f"Entrée d'anneau ({n} combats par case, Mort rare). Groupe prévu pour 4 héros D&D 2p-1 ; joueur entrant D&D 2p-2 en duo ou trio.",
         "Fiches monstres D&D 2024 (SRD 5.2.1). Jauge 2024 du duo ou du trio : favorable >= 1,5 ; incertain >= 1,0 ; défavorable < 1,0 (Proposée, sim_combat.py). Comparaison 2014 : resultats_entree_anneau_2014.txt."]
    bilan = {}
    for p, (niv_vise, niv_in, groupes) in ANNEAUX.items():
        moy, dif = 4 * SEUILS[niv_vise][0], 4 * SEUILS[niv_vise][1]
        L.append(f"\n== Anneau {p} : groupes pour 4 héros D&D {niv_vise} (moyenne {moy} XP ajustés, difficile {dif}) ; entrée D&D {niv_in} ==")
        L.append(f"{'groupe':30} {'XP aj.':>7} {'type':10} {'équipe':12} {'jauge':>5} {'bande':12} {'vict.':>6} {'déf.':>6} {'morts/1000':>10}")
        for i, g in enumerate(groupes):
            xa = xp_ajuste(g)
            typ = "trop facile" if xa < 0.75 * moy else "moyenne" if xa < dif else "difficile" if xa <= 1.4 * dif else "trop dure"
            if typ in ("trop facile", "trop dure"): continue
            for nom_eq, eq in EQUIPES.items():
                r = jouer_test(eq, niv_in, g, 3000 + 10 * p + i, n)
                jg = S.jauge(niv_in, len(eq), g); b = S.bande(jg)
                bilan.setdefault(b, []).append((r["defaite"], r["rencontres_avec_mort_pour_1000"]))
                txt = " + ".join(f"{k} {nm}" for nm, k in g)
                L.append(f"{txt:30} {xa:7.0f} {typ:10} {nom_eq:12} {jg:5.2f} {b:12} {r['victoire']:6.1%} {r['defaite']:6.1%} {r['rencontres_avec_mort_pour_1000']:10.1f}")
    L.append("\n== Ce que dit chaque bande (toutes les cases ci-dessus) ==")
    for b, l in bilan.items():
        d = [x[0] for x in l]; m = [x[1] for x in l]
        L.append(f"{b:12} {len(l):3} cases : défaite moyenne {sum(d) / len(d):6.1%} (de {min(d):.0%} à {max(d):.0%}), morts {sum(m) / len(m):.1f} pour 1000 (max {max(m):.1f})")
    open("/mnt/project-files/combat/v1/resultats_entree_anneau.txt", "w").write("\n".join(L) + "\n")
    print("\n".join(L))

if __name__ == "__main__":
    main()
