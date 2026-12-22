# -*- coding: utf-8 -*-
"""[05] Religions et resurrection (V1), apres la decision d'Alexandre du 14 dec. (D-1214-RESU-TEMPLES).
Ecrit religions_v1.json. Lancer : python3 -I gen_v1k.py

Decision (Validee) : les religions existent dans le monde depuis longtemps ; leurs grands temples se trouvent en explorant.
Un heros qui suit une religion existante ne peut etre ressuscite qu'en trouvant un grand temple. Un joueur qui fonde son
propre culte ressuscite dans les grands temples qu'il construit. Le reste est Propose ([05], 14 dec.)."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))

DECISION = {
    "id": "D-1214-RESU-TEMPLES", "statut": "Valide (Alexandre, 14 dec.)",
    "texte": "Les religions sont installees depuis longtemps et on trouve leurs grands temples en explorant. Suivre une religion existante : "
             "resurrection uniquement dans un grand temple trouve. Fonder son culte : resurrection dans les grands temples qu'on construit.",
    "remplace": "la question « ou ressusciter avant le grand temple » (option petit temple ecartee)",
}

RELIGIONS_V1 = [
    {"id": "eglise_de_la_lumiere", "nom": "Eglise de la Lumiere", "faction": "eglise_de_la_lumiere", "attitude_depart": "amical",
     "grands_temples": [
         {"ou": "siege de l'Eglise (sa ville de depart, type siege)", "regle_placement": "placement_villes_faction"},
         {"ou": "capitale du Royaume des Hommes", "regle_placement": "dans la ville, si elle est sur la carte"},
         {"ou": "capitale des Clans nains", "regle_placement": "dans la ville, si elle est sur la carte"},
     ],
     "resurrection": "rappel a la vie (R13) et resurrection, prix du grand temple"},
    {"id": "cercle_druidique", "nom": "Cercle druidique", "faction": "cercle_druidique", "attitude_depart": "indifferent",
     "grands_temples": [
         {"ou": "siege du Cercle (cercle de pierres en foret)", "regle_placement": "placement_villes_faction"},
         {"ou": "un cercle de pierres isole en foret ou en collines, sans ville", "regle_placement": "lieu de case, a 12 cases ou plus de toute ville"},
     ],
     "resurrection": "reincarnation (sort druidique de niveau 5) au prix du rappel a la vie ; le heros revient dans une espece tiree au d100 (D&D)"},
]
HORS_V1 = {
    "legion_des_morts": "hostile : ses temples ne ressuscitent pas (ils relevent les morts en morts-vivants) ; lieux de quete",
    "autres": "une religion par faction (nains, elfes, orcs, etc.) reste apres la V1, comme deja note",
}

REGLES = {
    "suivre": "Le joueur choisit sa voie au premier Petit temple qu'il construit : suivre une religion V1 deja decouverte (rencontree "
              "ou dont un grand temple a ete vu), ou fonder son culte (il le nomme). Avant ce choix, le joueur n'a pas de religion.",
    "fidele": "Fidele d'une religion existante : le Grand temple de sa propre ville soigne et restaure (restauration superieure), mais ne "
              "ressuscite pas (Q3 Validee par Alexandre le 14 dec.). La resurrection se fait dans un grand temple trouve sur la carte.",
    "culte": "Culte du joueur : chaque Grand temple que le joueur construit ressuscite, aux prix habituels. Les religions existantes "
             "perdent 1 cran d'attitude envers lui (amical -> indifferent), une seule fois.",
    "autre_religion": "Q1 Validee par Alexandre le 14 dec. : un fidele peut etre ressuscite dans le grand temple d'une autre religion, "
                      "au prix +50 %, si l'attitude de cette religion envers lui est indifferent ou mieux.",
    "sans_religion": "Valide par Alexandre le 14 dec. : un heros sans religion n'est jamais ressuscite. En echange, il aura un avantage "
                     "propre (options de [04] chiffrees par [05], cle sans_religion_options, carte a venir).",
    "corps": "Le corps doit etre porte jusqu'au grand temple : 10 jours au plus pour le rappel a la vie (D&D), sans limite pour la "
             "resurrection et la reincarnation. Un corps porte est encombrant (pas dans un sac) : il occupe un compagnon vivant, ou une ville le garde. "
             "Jamais de resurrection automatique ; la partie est perdue quand tous les heros sont morts (15 dec.).",
    "prix": "rappel a la vie 500 + 5 x N^2 po (Valide par Alexandre le 15 dec., point 8b) ; resurrection 2 000 + 10 x N^2 po (Propose) ; diamant compris.",
    "placement": "Q2 Validee par Alexandre le 14 dec. : pas de distance garantie, la seed decide ; precision du 14 dec. : la carte doit "
                 "« ressembler a quelque chose ». Les grands temples suivent donc les villes : siege de l'Eglise a 6 a 24 cases de la capitale "
                 "des Hommes, capitale des Hommes et capitale naine sur leurs foyers (placement_villes_faction), siege druidique sur le foyer "
                 "du Cercle en foret, cercle de pierres isole en foret ou en collines a 12 cases ou plus de toute ville. Mesure refaite avec ces "
                 "regles ([05], 20 000 tirages, biomes supposes disponibles) : le plus proche est a 27 cases en mediane ; au-dela de 24 cases "
                 "pour 65 % des seeds, de 30 cases pour 40 %, de 40 cases pour 10 %. Le cercle isole est le plus proche 1 fois sur 4.",
    "decouverte": "Un grand temple est un lieu visible (dd_cache 0) quand il est a portee ; la Bibliotheque, l'auberge (ligne « nomme ou lieu ») "
                  "et les pretres des petits temples PNJ peuvent en donner la direction.",
    "sort_du_groupe": "Le sort Retour a la vie (niveau 3, dans la minute qui suit la mort) d'un clerc du groupe reste possible partout : "
                      "a confirmer par [02] et [03].",
}

# Chiffrage [05] revu le 15 dec. avec la mesure de [02] (combat/v1/resultats_volonte_farouche.txt) : en « Mort rare », la mortalite
# des rencontres conformes est d'environ 0,1 pour 1 000 (un heros a 0 PV est stable ; on ne meurt que par degats massifs ou par
# les 6 grands monstres qui achevent). ~960 rencontres -> ~0,1 mort par partie pour le groupe, ~0,025 par heros ; perte attendue
# sans resurrection ~0,025 x 1 = 0,025 « carriere de heros » (15 dec. : plus de heros de remplacement, R12 et R13 remplacees ; le mort est perdu). Le cout de « jamais ressuscite » est donc tres faible en moyenne
# (mais brutal quand il tombe) : l'avantage du sans-religion doit rester modeste.
SANS_RELIGION_OPTIONS = [
    {"id": "heritage", "de": "[04]", "regle": "(ancienne version : le suivant heritait de 40 % de l'XP) ; il n'y a plus de heros de remplacement "
     "depuis le 15 dec. Variante possible : a sa mort, les compagnons survivants se partagent 40 % de son XP et il legue un objet porte",
     "mesure": "ne joue que si le heros meurt : gain attendu tres faible ; adoucit le coup quand il tombe",
     "avis_05": "a reformuler par [04] dans sa variante « les survivants heritent »"},
    {"id": "esprit_libre", "de": "[04]", "regle": "avantage aux sauvegardes contre charme et peur, et contre les sorts des pretres et paladins ennemis",
     "mesure": "petit gain permanent, du niveau d'un trait d'espece (comme l'ascendance feerique des elfes)",
     "avis_05": "a la bonne taille face a un cout de 0,02 carriere ; recommande avec l'heritage"},
    {"id": "volonte_farouche", "de": "[04]", "regle": "1 fois entre deux repos longs, tombe a 1 PV au lieu de 0",
     "mesure": "[02] : morts evitees ~0 (Mort rare) ; victoires +10 points en moyenne, +15 a +30 aux entrees d'anneau",
     "avis_05": "beaucoup trop fort pour ce que coute l'absence de resurrection, et ne baisse pas les morts : a ecarter, ou a reduire "
                "a 1 fois par semaine de jeu"},
]
RECOMMANDATION_SANS_RELIGION = ("Valide par Alexandre le 15 dec. : Heritage (les compagnons survivants se partagent 40 % de l'XP du mort, "
                                "et il legue un objet porte) + Esprit libre (avantage aux sauvegardes contre le charme, la peur et les sorts des "
                                "pretres ennemis). Volonte farouche ecartee. Textes : narration/textes/religions_textes.json, cle sans_religion.")

QUESTIONS = [
]

if __name__ == "__main__":
    json.dump({"statut": "Decision Validee ; regles Proposees ([05], 14 dec.)", "decision": DECISION, "religions_v1": RELIGIONS_V1,
               "hors_v1": HORS_V1, "regles": REGLES, "sans_religion_options": SANS_RELIGION_OPTIONS, "sans_religion_decision": RECOMMANDATION_SANS_RELIGION, "questions_alexandre": QUESTIONS},
              open(os.path.join(HERE, "religions_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("religions_v1.json :", len(RELIGIONS_V1), "religions V1,", sum(len(r["grands_temples"]) for r in RELIGIONS_V1), "grands temples a poser")
