"""Fil [03] (Provisoire, 10 decembre) : verification des recrues de batiment de [05] (ville-territoire/v1/batiments_fiches_v1.json)
face a R1, R2, R4 (prime a la part), 9b et la solde, et fiches des recrues.
Lancer : python3 recrues_batiments.py -> recrues_batiments.json
"""
import json, os
ICI = os.path.dirname(os.path.abspath(__file__))
XP = {0.125: 25, 0.25: 50, 0.5: 100, 1: 200, 2: 450, 3: 700, 5: 1800, 6: 2300}
def solde_actuelle(fp): return max(2, 1.7 * 1.06 ** (5 * fp))
def solde_proposee(fp): return max(0.5, min(0.02 * XP[fp], 1.7 * 1.06 ** (5 * fp)))
R = lambda x: round(x, 2)
RES0 = {k: 0 for k in ("acide", "contondant", "feu", "force", "foudre", "froid", "necrotique", "perforant", "poison", "psychique", "radiant", "tonnerre", "tranchant")}

def fiche(id_, nom, var_de, fp, ca, pv, dv, att, car, bonus, marche=6, desc="", comp="defensif", init=0, energie=0):
    return {"id": id_, "nom": nom, "variante_de": var_de, "variante": nom, "licence": "srd", "version": "v1", "fp": str(fp) if fp >= 1 else {0.125: "1/8", 0.25: "1/4", 0.5: "1/2"}[fp],
            "xp_donnee": XP[fp], "stats_combat": {"ca": ca, "pv_max": pv, "des_de_vie": dv, "bonus_attaque": bonus, "initiative": init, "energie_max": energie},
            "attaques": att, "caracteristiques": dict(zip(("force", "dexterite", "constitution", "intelligence", "sagesse", "charisme"), car)),
            "mouvement": {"marche": marche, "nage": 0, "vol": 0, "fouissement": 0}, "sens": {"vision": 12, "vision_nuit": 0, "odorat": 0},
            "resistances": dict(RES0), "taille": 1, "type_creature": "humanoide", "rang": "commun", "comportement": comp, "tirage": "plus_moins_2",
            "groupe": {"min": 1, "max": 8}, "description": desc}

def a(nom, mn, mx, portee, t): return {"nom": nom, "min": mn, "max": mx, "portee": portee, "type_degats": t}

SOLDATS = [
 ("caserne", "1d6 par semaine (habitants sans travail)", fiche("soldat_garde", "Garde", "pnj_combattants", 0.125, 16, 11, "2d8+2",
   [a("Lance", 2, 7, 1, "perforant"), a("Lance lancée", 2, 7, 4, "perforant")], (13, 12, 12, 10, 11, 10), 3, desc="SRD 5.1 Garde. Perception +2. Soldat de base de la caserne.")),
 ("caserne", "1d6 par semaine (habitants sans travail)", fiche("soldat_eclaireur", "Éclaireur", "pnj_discrets", 0.5, 13, 16, "3d8+3",
   [a("Épée courte", 3, 8, 1, "perforant"), a("Arc long", 3, 10, 30, "perforant")], (11, 14, 12, 11, 13, 11), 4, init=2,
   desc="SRD 5.1 Éclaireur. Attaques multiples : 2. Perception +5, Discrétion +6, Survie +5 ; ouïe et vue aiguisées. Patrouille et interception.")),
 ("caserne", "1d6 par semaine (habitants sans travail)", fiche("soldat_brute", "Brute", "pnj_combattants", 0.5, 11, 32, "5d8+10",
   [a("Masse", 3, 8, 1, "contondant"), a("Arbalète lourde", 1, 10, 20, "perforant")], (15, 11, 14, 10, 10, 11), 4, comp="agressif",
   desc="SRD 5.1 Malfrat (Thug). Attaques multiples : 2 au corps à corps. Tactique de meute (avantage si un allié est au contact de la cible).")),
 ("caserne (promotion)", "par promotion, pas par recrutement", fiche("soldat_veteran", "Vétéran", "pnj_combattants", 3, 17, 58, "9d8+18",
   [a("Épée longue", 4, 11, 1, "tranchant"), a("Épée courte", 4, 9, 1, "perforant"), a("Arbalète lourde", 2, 11, 20, "perforant")], (16, 13, 14, 10, 11, 10), 5, init=1,
   desc="SRD 5.1 Vétéran (valeurs actuelles de la fiche PNJ combattants). Attaques multiples : 2 épée longue et 1 épée courte. Unité de référence de la garnison Validée.")),
 ("donjon ou petit château", "1d4 par mois", fiche("soldat_chevalier", "Chevalier", "pnj_combattants", 3, 18, 52, "8d8+16",
   [a("Épée à deux mains", 5, 15, 1, "tranchant"), a("Arbalète lourde", 1, 10, 20, "perforant")], (16, 11, 14, 11, 11, 15), 5,
   desc="SRD 5.1 Chevalier. Attaques multiples : 2. Brave (avantage contre la peur). Commandement (1 fois par repos court : +1d4 aux attaques et sauvegardes des alliés à 6 cases, 1 minute). Parade (réaction : +2 CA). Monté avec l'écurie.")),
 ("tour de mage", "1 par mois (proposé, [05] n'a pas fixé la cadence)", fiche("soldat_mage", "Mage", "pnj_mages", 6, 12, 40, "9d8",
   [a("Dague", 3, 6, 1, "perforant"), a("Trait de feu", 2, 20, 24, "feu"), a("Boule de feu", 8, 48, 30, "feu")], (9, 14, 11, 17, 12, 11), 5, comp="prudent", init=2, energie=57,
   desc="SRD 5.1 Mage, lanceur de niveau 9 à l'Intelligence (DD 14, +6) ; mana 57 (points de sort D&D du niveau 9). Sorts : tours de magie trait de feu, lumière, main de mage, prestidigitation ; 1 détection de la magie, armure de mage (CA 15), projectile magique, bouclier ; 2 image miroir, pas brumeux ; 3 contresort, boule de feu, vol ; 4 invisibilité supérieure, tempête de grêle ; 5 cône de froid.")),
]
PATCH = [("arène", "1 par mois (proposé)", fiche("soldat_gladiateur", "Gladiateur", "pnj_combattants", 5, 16, 112, "15d8+45",
   [a("Lance", 6, 16, 1, "perforant"), a("Coup de bouclier", 3, 8, 1, "contondant")], (18, 15, 16, 10, 12, 15), 7, comp="agressif",
   desc="SRD 5.1 Gladiateur. Attaques multiples : 3 lance ou 2 lance et 1 coup de bouclier (renverse, DD 15). Brave, Brute (un dé de plus aux armes). Parade (+3 CA)."))]

def main():
    soldats = []
    for bat, cad, f in SOLDATS + PATCH:
        fp = {"1/8": 0.125, "1/4": 0.25, "1/2": 0.5}.get(f["fp"]) or float(f["fp"]); fp = int(fp) if fp >= 1 else fp
        sa, sp = solde_actuelle(fp), solde_proposee(fp)
        soldats.append({"batiment": bat, "cadence": cad, "tri": "patch" if bat == "arène" else "v1", "solde_actuelle_po_jour": R(sa), "solde_proposee_po_jour": R(sp),
                        "prime_po (10 jours de solde)": R(10 * sp), "po_par_100_points_et_par_jour": R(sp / XP[fp] * 100), "fiche": f})
    out = {
     "_statut": "Provisoire (fil [03], 10 décembre). Vérification des recrues proposées par [05] le 10 décembre et fiches des recrues. Rien n'est Validé.",
     "verifications": [
      {"point": "Catégories (R1)", "etat": "OK", "detail": "Caserne, donjon, tour de mage et arène donnent des soldats (FP fixe, pas de niveau, promotion par points). Auberge, manoir, grand temple et abbaye donnent des compagnons à niveau. Aucune recrue de bâtiment ne crée une 3e catégorie."},
      {"point": "Règle d'arrivée unique (R2, erreur E5)", "etat": "OK avec une précision", "detail": "Tous les compagnons de bâtiment arrivent par R2 : max(√(L̄² − 670), marché), arrondi au plus proche. Le bâtiment ne change que la classe proposée et la cadence, jamais le niveau. Le manoir utilise la variante déjà prévue par R2 (marché × 1,2, d'ordinaire 1 candidat sur 10 en grande ville) : c'est son seul avantage."},
      {"point": "Auberge 1d3 candidats par semaine", "etat": "OK", "detail": "Environ 8 candidats par mois ; le meilleur tirage du mois vaut environ 0,94 × le joueur normal, sous le plafond de R2 (1,0). La règle du jour 1 (1 candidat sûr, un second 1 fois sur 2, niveaux 1 à 3) reste celle de la 1re semaine ; [06] la code déjà ainsi."},
      {"point": "Prime et part (R4, 9b)", "etat": "OK", "detail": "Compagnons de bâtiment : prime max(50 N, 5 N²) à la solde, max(25 N, ⌊2,5 N²⌋) à la part, salaire 3 × 1,06^N po par jour (Validé). Pas de prix spécial par bâtiment."},
      {"point": "Solde des soldats de bas FP", "etat": "à corriger (proposé)", "detail": "Avec le plancher de 2 po, le garde (FP 1/8, 25 points) coûte autant que l'éclaireur ou la brute (FP 1/2, 100 points) : personne ne prendrait de garde. Proposé : solde = max(0,5 ; min(0,02 × XP ; 1,7 × 1,06^(5 × FP))) po par jour. Garde 0,5 po, FP 1/4 1 po, FP 1/2 1,97 po, FP 1 et plus inchangé. La garnison Validée (vétérans, FP 3) ne change pas."},
      {"point": "Classes des compagnons en V1", "etat": "à corriger", "detail": "Paladin et moine sont des classes du patch (classes_patch_par_niveau.json), pas de la V1. Proposé : en V1, le grand temple propose un Clerc (domaine de la Vie) et l'abbaye un Clerc ou un Roublard ; paladin et moine s'ajoutent avec le patch, sans changer la cadence."},
      {"point": "Noble du manoir", "etat": "précisé", "detail": "Ce n'est pas une classe : un compagnon d'une classe V1 tirée (Guerrier, Magicien, Clerc, Roublard, Rôdeur, Occultiste) avec l'historique « noble » (Histoire et Persuasion, un jeu, une langue ; +5 d'affinité de départ avec un héros principal noble). La fiche PNJ civils « noble » (FP 0) reste un habitant."},
      {"point": "Prix de résurrection au grand temple", "etat": "à corriger (étiquette)", "detail": "La fiche du grand temple marque « 500 + 5 × N² » comme Validé. Ce prix est le point 8b, encore ouvert (Proposé, option A, codée en Provisoire par [06]). Résurrection 2 000 + 10 × N² : cohérente (sans limite de 10 jours), Proposée par [05]."},
      {"point": "Résurrection avant le grand temple", "etat": "question pour Alexandre", "detail": "Le petit temple ne lance que des sorts de niveau 1 et 2 ; Rappel à la vie (niveau 5) n'existe qu'au grand temple, ville de niveau 5 (vers le jour 400 au plus tôt). R12 promet une résurrection payée au temple, et [06] suppose le temple de la ville de départ ouvert. Options proposées à [00]."}
     ],
     "question_pour_alexandre": {"question": "Où peut-on payer une résurrection avant le grand temple ?",
        "options": {"A": "Au petit temple, au prix du point 8b (recommandé : tient la promesse de R12 et le code actuel de [06]).",
                    "B": "Seulement au grand temple : pas de résurrection pendant les 400 premiers jours, sauf un clerc de niveau 41 dans le groupe.",
                    "C": "Au petit temple, par un prêtre de passage : prix 8b × 1,5, il arrive en 3 jours (dans les 10 jours de Rappel à la vie)."},
        "recommandation": "A"},
     "compagnons": [
      {"batiment": "auberge", "cadence": "1d3 candidats par semaine (semaine 1 : règle du jour 1)", "classes": "les 6 classes V1, espèces V1", "niveau": "R2", "historique": "tiré"},
      {"batiment": "manoir", "cadence": "1 candidat par mois (proposé)", "classes": "une classe V1 tirée", "niveau": "R2, variante marché × 1,2", "historique": "noble"},
      {"batiment": "grand temple", "cadence": "1 candidat par mois (proposé)", "classes": "V1 : Clerc ; patch : Clerc ou Paladin", "niveau": "R2", "historique": "acolyte"},
      {"batiment": "abbaye", "cadence": "1 candidat par mois (proposé)", "classes": "V1 : Clerc ou Roublard ; patch : Moine", "niveau": "R2", "historique": "acolyte"}],
     "commun_compagnons": {"prime_solde": "max(50 N, 5 N²) po", "prime_part": "max(25 N, ⌊2,5 N²⌋) po", "salaire": "3 × 1,06^N po par jour (Validé)",
        "recrutement": "1 action en ville (gouverner : 1 action = 1 ordre)", "candidat_non_pris": "reste 7 jours, puis part", "affinite_depart": "affinite_compagnons.json"},
     "soldats": soldats}
    json.dump(out, open(os.path.join(ICI, "recrues_batiments.json"), "w"), ensure_ascii=False, indent=1)
    for s in soldats: print(s["fiche"]["nom"], s["fiche"]["fp"], s["solde_actuelle_po_jour"], s["solde_proposee_po_jour"], s["po_par_100_points_et_par_jour"])

if __name__ == "__main__":
    main()
