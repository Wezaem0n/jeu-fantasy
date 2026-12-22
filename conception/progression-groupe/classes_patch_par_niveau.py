"""Fil [03] (Provisoire, 10 decembre) : recettes de niveau des 12 classes hors V1, pour le patch.
Meme forme que classes_v1_par_niveau.json (memes regles des 100 niveaux : rang n = niveau D&D n, contenu au niveau
de rang applique au repos long suivant, 1/5 des PV et de la mana par niveau, point d'etape, don de palier et titre).
- 6 classes du SRD (Barbare, Barde, Druide, Moine, Paladin, Ensorceleur) : progression de leur fiche dans l'app, compteurs
  SRD 5.1 (2014) ; sorts prepares au nombre fixe de 2024 comme le Clerc et le Magicien, sorts connus de 2014 comme le Rodeur.
- 6 versions originales de [03] pour les classes sans progression dans l'app (Ingenieur runique, Saigneur, Psion,
  Compagnon : Specialiste, Adepte, Soldat) : voir licences_classes_hors_srd.json. Aucune n'entre en V1.
- Ressources de classe (rages, ki, points de sorcellerie, inspiration) : valeur du niveau D&D, donnee au niveau de rang.
Lancer : python3 classes_patch_par_niveau.py -> classes_patch_par_niveau.json
"""
import json, math, os
ICI = os.path.dirname(os.path.abspath(__file__))
import mana_par_niveau as MP
TITRES = ["Novice", "Aguerri", "Héros local", "Champion", "Héros du royaume", "Maître", "Grand maître", "Légende", "Mythe", "Immortel"]
ASI = {4, 8, 12, 16, 19}

def bandes(n, seuils):          # seuils = [(niveau_min, valeur), ...] croissants
    v = None
    for s, x in seuils:
        if n >= s: v = x
    return v

def pool(L, table_n):
    r = math.ceil(L / 5)
    if r == 1: return table_n(1)
    a, b = table_n(r - 1), table_n(r)
    if a == 0: return b
    return a + (b - a) * (L - 5 * (r - 1)) // 5

def sp_frac(n, div, des_rang1=False):     # mana d'un lanceur partiel : table complete au niveau ceil(n/div)
    if n < 1: return 0
    if div == 1: return MP.SP[n]
    if not des_rang1 and n < 2: return 0
    return MP.SP[math.ceil(n / div)]

CASTER = {  # nom -> (diviseur, magie des le rang 1)
    "Barde": (1, True), "Druide": (1, True), "Ensorceleur": (1, True), "Paladin": (2, True),
    "Ingénieur runique": (2, True), "Psion": (1, True), "Compagnon : Adepte": (3, True)}

PREP_2024 = {"Druide": [4, 5, 6, 7, 9, 10, 11, 12, 14, 15, 16, 16, 17, 17, 18, 18, 19, 20, 21, 22],
             "Paladin": [2, 3, 4, 5, 6, 6, 7, 7, 9, 9, 10, 10, 11, 11, 12, 12, 14, 14, 15, 15],
             "Ingénieur runique": [2, 3, 4, 5, 6, 6, 7, 7, 9, 9, 10, 10, 11, 11, 12, 12, 14, 14, 15, 15]}
CONNUS_2014 = {"Barde": [4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 15, 15, 16, 18, 19, 19, 20, 22, 22, 22],
               "Ensorceleur": [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 13, 14, 14, 15, 15, 15, 15],
               "Psion": [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 13, 14, 14, 15, 15, 15, 15],
               "Compagnon : Adepte": [1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 10]}
TOURS = {"Barde": [(1, 2), (4, 3), (10, 4)], "Druide": [(1, 2), (4, 3), (10, 4)], "Ensorceleur": [(1, 4), (4, 5), (10, 6)],
         "Ingénieur runique": [(1, 2), (10, 3), (14, 4)], "Psion": [(1, 3), (4, 4), (10, 5)], "Compagnon : Adepte": [(1, 2), (6, 3), (14, 4)]}

def ressources(nom, n):
    if nom == "Barbare":
        return {"rages": "illimitées" if n == 20 else bandes(n, [(1, 2), (3, 3), (6, 4), (12, 5), (17, 6)]),
                "degats_rage": bandes(n, [(1, 2), (9, 3), (16, 4)]), "critique_brutal_des": bandes(n, [(1, 0), (9, 1), (13, 2), (17, 3)])}
    if nom == "Barde":
        return {"inspiration_de": bandes(n, [(1, "d6"), (5, "d8"), (10, "d10"), (15, "d12")]),
                "inspiration_recharge": "repos court" if n >= 5 else "repos long", "inspiration_utilisations": "modificateur de Charisme (1 au moins)"}
    if nom == "Druide":
        return {"forme_sauvage_fp_max": bandes(n, [(2, "1/4"), (4, "1/2"), (8, "1")]) if n >= 2 else None,
                "forme_sauvage_utilisations": 2 if n >= 2 else 0, "recharge": "repos court"}
    if nom == "Moine":
        return {"ki": n if n >= 2 else 0, "arts_martiaux_de": bandes(n, [(1, "d4"), (5, "d6"), (11, "d8"), (17, "d10")]),
                "deplacement_bonus_cases": bandes(n, [(1, 0), (2, 2), (6, 3), (10, 4), (14, 5), (18, 6)]), "recharge": "repos court"}
    if nom == "Paladin":
        return {"imposition_des_mains_pv": 5 * n, "aura_cases": bandes(n, [(1, 0), (6, 2), (18, 6)]),
                "conduit_divin": 1 if n >= 3 else 0}
    if nom == "Ensorceleur":
        return {"points_sorcellerie": n if n >= 2 else 0, "metamagie_options": bandes(n, [(1, 0), (3, 2), (10, 3), (17, 4)])}
    if nom == "Ingénieur runique":
        return {"runes_actives": bandes(n, [(1, 0), (2, 2), (5, 3), (9, 4), (13, 5), (17, 6)]) + (2 if n >= 18 else 0),
                "runes_connues": bandes(n, [(1, 0), (2, 4), (5, 5), (9, 6), (13, 7), (17, 8)]), "harmonisations_max": 4 if n >= 14 else 3}
    if nom == "Saigneur":
        return {"lame_saignante_de": bandes(n, [(1, "d6"), (6, "d8"), (12, "d10"), (18, "2d6")]), "lame_cout_pv": f"{n} (le rang) ; 0 au rang 20" if n < 20 else 0,
                "signes_connus": bandes(n, [(1, 0), (2, 1), (7, 2), (11, 3), (15, 4), (19, 5)])}
    if nom == "Psion":
        return {"revelation_niveau": bandes(n, [(1, None), (11, 6), (13, 7), (15, 8), (17, 9)])}
    if nom == "Compagnon : Spécialiste":
        return {"expertises": 4 if n >= 9 else 2, "coup_precis_des": bandes(n, [(1, "1d6"), (5, "2d6"), (11, "3d6"), (17, "4d6")])}
    if nom == "Compagnon : Soldat":
        return {"second_souffle": 1, "attaques": bandes(n, [(1, 1), (5, 2), (15, 3)])}
    return {}

# Versions originales proposees par [03] (licences_classes_hors_srd.json) pour les classes sans progression dans l'app.
# Elles remplacent les trames du 10 decembre matin, trop proches de produits proteges (noms, capacites, chiffres).
TRAMES = {
    "Ingénieur runique": {"de_vie": 8, "ressource": "mana (demi-lanceur arrondi au-dessus, magie dès le rang 1), Intelligence ; runes d'objet",
        "prog": {1: "Gravure (une rune utilitaire sur un objet : lumière, son, message ou serrure), Incantation", 2: "Runes d'objet (une rune donne à l'objet d'un allié un bonus choisi : +1 CA, +1 attaque, résistance à un élément, vision dans le noir)", 3: "Atelier (choisi à la création) : Rempart, Fondeur ou Graveur de sceaux", 5: "capacité d'atelier (Rempart et Fondeur : attaque supplémentaire ; Graveur : sceau de zone)", 6: "Outils de maître (maîtrise doublée avec les outils)", 7: "Lecture des runes (avantage pour identifier un objet ou un sort ; résistance aux dégâts des pièges)", 9: "capacité d'atelier", 10: "Rune de rempart (une rune active peut être gravée sur un bâtiment de la ville)", 11: "Rune majeure (les runes d'objet peuvent donner +2)", 13: "capacité d'atelier", 14: "Harmonie runique (une harmonisation de plus)", 17: "capacité d'atelier", 18: "Grand graveur (deux runes actives de plus)", 20: "Rune éternelle (une rune devient permanente et ne compte plus ; +2 Int, 22 au plus)"}},
    "Saigneur": {"de_vie": 10, "ressource": "PV (lame saignante, signes du sang)",
        "prog": {1: "Lame saignante (action bonus, payer PV = rang : l'arme fait +1d6 nécrotique ou feu pendant 1 minute), Flair du sang (sent les créatures blessées à 6 cases)", 2: "Style de combat, Signes du sang (réactions payées en PV : entraver, affaiblir, détourner)", 3: "Voie (choisie à la création) : Fer rouge, Veine ou Sang noir", 5: "Attaque supplémentaire", 6: "Lame saignante d8", 7: "capacité de voie ; signe de plus", 9: "Coagulation (regagne Con PV quand il met un ennemi à 0 PV, 1 fois par tour)", 10: "capacité de voie", 11: "Double lame (lame saignante sur deux armes) ; signe de plus", 12: "Lame saignante d10", 13: "Signes renforcés (le DD augmente de 1)", 14: "capacité de voie", 15: "Endurance sanglante (avantage aux sauvegardes de Constitution) ; signe de plus", 17: "capacité de voie", 18: "Lame saignante 2d6", 19: "signe de plus", 20: "Sang souverain (la lame saignante ne coûte plus de PV)"}},
    "Psion": {"de_vie": 8, "ressource": "mana (table d'un lanceur complet), Intelligence ; pouvoirs = sorts sans composantes",
        "prog": {1: "Esprit éveillé (télépathie à 6 cases), Pouvoirs (sorts sans composantes pris dans la liste psychique : enchantement, divination, illusion et sorts de force du Magicien)", 2: "Écran mental (réaction : + Int à une sauvegarde de Sag, Int ou Cha, Int fois par repos long)", 3: "Voie de l'esprit (choisie à la création) : Télépathe, Télékinésiste ou Voyant", 5: "Pouvoirs amplifiés (+ Int aux dégâts d'un tour de magie de la liste)", 6: "capacité de voie", 7: "Pensée claire (avantage contre charmé et effrayé)", 10: "capacité de voie", 11: "Révélation (un sort de niveau 6 de la liste, 1 fois par repos long ; niveau 7 au rang 13, 8 au 15, 9 au 17)", 14: "capacité de voie", 18: "Esprit inébranlable (résistance aux dégâts psychiques)", 20: "Unité de l'esprit (regagne 4 mana au début d'un combat si la réserve est vide)"}},
    "Compagnon : Spécialiste": {"de_vie": 8, "ressource": "aucune",
        "prog": {1: "Expertise (2 compétences), Coup précis (+1d6 une fois par tour avec avantage)", 2: "Ruse (Foncer, Se désengager ou Se cacher en action bonus)", 5: "Esquive instinctive (réaction : dégâts d'une attaque divisés par 2) ; Coup précis 2d6", 7: "Dérobade (aucun dégât sur une sauvegarde de Dex réussie, moitié sur un échec)", 9: "Expertise (2 de plus)", 11: "Talent fiable (un 9 ou moins au d20 compte comme 10 sur une compétence maîtrisée) ; Coup précis 3d6", 15: "Esprit vif (maîtrise des sauvegardes de Sagesse)", 17: "Coup précis 4d6", 18: "Insaisissable (aucune attaque n'a l'avantage contre lui tant qu'il est conscient)", 20: "Coup de chance (transforme un échec en réussite, 1 fois par repos court)"}},
    "Compagnon : Adepte": {"de_vie": 8, "ressource": "mana (tiers de lanceur, magie dès le rang 1) ; liste choisie à l'embauche : Soigneur (Clerc) ou Arcaniste (Magicien)",
        "prog": {1: "Incantation (liste Soigneur ou Arcaniste)", 5: "Tours renforcés (+ caractéristique d'incantation aux dégâts ou aux soins des tours de magie)", 11: "Concentration sûre (avantage aux jets de concentration)", 17: "Sort favori (un sort de niveau 1 sans mana, 1 fois par repos court)"}},
    "Compagnon : Soldat": {"de_vie": 10, "ressource": "Second souffle",
        "prog": {1: "Second souffle, Style de combat", 3: "Critique amélioré (19-20)", 5: "Attaque supplémentaire", 7: "Garde du corps (réaction : désavantage à une attaque contre un allié au contact)", 9: "Indomptable (relance une sauvegarde ratée, 1 fois par repos long)", 11: "Fougue (une action de plus, 1 fois par repos court)", 15: "Attaque supplémentaire (3)", 18: "Survivant (regagne 5 + Con PV au début de son tour s'il a moins de la moitié de ses PV)", 20: "Critique supérieur (18-20)"}},
}

def lignes(nom, prog, de_vie):
    rows = []
    for L in range(1, 101):
        r = math.ceil(L / 5)
        e = {"niveau": L, "rang": r, "maitrise": 2 + (L - 1) // 20}
        if L % 5 == 1:
            e["type"] = "rang"
            cap = prog.get(r, "—")
            if r in ASI and "Amélioration" not in cap:
                cap = (cap + " ; " if cap != "—" else "") + "Amélioration de caractéristiques"
            e["contenu_dnd"] = f"Niveau D&D {r} : {cap}"
            if "Amélioration" in cap:
                e["amelioration"] = "+2 à une caractéristique, +1 à deux, ou un don du SRD" + (" ; ou une Faveur épique" if r == 19 else "")
            e["pv"] = f"d{de_vie} du niveau D&D {r} tiré, 1/5 versé" if r > 1 else f"{de_vie} + Constitution (niveau D&D 1 complet)"
            e["ressources"] = ressources(nom, r)
        elif L % 10 == 0:
            e["type"] = "palier"; e["palier"] = f"don de palier au choix (dons_palier.json) et titre « {TITRES[L // 10 - 1]} »"
        else:
            e["type"] = "etape"; e["etape"] = "1 point d'étape"
        if r > 1 and L % 5 != 1: e["pv"] = f"1/5 du d{de_vie} du rang"
        if r == 1 and L > 1: e["pv"] = "rien (rang 1 déjà complet au niveau 1)"
        if nom in CASTER:
            div, r1 = CASTER[nom]
            e["mana"] = pool(L, lambda n: sp_frac(n, div, r1))
            nr = math.ceil(r / div) if (r1 or r >= 2) else 0
            e["sort_max"] = min(9, (nr + 1) // 2) if nr else 0
        if nom in PREP_2024: e["sorts_prepares"] = PREP_2024[nom][r - 1] if not (nom == "Paladin" and r < 2) else 0
        if nom in CONNUS_2014: e["sorts_connus"] = CONNUS_2014[nom][r - 1]
        if nom in TOURS: e["tours_de_magie"] = bandes(r, TOURS[nom])
        rows.append(e)
    return rows

def main():
    d = json.load(open(os.path.join(ICI, "..", "export", "fiches-app.json")))
    out = {"_statut": "Provisoire (fil [03], 10 décembre) : patch, rien en V1. Les 6 classes SRD suivent leur fiche ; les 6 autres sont des versions originales de [03] (licences_classes_hors_srd.json), sans nom ni texte d'un produit protégé. Rien n'est Validé."}
    for x in d["categories"]["classes"]:
        if x.get("tri") != "patch" or not x["fiche"].get("progression"): continue
        f = x["fiche"]; nom = x["nom"]
        prog = {p["niveau"]: p["capacites"] for p in f["progression"]}
        out[nom] = {"id_fiche": x["id"], "source": "fiche SRD de l'app", "sous_classe": f.get("sous_classe"),
                    "incantation": f.get("incantation", {}).get("type"), "de_vie": f["pv_depart"], "niveaux": lignes(nom, prog, f["pv_depart"])}
    ids = {"Ingénieur runique": "classes-artificier-alchimiste-armurier-artilleur-forgeron-de",
           "Saigneur": "classes-chasseur-de-sang", "Psion": "classes-mystique-psion-version-test"}
    for nom, t in TRAMES.items():
        out[nom] = {"id_fiche": ids.get(nom, "classes-classes-de-comparses-expert-lanceur-de-sorts-guerrie"),
                    "source": "version originale [03] (licences_classes_hors_srd.json), Proposé", "ressource": t["ressource"], "de_vie": t["de_vie"],
                    "niveaux": lignes(nom, t["prog"], t["de_vie"])}
    json.dump(out, open(os.path.join(ICI, "classes_patch_par_niveau.json"), "w"), ensure_ascii=False, indent=1)
    print(len(out) - 1, "classes")
    for nom, v in out.items():
        if nom.startswith("_"): continue
        for L in (1, 11, 96):
            print(nom, json.dumps(v["niveaux"][L - 1], ensure_ascii=False)[:230])

if __name__ == "__main__":
    main()
