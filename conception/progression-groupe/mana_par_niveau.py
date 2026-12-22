"""Fil [03] (Provisoire) : reserve de mana et niveau de sort maximum sur les 100 niveaux.
Regles appliquees (Regles du jeu) : mana = points de sort D&D (variante du Guide du maitre, Valide) ;
rang n = niveau D&D n ; le niveau de rang (1, 6, 11, ...) donne le contenu D&D du niveau n (sort maximum) ;
chaque niveau donne 1/5 de la mana du rang, arrondi en dessous, pour retomber exactement sur D&D en fin de rang ;
les niveaux 1 a 5 valent tous le niveau D&D 1 (Propose) ; de meme, le premier rang ou une classe
recoit de la mana la donne en entier (demi-lanceur au rang 2), pour qu'elle puisse lancer son premier sort.
Lanceurs complets (Magicien, Clerc, Druide, Barde, Ensorceleur) : table D&D du niveau n.
Demi-lanceurs (Paladin, Rodeur) : table d'un lanceur complet de niveau ceil(n/2), des le niveau D&D 1 (D&D 2024, Valide le 10 decembre).
Occultiste : magie de pacte, voir Classes, energie et mana (hors de cette table).
Lancer : python3 mana_par_niveau.py  -> ecrit mana_par_niveau.json
"""
import json, math, os
SP = {0: 0, 1: 4, 2: 6, 3: 14, 4: 17, 5: 27, 6: 32, 7: 38, 8: 44, 9: 57, 10: 64,
      11: 64, 12: 64, 13: 64, 14: 64, 15: 64, 16: 64, 17: 64, 18: 71, 19: 71, 20: 71}
# Plafond V1 (Alexandre, 14 decembre, Valide) : sorts limites au niveau 5. La reserve ne compte que les emplacements
# de niveau 1 a 5 de D&D (64 des le rang 10, 71 aux rangs 18 a 20 avec le 3e emplacement de niveau 5).
SMAX = {n: min(5, (n + 1) // 2) for n in range(1, 21)}  # niveau de sort max d'un lanceur complet

def demi(n):
    return math.ceil(n / 2)   # D&D 2024 : magie des le niveau 1

def pool(L, table_n):
    r = math.ceil(L / 5)
    if r == 1:
        return table_n(1)
    k = L - 5 * (r - 1)
    a, b = table_n(r - 1), table_n(r)
    if a == 0:          # premier rang de magie (demi-lanceur au rang 2) : tout d'un coup, comme le niveau 1
        return b
    return a + (b - a) * k // 5

def row(L):
    r = math.ceil(L / 5)
    return {"niveau": L, "rang": r,
            "complet": {"mana": pool(L, lambda n: SP[n]), "sort_max": SMAX[r]},
            "demi": {"mana": pool(L, lambda n: SP[demi(n)]), "sort_max": SMAX[demi(r)] if demi(r) else 0}}

if __name__ == "__main__":
    t = [row(L) for L in range(1, 101)]
    json.dump(t, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mana_par_niveau.json"), "w"), ensure_ascii=False, indent=1)
    for L in (1, 5, 6, 8, 10, 11, 15, 25, 50, 100):
        x = t[L - 1]; print(L, x["complet"], x["demi"])
