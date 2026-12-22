# -*- coding: utf-8 -*-
"""[05] Mode nomade (V1) : decision d'Alexandre du 15 dec. (Validee) : au debut de la partie, le joueur peut choisir de jouer sans ville.
Ecrit nomade_v1.json. Principe : aucun systeme nouveau ; le nomade utilise les lieux PNJ deja generes (villages, plaque tournante,
villes de faction, grands temples). Regles Proposees ([05], 15 dec.) ; recrutement a confirmer par [03].
Lancer : python3 -I gen_v1l.py"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))

DECISIONS = {
    "nomade": "Valide (Alexandre, 15 dec.) : choix au debut de la partie, jouer sans ville, en monde ouvert.",
    "cite": "Valide (Alexandre, 15 dec.) : la Cite passe au Patch, drapeau cite_v1 desactive en V1.",
    "N1": "Valide (15 dec.) : le nomade peut fonder une ville a tout moment en posant un Feu de camp ; la partie devient normale.",
    "N2": "Valide (15 dec.) : pas d'embuscade a la place des raids ; seules les rencontres normales.",
    "N3": "Valide (15 dec.) : pas de village garanti pres du depart ; la seed decide (meme generation qu'une partie avec ville).",
    "N4": "Valide (15 dec.), elargi le meme jour a tous les modes : la partie est perdue quand tous les heros sont morts, avec ou sans ville.",
}

CODE = {
    "drapeau": "partie.nomade (booleen, choisi a la creation)",
    "ce_qui_change": [
        "pas de ville du joueur : l'ecran de la ville, les chantiers, les impots, la population et les raids de ville ne sont pas crees",
        "le point de depart reste la case de depart ; la generation garde les memes distances (plaque tournante a 8 a 12 cases, etc.)",
    ],
    "ce_qui_ne_change_pas": "combat, progression, rencontres, populations, villages PNJ, villes de faction, marchands, rumeurs, histoires",
}

REGLES = {
    "repos": "Repos long possible partout hors combat, comme pour un groupe en voyage (regles de [01]). Dans un village PNJ non hostile "
             "avec auberge ou taverne : repos sur (pas de rencontre de nuit), payant (Valide le 15 dec.) : 0,5 po par heros et par nuit (Propose).",
    "soins": "Payants (Valide le 15 dec.) : les services de temple des villages et des villes PNJ (sanctuaire, petit temple : prix des fiches batiments). "
             "Restauration superieure et resurrection : seulement dans un grand temple trouve (D-1214, inchange).",
    "recrutement": "Revu le 15 dec. (Alexandre, Valide) : pas de candidat qui apparait chaque semaine. Les compagnons sont des PNJ "
                   "recrutables qui existent sur la carte (pool_pnj ci-dessous) ; on recrute un PNJ deja la. Le reste de la regle [03] tient : "
                   "groupe R1 et R9, prime et salaire, 1 action, solde impayee.",
    "mort_du_heros": "Valide (Alexandre, 15 dec., remplace R12 et R13 dans tous les modes) : il n'y a pas de nouveau heros ; le groupe, c'est "
                     "le heros principal et ses compagnons. Un mort reste mort jusqu'a ce qu'on le ressuscite (jamais automatiquement) ; la "
                     "partie est perdue quand tous les heros sont morts, avec ou sans ville. Resurrection : seulement dans un grand temple trouve (D-1214).",
    "vente": "Chez les marchands des villages, de la plaque tournante et des villes de faction, avec leur bourse (5.8) : c'est la vraie "
             "limite du nomade. Objets magiques : rachat seulement la ou il y a une tour de mage ou une academie (villes de faction, "
             "siege de l'Academie des mages).",
    "stockage": "Revu le 15 dec. (Alexandre, Valide) : pas de poids ni de chariot. Chaque heros a un sac a emplacements (sacs ci-dessous) ; "
                "certains objets ont l'attribut « encombrant » et ne se portent pas.",
    "raids": "Pas de raid de ville (il n'y a pas de ville). Les rencontres et les histoires de [04] continuent comme avant.",
    "tribut": "Pas de tribut de raid. Pas de tribut verse par les villages (il faut une garnison du joueur). Les primes et les missions de "
              "faction restent la source d'or reguliere.",
    "caravane": "Pas de caravane de luxe : elle part de la ville du joueur.",
    "or_de_fin": "Sans chantiers ni entretien, l'or s'accumule ; restent comme puits : objets magiques (academie, tres rares), compagnons, "
                 "services de temple et resurrection.",
}

POOL_PNJ = {
    "statut": "Principe Valide (Alexandre, 15 dec.) ; chiffres Proposes par [05] et [03]",
    "depart": "A la generation, apres les villages : 1 PNJ recrutable par village PNJ non hostile avec auberge ou taverne, 2 a la plaque "
              "tournante, 3 par ville de faction non hostile. Classe et espece V1 au hasard, coherentes avec le lieu (espece du village, "
              "classe de la faction pour 1 sur 3). Niveau de depart : marche (0,5 a 1,0) x niveau_normal(0), regle R2 de [03].",
    "progression": "Chaque PNJ garde son facteur de marche m tire a sa creation ; a l'aube du 1er du mois, son niveau devient "
                   "max(niveau actuel ; m x niveau_normal(jour)). Rien a simuler de plus : il progresse comme le monde.",
    "arrivees": "Avec [03] (15 dec., detail dans progression-groupe/pnj_aventuriers.json) : 1 arrivee par mois pour 5 lieux non hostiles "
                "(au moins 1 par mois), dans un lieu a 40 cases ou moins ; m tire comme au depart (0,5 a 1,0, et 1,2 une fois sur 10) ; "
                "1 arrivee sur 4 vient chercher le groupe : niveau max(racine(L^2 - 670) ; m x niveau_normal) (plancher E5). Au plus 3 PNJ "
                "non recrutes par lieu ; au-dela, le plus ancien part. Une fois recrute, le rattrapage x3 (R3) s'applique jusqu'au niveau moyen du groupe.",
    "visibles": "Un PNJ recrutable se voit en entrant dans son lieu (liste « Aventuriers presents » de l'auberge, du temple ou de la caserne) ; "
                "les rumeurs (ligne nomme) peuvent en signaler un de haut niveau.",
    "lien_rivaux": "Les aventuriers rivaux de [04] peuvent etre tires dans ce meme pool (a voir avec [04]).",
    "question_ville": "Ce pool peut remplacer l'arrivee des compagnons de la partie avec ville (1d3 candidats par semaine a l'auberge) : "
                      "l'auberge de la ville du joueur attirerait alors 1 PNJ du pool par semaine, qui vient s'y installer. "
                      "Valide (Alexandre, 15 dec.) : une seule regle pour les deux modes ; l'auberge de la ville attire chaque semaine le PNJ du pool le plus "
                      "proche a 40 cases ou moins, qui vient s'y installer ; le pool remplace R2 et les candidats d'auberge.",
}

SACS = {
    "statut": "Principe Valide (Alexandre, 15 dec.) ; gamme de [00] (equilibrage laisse par Alexandre), Proposee",
    "emplacements": {"sans sac": 6, "besace (1 po)": 12, "sac a dos (2 po)": 20,
                     "grand sac de voyage (25 po, marchand de Bourg ou plus)": 28, "sac sans fond (peu commun, 400 po)": 40,
                     "havresac magique (rare, 4 000 po)": 60},
    "un_seul_sac": "Un seul sac par heros (compagnons compris). L'or n'a pas de limite.",
    "equipe": "Ce qui est equipe (armure, armes en main, bouclier, cape, bottes, anneaux, etc.) ne prend pas de place dans le sac.",
    "piles": "Les objets identiques s'empilent : 10 potions, 10 parchemins, 20 munitions ou 20 unites de ressource par emplacement ; "
             "les pieces d'or ne prennent pas de place.",
    "encombrant": "Attribut encombrant = vrai : ne se range pas dans un sac (coffre, statue, armure de geant, tonneau, ressource de chantier "
                  "en vrac au-dela d'une pile). On le vend sur place, on le laisse (marque sur la carte, recuperable) ou une ville le stocke.",
    "ville": "Avec une ville, ses stocks gardent les ressources et le butin depose ; le sac ne sert qu'en route.",
}

OPTIONS = []  # N1 a N4 tranchees par Alexandre le 15 dec. (cle decisions)

if __name__ == "__main__":
    json.dump({"statut": "Decisions Validees ; regles Proposees ([05] et [03], 15 dec.)",
               "decisions": DECISIONS, "code": CODE, "regles": REGLES, "pool_pnj": POOL_PNJ, "sacs": SACS, "options_pour_alexandre": OPTIONS},
              open(os.path.join(HERE, "nomade_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("nomade_v1.json :", len(REGLES), "regles,", len(OPTIONS), "options")
