# -*- coding: utf-8 -*-
"""[05] Table des rumeurs de l'auberge (V1), a ecrire avec [04] (histoires, textes).
Ecrit rumeurs_v1.json : regles, table d100, ordre de repli quand une ligne n'a pas de cible,
textes modeles (marqueurs du fichier de [04] evenements_textes.json + quelques nouveaux) et cas de test.
Tout est Propose ([05], 10 dec.) ; la ligne « histoire » et les textes sont a relire par [04].
Lancer : python3 -I gen_v1h.py"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))

REGLES = {
    "auberge_ville": "La ville du joueur qui a une Auberge recoit 1 rumeur par semaine, a l'aube du 1er jour de la semaine, "
                     "gratuite, meme sans heros present. Elle va au journal (onglet Rumeurs) et marque la carte.",
    "tournee": "Un heros present a l'auberge peut payer une tournee de 5 po : 1 rumeur de plus, une fois par semaine.",
    "village_pnj": "Un village PNJ qui a une auberge ou une taverne donne 1 rumeur au heros qui y entre, une fois par semaine "
                   "et par village ; les distances se comptent alors depuis ce village.",
    "pas_de_repetition": "Une cible (repaire, nomme, etape d'histoire, evenement, amas) ne sort qu'une fois en rumeur. "
                         "Une rumeur reste au journal avec sa date ; elle passe a « verifiee » quand un heros voit la case ou la cible.",
    "vrai_ou_faux": "Toutes les lignes disent vrai, sauf « fausse piste ». Le joueur ne voit pas la difference avant d'aller voir.",
    "fausse_piste_max": "Au plus 1 fausse piste non verifiee a la fois ; sinon la ligne passe a la suivante.",
    "peu_sur": "Accord [04]-[05] (modifie 4.3 de [04], Propose) : une fausse piste est toujours dite peu sure (« un ivrogne affirme… ») "
               "et ne ment jamais sur la force ni sur la date d'une menace. Pour que la marque ne trahisse pas le faux, un vrai repaire, "
               "un vrai nomme ou un vrai amas sort 1 fois sur 4 avec un texte peu sur (textes « fausse_piste »).",
    "flux": "Tirage dans le flux aleatoire « rumeurs » de la seed (independant des combats et de la carte).",
    "distances": "Comme les rumeurs de [04] (4.3) : proche = 12 cases ou moins (2 anneaux), zone = 12 a 40 cases, loin = plus de 40.",
    "bibliotheque": "Sans lien : la Bibliotheque revele en plus 1 repaire ou nomme par mois, case exacte (fiche batiment).",
}

# d100 : de, categorie, cible, ce qui est revele. Ordre de repli = ordre de la liste (la derniere repart a « commerce »).
TABLE = [
    {"de": "01-20", "id": "repaire", "cible": "le repaire non decouvert le plus proche a 12 cases ou moins de la ville (ex aequo : au hasard)",
     "revele": "l'espece, la taille en mots (quelques-uns : moins de 5 ; une bande : 5 a 12 ; une horde : 13 et plus) et la case a 1 case pres "
               "(la carte marque les 7 cases)", "vrai": True},
    {"de": "21-32", "id": "nomme", "cible": "un individu nomme (rang rare ou boss) a 40 cases ou moins, jamais rencontre, le plus proche d'abord",
     "revele": "son nom, son espece, la zone et la direction ; a 12 cases ou moins, la case a 2 cases pres ; et un trait de sa fiche "
               "(une resistance, une immunite ou une faiblesse, au hasard)", "vrai": True},
    {"de": "33-55", "id": "histoire", "cible": "[04] : la prochaine etape ou le prochain temps fort d'une histoire en cours, a 40 cases ou moins, "
               "dans les 60 jours, dont la rumeur n'est pas encore sortie. Sinon une accroche ([04]) : une histoire dont l'etape 1 tombe dans les 30 jours, "
               "a 40 cases ou moins ; texte « intro » de narration/textes/histoires/<id>.json ; la rumeur ne la fait pas demarrer, "
               "la date vient de la seed (« regarder ne fait pas avancer le monde »). Sinon un evenement du monde a 40 cases ou moins (evenements_textes.json).",
     "revele": "le texte rumeur_30j de l'etape (rumeur_7j si l'etape est a 7 jours ou moins), ou rumeur_zone / rumeur_proche de l'evenement, "
               "sorti en avance", "vrai": True},
    {"de": "56-67", "id": "commerce", "cible": "un village PNJ ou une plaque tournante a 24 cases ou moins, au hasard",
     "revele": "un besoin (une ressource achetee x1,5) ou un surplus (vendue x0,6) dans ce village pendant 14 jours. L'effet est cree au tirage, "
               "il est reel ; 1 seul a la fois par village (textes commerce_besoin ou commerce_surplus)", "vrai": True},
    {"de": "68-80", "id": "menace", "cible": "la source que le prochain raid prendrait (5.5, etape 2) ; sinon une faction hostile a 40 cases ou moins ; "
               "sinon une zone a 12 cases ou moins dont la population depasse 80 % de sa capacite",
     "revele": "la source, sa direction et la chance de raid du mois en mots (faible : moins de 20 % ; reelle : 20 a 35 % ; forte : plus de 35 %) ; "
               "ou les intentions de la faction (son attitude en mots) ; ou « les {espece} sont nombreux »", "vrai": True},
    {"de": "81-90", "id": "fausse_piste", "cible": "un repaire ou un nomme invente, avec le texte de la ligne repaire ou nomme, sur une case "
               "a 12 cases ou moins ou il n'y a rien", "revele": "rien de vrai ; la case est vide quand on y va", "vrai": False},
    {"de": "91-00", "id": "tresor", "cible": "l'amas d'un repaire a 12 cases ou moins (tresor_v1.json), pas encore pille",
     "revele": "la case exacte et l'espece qui le garde (pas la valeur)", "vrai": True},
]
REPLI = "Si la ligne tiree n'a pas de cible, prendre la suivante dans l'ordre de la table ; apres « tresor », reprendre a « commerce ». " \
        "Si aucune ligne n'a de cible (cas d'ecole), texte « rien_de_neuf »."

MARQUEURS_NOUVEAUX = {
    "{case}": "la case, a la precision de la ligne (« pres du gue de {lieu} », « a deux heures au nord du moulin »)",
    "{taille}": "« quelques », « une bande de », « une horde de »",
    "{trait}": "un trait de la fiche du nomme, en mots (« le feu ne le brule pas », « il craint l'argent »)",
    "{besoin}": "« manque de » (besoin) ou « croule sous » (surplus)",
    "{chance}": "« on en parle a peine », « on ferme les volets le soir », « tout le monde en parle »",
}

# Textes : ceux de [04] (narration/textes/rumeurs_auberge_textes.json), relus le 10 dec. ; repris tels quels.
TEXTES_SRC = os.path.join(HERE, "..", "..", "narration", "textes", "rumeurs_auberge_textes.json")
TEXTES = json.load(open(TEXTES_SRC, encoding="utf-8"))["textes_modeles"]

# Cas de test : (d100, cibles disponibles) -> ligne retenue
TESTS = [
    {"id": "R01", "d100": 7, "disponibles": ["repaire", "nomme", "histoire", "commerce", "menace", "tresor"], "attendu": "repaire"},
    {"id": "R02", "d100": 20, "disponibles": ["commerce"], "attendu": "commerce", "note": "repaire vide, nomme vide, histoire vide -> commerce"},
    {"id": "R03", "d100": 33, "disponibles": ["nomme", "commerce"], "attendu": "commerce", "note": "histoire vide -> ligne suivante"},
    {"id": "R04", "d100": 55, "disponibles": ["histoire", "commerce"], "attendu": "histoire"},
    {"id": "R05", "d100": 85, "disponibles": ["repaire", "commerce"], "fausse_piste_active": True, "attendu": "tresor->commerce",
     "note": "1 fausse piste deja active : fausse piste -> tresor (vide) -> commerce"},
    {"id": "R06", "d100": 95, "disponibles": ["repaire", "commerce"], "attendu": "commerce", "note": "tresor vide : repli sur commerce"},
    {"id": "R07", "d100": 100, "disponibles": [], "attendu": "rien_de_neuf"},
    {"id": "R08", "d100": 70, "disponibles": ["menace"], "chance_raid": 0.27, "attendu": "menace", "texte_chance": "on ferme les volets le soir"},
]


def ligne(d):
    for i, l in enumerate(TABLE):
        a, b = l["de"].split("-")
        a, b = int(a), (100 if b == "00" else int(b))
        if a <= d <= b:
            return i


def resoudre(d, dispo, fausse_active=False):
    dispo = set(dispo)
    if not fausse_active:
        dispo.add("fausse_piste")      # une case vide a 12 cases ou moins existe toujours
    i = ligne(d)
    vus = []
    ordre = list(range(i, len(TABLE))) + [3, 4, 5, 6]   # apres tresor : commerce, menace, fausse piste, tresor
    for j in ordre:
        if j in vus:
            continue
        vus.append(j)
        if TABLE[j]["id"] in dispo:
            return [TABLE[k]["id"] for k in vus]
    return [TABLE[k]["id"] for k in vus] + ["rien_de_neuf"]


if __name__ == "__main__":
    # Verification des cas de test (la fausse piste n'est pas comptee comme « disponible » dans R07 : monde vide)
    for t in TESTS:
        fa = t.get("fausse_piste_active", False) or t["id"] == "R07"
        chemin = resoudre(t["d100"], t["disponibles"], fa)
        t["chemin"] = chemin
        obtenu = chemin[-1]
        att = t["attendu"].split("->")[-1]
        assert obtenu == att, (t["id"], chemin)
    total = sum(int(l["de"].split("-")[1].replace("00", "100")) - int(l["de"].split("-")[0]) + 1 for l in TABLE)
    assert total == 100, total
    json.dump({"statut": "Propose ([05] et [04], 10 dec.) ; textes de [04] (rumeurs_auberge_textes.json)",
               "regles": REGLES, "table_d100": TABLE, "repli": REPLI,
               "marqueurs": "ceux de narration/textes/evenements_textes.json ({lieu}, {zone}, {direction}, {espece}, {faction}, {chef}, {ressource}, {jours}) plus :",
               "marqueurs_nouveaux": MARQUEURS_NOUVEAUX, "textes_source": "narration/textes/rumeurs_auberge_textes.json", "textes_modeles": TEXTES, "tests": TESTS},
              open(os.path.join(HERE, "rumeurs_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("rumeurs_v1.json :", len(TABLE), "lignes,", len(TESTS), "tests OK")
    for t in TESTS:
        print(" ", t["id"], t["d100"], "->", " > ".join(t["chemin"]))
