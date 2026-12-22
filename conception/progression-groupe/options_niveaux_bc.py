"""Fil [03] (Provisoire, 10 decembre) : point 1, options B (20 niveaux) et C (40 niveaux) derivees de l'option A.
Principe : l'XP totale, l'XP des monstres et des quetes, la courbe en tours ne changent pas. Seul le decoupage
des niveaux change. Un niveau B = un rang A (5 niveaux A) ; un niveau C = un demi-rang A (2,5 niveaux A, cumul interpole).
Source A : table_xp_a.json (table 1,3 Validee le 1er decembre : [niveau, tours du niveau, XP du niveau, XP cumulee]).
Lancer : python3 options_niveaux_bc.py -> options_niveaux_bc.json
"""
import json, math, os
ICI = os.path.dirname(os.path.abspath(__file__))
import mana_par_niveau as MP
A = json.load(open(os.path.join(ICI, "table_xp_a.json")))
CUM = {r[0]: r[3] for r in A}
TITRES = ["Novice", "Aguerri", "Héros local", "Champion", "Héros du royaume", "Maître", "Grand maître", "Légende", "Mythe", "Immortel"]

def tours_a(x):            # tours cumules pour atteindre le niveau A x (reel), courbe 0,12 (x^2 - 1)
    return 0.12 * (x * x - 1)

def cum_a(x):              # XP cumulee au niveau A reel x, interpolee entre deux niveaux entiers
    i = int(math.floor(x)); f = x - i
    if i >= 100: return CUM[100]
    return round(CUM[i] + f * (CUM[i + 1] - CUM[i]))

def maitrise_dnd(n): return 2 + (n - 1) // 4

def option_b():
    rows = []
    for n in range(1, 21):
        xa = 5 * n - 4
        rows.append({"niveau": n, "niveau_a_equivalent": xa, "xp_cumulee": CUM[xa], "tours": round(tours_a(xa), 1),
                     "type": "rang", "contenu_dnd": n, "pv": "maximum du dé + Con" if n == 1 else "dé de vie entier tiré + Con",
                     "mana_complet": MP.SP[n], "mana_demi": MP.SP[0 if n < 2 else math.ceil(n / 2)],
                     "maitrise": maitrise_dnd(n),
                     "titre": TITRES[n // 2 - 1] if n % 2 == 0 else None})
    return rows

def option_c():
    rows = []
    for m in range(1, 41):
        xa = 1 + 2.5 * (m - 1)
        rang = (m + 1) // 2
        e = {"niveau": m, "niveau_a_equivalent": xa, "xp_cumulee": cum_a(xa), "tours": round(tours_a(xa), 1),
             "rang_dnd": rang, "maitrise": maitrise_dnd(rang)}
        if m % 2 == 1:
            e["type"] = "rang"; e["contenu_dnd"] = rang
            e["pv"] = "moitié du dé de vie du rang (niveau 1 : maximum + Con en entier)"
            e["mana_complet"] = MP.SP[rang] if rang == 1 else MP.SP[rang - 1] + (MP.SP[rang] - MP.SP[rang - 1]) // 2
        else:
            e["type"] = "palier" if m % 4 == 0 else "etape"
            e["pv"] = "moitié du dé de vie du rang" if rang > 1 else "rien (rang 1 complet au niveau 1)"
            e["mana_complet"] = MP.SP[rang]
            if e["type"] == "palier":
                e["palier"] = f"don de palier au choix (dons_palier.json, palier {m // 4}) et titre « {TITRES[m // 4 - 1]} »"
            else:
                e["etape"] = "2 points d'étape"
        rows.append(e)
    return rows

def etirer(rows):           # seuils etires pour finir a 7 678 611 XP (au jour 1 200 comme A)
    f = CUM[100] / rows[-1]["xp_cumulee"]
    for e in rows:
        e["xp_cumulee_etiree"] = round(e["xp_cumulee"] * f)
        x = e["xp_cumulee_etiree"]; L = 1
        while L < 100 and x >= CUM[L + 1]: L += 1
        xa = L if L >= 100 else L + (x - CUM[L]) / (CUM[L + 1] - CUM[L])
        e["tours_etires"] = round(tours_a(xa), 1)
    return round(f, 4)

def main():
    b, c = option_b(), option_c()
    fb, fc = etirer(b), etirer(c)
    out = {
        "_statut": "Provisoire — vérification du point 1 : les options B et C se déduisent de A sans recalcul de l'économie. Rien n'est Validé.",
        "constats": [
            "XP totale : A finit à 7 678 611. B atteint son niveau 20 à " + f"{b[-1]['xp_cumulee']:,}".replace(",", " ") + f" XP (tour {b[-1]['tours']}), là où A atteint le niveau 96 ; C atteint son niveau 40 à " + f"{c[-1]['xp_cumulee']:,}".replace(",", " ") + f" XP (tour {c[-1]['tours']}). En A, le contenu D&D arrive au début du rang et le niveau 100 en clôt la fin ; B et C n'ont pas cette fin de rang. Par défaut on garde la table telle quelle : le niveau maximum arrive un peu plus tôt (vers le jour 1 106 en B, 1 164 en C) et l'XP au-delà ne sert plus. Si Alexandre préfère finir au même jour, les colonnes xp_cumulee_etiree multiplient tous les seuils par " + str(fb).replace(".", ",") + " (B) ou " + str(fc).replace(".", ",") + " (C) : le niveau maximum tombe à 7 678 611 XP, au jour 1 200. Cela suffit ; tout le reste arrive environ 10 % plus tard en B (niveau 10 au jour 280 au lieu de 254) et 3 % plus tard en C. Un étirement par niveau (1 + 99 (n − 1) / 19) donne presque la même chose (niveau 10 au jour 275) : on garde le facteur, plus simple.",
            "XP des monstres, des quêtes, sources (point 3b), R5 (point 4) : inchangées dans les trois options. Seuls les seuils de niveau changent.",
            "Courbe en tours : identique (le niveau B n arrive au tour du niveau A 5n − 4).",
            "Arrivée des compagnons (point 7) : la constante 670 est en niveaux A. En B, utiliser L_A = 5n − 4 pour le calcul puis revenir en B (niveau B = arrondi((L_A + 4) / 5)) ; en C, L_A = 1 + 2,5 (m − 1).",
            "Prix de résurrection (point 8b) et prime (point 9b) : N est le niveau A ; en B et C, on passe par le niveau A équivalent.",
            "classes_v1_par_niveau.json : B = seulement les lignes de rang (1, 6, 11, …), avec le dé de vie et la mana entiers ; C = les lignes de rang plus une ligne paire qui verse l'autre moitié.",
            "dons_palier.json : C garde les 10 paliers (niveaux 4, 8, … 40) ; B n'a plus de don de palier, seulement les titres aux niveaux pairs.",
            "Catalogue d'étapes : A 70 points ; C 20 points (2 par niveau d'étape), plafonds ×20/70 ; B aucun.",
            "ecran_montee_niveau.json : B saute les étapes 6 et 7 (étape et palier) et verse PV et mana entiers ; C verse moitié-moitié.",
            "Bonus de maîtrise : identique au niveau D&D dans les trois options (+2 aux rangs 1 à 4, +3 aux rangs 5 à 8, etc.)."
        ],
        "facteur_etirement": {"B": fb, "C": fc, "drapeau": "prog.niveaux_etires (oui par défaut si B ou C est choisi)"}, "B_20_niveaux": b, "C_40_niveaux": c}
    json.dump(out, open(os.path.join(ICI, "options_niveaux_bc.json"), "w"), ensure_ascii=False, indent=1)
    for r in b[:3] + b[-2:]: print("B", r)
    for r in c[:4] + c[-2:]: print("C", r)

if __name__ == "__main__":
    main()
