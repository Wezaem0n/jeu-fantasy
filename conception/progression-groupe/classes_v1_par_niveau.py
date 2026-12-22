"""Fil [03] (Provisoire) : ce que gagne un heros des 6 classes V1 a chacun des 100 niveaux, en D&D 2024 (SRD 5.2).
Alexandre a choisi « tout en D&D 2024 » le 10 decembre (Valide) : capacites, sous-classes (toutes au niveau D&D 3),
sorts prepares pour toutes les classes, maitrise d'armes, Faveur epique au niveau D&D 19.
Plafond V1 (Alexandre, 14 decembre, Valide) : sorts limites au niveau 5 ; pas d'Arcanum mystique (une manifestation de plus
aux rangs 11, 13, 15, 17) ; Intervention divine superieure remplacee ; les 100 niveaux restent.
Regles des 100 niveaux (Regles du jeu) : rang n = niveau D&D n, contenu au niveau de rang applique au repos long suivant,
1/5 des PV et de la mana par niveau, point d'etape, don de palier et titre aux niveaux 10, 20, ..., 100.
Mana : mana_par_niveau.py (demi-lanceur 2024 : magie des le rang 1). Occultiste : magie de pacte convertie en mana
(emplacements x cout du niveau d'emplacement), rendue au repos court.
Version 2014 (9 decembre) gardee dans le scratchpad de [03] ; elle ne fait plus foi.
Lancer : python3 classes_v1_par_niveau.py  -> classes_v1_par_niveau.json
"""
import json, math, os
ICI = os.path.dirname(os.path.abspath(__file__))
import mana_par_niveau as MP

COUT = {0: 0, 1: 2, 2: 3, 3: 5, 4: 6, 5: 7, 6: 9, 7: 10, 8: 11, 9: 13}
TITRES = ["Novice", "Aguerri", "Héros local", "Champion", "Héros du royaume", "Maître", "Grand maître", "Légende", "Mythe", "Immortel"]
AMELIO = "Amélioration de caractéristiques (ou un don)"

# Capacites D&D 2024 (SRD 5.2) par niveau D&D, en francais. Sous-classe au niveau 3 pour toutes.
PROG = {
 "Guerrier": {1: "Style de combat (don), Second souffle, Maîtrise d'armes (3 armes)", 2: "Fougue (1 fois), Esprit tactique",
   3: "Champion : Critique amélioré (19-20), Athlète remarquable", 4: AMELIO, 5: "Attaque supplémentaire, Changement tactique",
   6: AMELIO, 7: "Champion : Style de combat supplémentaire", 8: AMELIO, 9: "Indomptable (1 fois), Maître tacticien",
   10: "Champion : Guerrier héroïque", 11: "Attaque supplémentaire (3 attaques)", 12: AMELIO, 13: "Indomptable (2 fois), Attaques étudiées",
   14: AMELIO, 15: "Champion : Critique supérieur (18-20)", 16: AMELIO, 17: "Fougue (2 fois), Indomptable (3 fois)",
   18: "Champion : Survivant", 19: "Faveur épique", 20: "Attaque supplémentaire (4 attaques)"},
 "Clerc": {1: "Incantation, Ordre divin (Protecteur ou Thaumaturge)", 2: "Conduit divin (2) : Étincelle divine, Renvoi des morts-vivants",
   3: "Domaine de la Vie : Disciple de la vie, Sorts du domaine, Préservation de la vie", 4: AMELIO, 5: "Renvoi brûlant",
   6: "Vie : Guérisseur béni ; Conduit divin (3)", 7: "Frappes bénies (Frappe divine ou Incantation puissante)", 8: AMELIO,
   10: "Intervention divine", 12: AMELIO, 14: "Frappes bénies améliorées", 16: AMELIO, 17: "Vie : Guérison suprême",
   18: "Conduit divin (4)", 19: "Faveur épique", 20: "Intervention divine sans délai de 7 jours (remplace l'Intervention divine supérieure, plafond V1 : sort de niveau 5 au plus)"},
 "Rôdeur": {1: "Incantation, Ennemi juré (Marque du chasseur toujours préparée, lancers gratuits), Maîtrise d'armes (2 armes)",
   2: "Explorateur habile (Expertise dans 1 compétence, 2 langues), Style de combat (don)", 3: "Chasseur : Savoir du chasseur, Proie du chasseur",
   4: AMELIO, 5: "Attaque supplémentaire", 6: "Itinérance (+2 cases de déplacement, escalade et nage)", 7: "Chasseur : Tactiques défensives",
   8: AMELIO, 9: "Expertise (2 compétences)", 10: "Infatigable", 11: "Chasseur : Proie supérieure", 12: AMELIO,
   13: "Chasseur implacable", 14: "Voile de la nature", 15: "Chasseur : Défense supérieure", 16: AMELIO, 17: "Chasseur précis",
   18: "Sens sauvages", 19: "Faveur épique", 20: "Tueur d'ennemis"},
 "Roublard": {1: "Expertise (2), Attaque sournoise, Argot des voleurs, Maîtrise d'armes (2 armes)", 2: "Ruse",
   3: "Voleur : Mains lestes, Monte-en-l'air ; Visée assurée", 4: AMELIO, 5: "Frappe astucieuse, Esquive instinctive", 6: "Expertise (2 de plus)",
   7: "Évasion, Talent fiable", 8: AMELIO, 9: "Voleur : Discrétion suprême", 10: AMELIO, 11: "Frappe astucieuse améliorée", 12: AMELIO,
   13: "Voleur : Utilisation d'objets magiques", 14: "Frappes sournoises", 15: "Esprit fuyant", 16: AMELIO,
   17: "Voleur : Réflexes de voleur", 18: "Insaisissable", 19: "Faveur épique", 20: "Coup de chance"},
 "Occultiste (Warlock)": {1: "Manifestations occultes (1), Magie de pacte", 2: "Astuce magique ; manifestations (3)",
   3: "Patron Fiélon : Bénédiction du ténébreux, Sorts du Fiélon", 4: AMELIO, 5: "manifestations (5)",
   6: "Fiélon : Chance du ténébreux", 7: "manifestations (6)", 8: AMELIO, 9: "Contacter le patron ; manifestations (7)",
   10: "Fiélon : Résistance fiélonne", 11: "manifestations (8) (remplace l'Arcanum mystique, plafond V1)", 12: AMELIO + " ; manifestations (9)",
   13: "manifestations (10) (remplace l'Arcanum, plafond V1)", 14: "Fiélon : Traversée de l'enfer", 15: "manifestations (12) (dont 1 qui remplace l'Arcanum, plafond V1)",
   16: AMELIO, 17: "manifestations (13) (remplace l'Arcanum, plafond V1)", 18: "manifestations (14)", 19: "Faveur épique", 20: "Maître de l'occulte"},
 "Magicien": {1: "Incantation, Adepte des rituels, Restauration arcanique", 2: "Érudit (Expertise dans 1 compétence de savoir)",
   3: "Évocateur : Savant en évocation, Tour de magie puissant", 4: AMELIO, 5: "Mémoriser un sort", 6: "Évocateur : Sculpter les sorts",
   8: AMELIO, 10: "Évocateur : Évocation renforcée", 12: AMELIO, 14: "Évocateur : Surcharge", 16: AMELIO,
   18: "Maîtrise des sorts", 19: "Faveur épique", 20: "Sorts de prédilection"},
}
PREP = {"Clerc": [4, 5, 6, 7, 9, 10, 11, 12, 14, 15, 16, 16, 17, 17, 18, 18, 19, 20, 21, 22],
        "Magicien": [4, 5, 6, 7, 9, 10, 11, 12, 14, 15, 16, 16, 17, 18, 19, 21, 22, 23, 24, 25],
        "Rôdeur": [2, 3, 4, 5, 6, 6, 7, 7, 9, 9, 10, 10, 11, 11, 12, 12, 14, 14, 15, 15],
        "Occultiste (Warlock)": [2, 3, 4, 5, 6, 7, 8, 9, 10, 10, 11, 11, 12, 12, 13, 13, 14, 14, 15, 15]}
def bandes(n, s):
    v = None
    for a, x in s:
        if n >= a: v = x
    return v
TOURS = {"Clerc": [(1, 3), (4, 4), (10, 5)], "Magicien": [(1, 3), (4, 4), (10, 5)], "Occultiste (Warlock)": [(1, 2), (4, 3), (10, 4)]}
INVOC = [1, 3, 3, 3, 5, 5, 6, 6, 7, 7, 8, 9, 10, 10, 12, 12, 13, 14, 14, 14]   # D&D 2024 + 1 a chaque rang d'Arcanum (11, 13, 15, 17), plafond V1

def compteurs(nom, n):
    if nom == "Guerrier":
        return {"second_souffle": bandes(n, [(1, 2), (4, 3), (10, 4)]), "maitrise_armes": bandes(n, [(1, 3), (4, 4), (10, 5), (16, 6)]),
                "fougue": 2 if n >= 17 else 1 if n >= 2 else 0, "indomptable": bandes(n, [(1, 0), (9, 1), (13, 2), (17, 3)]),
                "attaques": bandes(n, [(1, 1), (5, 2), (11, 3), (20, 4)])}
    if nom == "Clerc":
        return {"conduit_divin": bandes(n, [(1, 0), (2, 2), (6, 3), (18, 4)]), "etincelle_divine_des": bandes(n, [(1, None), (2, "1d8"), (7, "2d8"), (13, "3d8"), (18, "4d8")])}
    if nom == "Rôdeur":
        return {"ennemi_jure_lancers_gratuits": bandes(n, [(1, 2), (5, 3), (9, 4), (13, 5), (17, 6)]), "maitrise_armes": 2,
                "attaques": 2 if n >= 5 else 1, "marque_du_chasseur_de": "d10" if n >= 20 else "d6"}
    if nom == "Roublard":
        return {"attaque_sournoise_des": f"{math.ceil(n / 2)}d6", "maitrise_armes": 2, "expertises": 4 if n >= 6 else 2}
    if nom == "Occultiste (Warlock)":
        return {"manifestations": INVOC[n - 1]}
    if nom == "Magicien":
        return {"grimoire_min": 6 + 2 * (n - 1)}
    return {}

def pacte(n):
    nb = 1 if n == 1 else 2 if n <= 10 else 3 if n <= 16 else 4
    niv = min(5, (n + 1) // 2)
    return nb, niv, nb * COUT[niv]

def mana_occultiste(L):
    r = math.ceil(L / 5)
    if r == 1:
        return pacte(1)[2]
    a, b = pacte(r - 1)[2], pacte(r)[2]
    return a + (b - a) * (L - 5 * (r - 1)) // 5

SOUS_CLASSE = {"Guerrier": "Champion", "Clerc": "Domaine de la Vie", "Rôdeur": "Chasseur", "Roublard": "Voleur",
               "Occultiste (Warlock)": "Patron Fiélon", "Magicien": "Évocateur"}

def main():
    d = json.load(open(os.path.join(ICI, "..", "export", "fiches-app.json")))
    out = {"_statut": "Provisoire (fil [03], 14 décembre) : D&D 2024 (SRD 5.2), choix d'Alexandre du 10 décembre (Validé). Remplace la version 2014 du 9 décembre."}
    for x in d["categories"]["classes"]:
        if x.get("tri") != "v1":
            continue
        f = x["fiche"]; nom = x["nom"]
        prog = PROG[nom]
        typ = f["incantation"]["type"]
        rows = []
        for L in range(1, 101):
            r = math.ceil(L / 5)
            e = {"niveau": L, "rang": r, "maitrise": 2 + max(0, (L - 1) // 20)}
            if L % 5 == 1:
                e["type"] = "rang"
                cap = prog.get(r, "—")
                e["contenu_dnd"] = f"Niveau D&D {r} : {cap}"
                if AMELIO in cap:
                    e["amelioration"] = "+2 à une caractéristique, +1 à deux, ou un don général V1 du SRD 5.2"
                if r == 19:
                    e["amelioration"] = "Faveur épique (don épique du SRD 5.2, +1 à une caractéristique jusqu'à 30)"
                e["pv"] = f"dé de vie du niveau D&D {r} tiré, 1/5 versé" if r > 1 else f"{f['pv_depart']} + Constitution (niveau D&D 1 complet)"
                e["compteurs"] = compteurs(nom, r)
            elif L % 10 == 0:
                e["type"] = "palier"
                e["palier"] = f"don de palier au choix (dons_palier.json) et titre « {TITRES[L // 10 - 1]} »"
            else:
                e["type"] = "etape"
                e["etape"] = "1 point d'étape"
            if r > 1 and L % 5 != 1:
                e["pv"] = "1/5 du dé de vie du rang"
            if r == 1 and L > 1:
                e["pv"] = "rien (rang 1 déjà complet au niveau 1)"
            if typ in ("complete", "demi"):
                m = MP.row(L)[{"complete": "complet", "demi": "demi"}[typ]]; e["mana"] = m["mana"]; e["sort_max"] = m["sort_max"]
            elif typ == "pacte":
                nb, niv, _ = pacte(r)
                e["mana"] = mana_occultiste(L); e["sort_max"] = niv
                e["pacte"] = f"chaque sort se lance au niveau {niv} et coûte {COUT[niv]} mana ; réserve de fin de rang = {nb} x {COUT[niv]}, rendue au repos court"
            if nom in PREP:
                e["sorts_prepares"] = PREP[nom][r - 1]
            if nom in TOURS:
                e["tours_de_magie"] = bandes(r, TOURS[nom])
            rows.append(e)
        out[nom] = {"id_fiche": x["id"], "edition": "D&D 2024 (SRD 5.2)", "sous_classe": SOUS_CLASSE[nom] + " (niveau D&D 3, soit le niveau 11)",
                    "incantation": typ, "niveaux": rows}
    json.dump(out, open(os.path.join(ICI, "classes_v1_par_niveau.json"), "w"), ensure_ascii=False, indent=1)
    for nom, v in out.items():
        if nom.startswith("_"): continue
        for L in (1, 11, 21, 96):
            print(nom, json.dumps(v["niveaux"][L - 1], ensure_ascii=False)[:300])
        print()

if __name__ == "__main__":
    main()
