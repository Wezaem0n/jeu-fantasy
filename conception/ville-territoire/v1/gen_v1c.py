# -*- coding: utf-8 -*-
"""[05] Tresor des rencontres et objets de base V1 (pour [06], PR #9).
Ecrit tresor_v1.json et objets_base_v1.json dans ce dossier. Lancer : python3 -I gen_v1c.py
Propose / Provisoire sauf mention."""
import json
import os
import sys
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
import sim_population as S   # noqa: E402

# T(p) : tresor D&D moyen par rencontre (amas reparti + 25 % de tresor individuel), deja utilise par 5.10 et les briques de quetes
PALIERS = {1: dict(anneaux=[1, 2], niveaux="1-20", dd="1-4", T=24),
           2: dict(anneaux=[3, 4, 5], niveaux="21-50", dd="5-10", T=238),
           3: dict(anneaux=[6, 7, 8], niveaux="51-80", dd="11-16", T=641),
           4: dict(anneaux=[9, 10], niveaux="81-100", dd="17-20", T=4625)}
OBJETS_MAGIQUES = {1: (0.25, "commun"), 2: (0.40, "commun ou peu commun"), 3: (0.50, "peu commun ou rare"),
                   4: (0.60, "rare ou tres rare")}
VALEUR_RARETE = {"commun": 100, "peu commun": 400, "rare": 4000, "tres rare": 40000}   # D&D 2024


def palier(p):
    return next(k for k, v in PALIERS.items() if p in v["anneaux"])


def xp_ref():
    """XP bruts moyens d'une rencontre moyenne ou difficile pour 4 heros au milieu de chaque anneau (regle « variantes », E4)."""
    S.AGES.update(S.AGES_E4)
    mv = S.avec_variantes(S.load_e4())
    out = {}
    for p in range(1, 11):
        enc = S.encounters(mv, p, 4, "variantes")
        out[p] = sum(e["raw"] for e in enc) / len(enc)
    return out


def slug(s):
    s = unicodedata.normalize("NFD", s).encode("ascii", "ignore").decode().lower()
    return "".join(c if c.isalnum() else "_" for c in s).strip("_").replace("__", "_")


# ---------------- Objets de base (SRD 2014, valeurs D&D) ----------------
# nom, famille app, CA, dex_max (None = complet, 0 = aucun), prix po, poids kg, Force requise, desavantage Discretion, type
ARMURES = [
    ("Armure matelassée", "armure_cuir", 11, None, 5, 4, 0, True, "legere", "tissus"),
    ("Armure de cuir clouté", "armure_cuir", 12, None, 45, 6.5, 0, False, "legere", "cuir_fourrure_peau"),
    ("Armure de peau", "armures_intermediaires", 12, 2, 10, 6, 0, False, "intermediaire", "cuir_fourrure_peau"),
    ("Armure d'écailles", "armures_intermediaires", 14, 2, 50, 22.5, 0, True, "intermediaire", "acier"),
    ("Cuirasse", "armures_intermediaires", 14, 2, 400, 10, 0, False, "intermediaire", "acier"),
    ("Demi-plate", "armures_intermediaires", 15, 2, 750, 20, 0, True, "intermediaire", "acier"),
    ("Broigne", "armures_lourdes", 14, 0, 30, 20, 0, True, "lourde", "acier"),
    ("Clibanion", "armures_lourdes", 17, 0, 200, 30, 15, True, "lourde", "acier"),
    ("Harnois", "armures_lourdes", 18, 0, 1500, 32.5, 15, True, "lourde", "acier"),
]
# nom, famille app, prix po, poids kg, categorie, empilable, charges, effet
OBJETS = [
    ("20 flèches", "consommables", 1, 0.5, "munition", 20, 0, "Munitions d'arc"),
    ("20 carreaux", "consommables", 1, 0.75, "munition", 20, 0, "Munitions d'arbalète"),
    ("20 billes de fronde", "consommables", 0.04, 0.75, "munition", 20, 0, "Munitions de fronde"),
    ("Ration (1 jour)", "consommables", 0.5, 1, "consommable", 10, 0, "Nourriture d'une journée ; 1 nourriture du stock = 1 ration"),
    ("Antitoxine", "consommables", 50, 0, "consommable", 5, 1, "Avantage aux jets de sauvegarde contre le poison pendant 1 heure"),
    ("Eau bénite (flasque)", "consommables", 25, 0.5, "consommable", 5, 1, "2d6 dégâts radiants à un fiélon ou un mort-vivant"),
    ("Feu alchimique (flasque)", "consommables", 50, 0.5, "consommable", 5, 1, "1d4 dégâts de feu par tour jusqu'à extinction (DD 10)"),
    ("Huile (flasque)", "consommables", 0.1, 0.5, "consommable", 10, 1, "Lanterne 6 heures, ou 5 dégâts de feu si enflammée au sol"),
    ("Torche", "outils_et_kits", 0.01, 0.5, "outil", 10, 0, "Lumière vive 6 m pendant 1 heure"),
    ("Lanterne à capuchon", "outils_et_kits", 5, 1, "outil", 1, 0, "Lumière vive 9 m, 6 heures par flasque d'huile"),
    ("Corde de chanvre (15 m)", "outils_et_kits", 1, 5, "outil", 1, 0, "Escalade, liens"),
    ("Corde de soie (15 m)", "outils_et_kits", 10, 2.5, "outil", 1, 0, "Escalade, liens"),
    ("Grappin", "outils_et_kits", 2, 2, "outil", 1, 0, "Escalade"),
    ("Pied-de-biche", "outils_et_kits", 2, 2.5, "outil", 1, 0, "Avantage aux tests de Force pour forcer"),
    ("Kit de soins", "outils_et_kits", 5, 1.5, "outil", 1, 10, "Stabilise une créature à 0 PV sans test de Médecine"),
    ("Kit d'escalade", "outils_et_kits", 25, 6, "outil", 1, 0, "Ne tombe pas de plus de 7,5 m"),
    ("Besace", "outils_et_kits", 1, 1, "outil", 1, 0, "Sac : 12 emplacements (un seul sac par heros)"),
    ("Sac à dos", "outils_et_kits", 2, 2.5, "outil", 1, 0, "Sac : 20 emplacements (un seul sac par heros)"),
    ("Grand sac de voyage", "outils_et_kits", 25, 4, "outil", 1, 0, "Sac : 28 emplacements ; marchand de Bourg ou plus"),
    ("Sac de couchage", "outils_et_kits", 1, 3.5, "outil", 1, 0, "Repos en camp"),
    ("Tente (2 places)", "outils_et_kits", 2, 10, "outil", 1, 0, "Repos en camp"),
    ("Outre", "outils_et_kits", 0.2, 2.5, "outil", 1, 0, "Eau d'une journée"),
    ("Carquois", "outils_et_kits", 1, 0.5, "outil", 1, 0, "Contient 20 flèches"),
    ("Outils d'herboriste", "outils_et_kits", 5, 1.5, "outil", 1, 0, "Récolte d'herbes, potion de soins au camp (5.7)"),
    ("Outils de forgeron", "outils_et_kits", 20, 4, "outil", 1, 0, "Fabriquer et réparer le métal (5.7)"),
    ("Outils de menuisier", "outils_et_kits", 8, 3, "outil", 1, 0, "Fabriquer le bois (5.7)"),
    ("Outils d'alchimiste", "outils_et_kits", 50, 4, "outil", 1, 0, "Fabriquer les potions (5.7)"),
    ("Outils de tanneur", "outils_et_kits", 5, 2.5, "outil", 1, 0, "Fabriquer le cuir (5.7)"),
]


def armure_fiche(a):
    nom, fam, ca, dex, prix, poids, force, desav, typ, mat = a
    dex_txt = "+ Dex complet" if dex is None else ("+ Dex (max 2)" if dex == 2 else "sans Dex")
    pre = {"legere": "maîtrise des armures légères", "intermediaire": "maîtrise des armures intermédiaires",
           "lourde": "maîtrise des armures lourdes"}[typ] + (f", Force {force}" if force else "")
    return {"id": "equipement-" + slug(nom), "nom": nom, "sous_categorie": "Équipement", "licence": "srd", "tri": "v1",
            "famille_app": fam, "catalogue": {"Statut": "[SRD]", "Proposé par": "[05], 10 déc."},
            "fiche": {"bonus": {k: 0 for k in ("charisme", "constitution", "dexterite", "force", "intelligence", "sagesse")},
                      "ca": ca, "dex_max": dex, "force_requise": force, "categorie": "armure", "charges": 0, "competence": "",
                      "description": f"{nom} D&D : CA {ca} {dex_txt}" + (", désavantage en Discrétion" if desav else "") +
                                     (f", Force {force} requise (sinon −2 cases de déplacement)" if force else "") + ".",
                      "duree": 0, "effet": "", "empilable": 1, "emplacement": "torse", "enchantement": 0, "id": slug(nom),
                      "licence": "srd", "materiau": mat, "nom": nom,
                      "penalites": {"deplacement": 0, "discretion": -5 if desav else 0}, "poids": poids, "prerequis": pre,
                      "prix": prix, "rarete": "commune", "rechargeable": False, "type_armure": typ, "version": "v1"}}


def objet_fiche(o):
    nom, fam, prix, poids, cat, emp, ch, eff = o
    return {"id": "equipement-" + slug(nom), "nom": nom, "sous_categorie": "Équipement", "licence": "srd", "tri": "v1",
            "famille_app": fam, "catalogue": {"Statut": "[SRD]", "Proposé par": "[05], 10 déc."},
            "fiche": {"bonus": {k: 0 for k in ("charisme", "constitution", "dexterite", "force", "intelligence", "sagesse")},
                      "ca": 0, "categorie": cat, "charges": ch, "competence": "", "description": eff, "duree": 0,
                      "effet": eff, "empilable": emp, "emplacement": "sac", "enchantement": 0, "id": slug(nom),
                      "licence": "srd", "materiau": "", "nom": nom, "penalites": {"deplacement": 0, "discretion": 0},
                      "poids": poids, "prerequis": "", "prix": prix, "rarete": "commune", "rechargeable": False,
                      "type_armure": "", "version": "v1"}}


if __name__ == "__main__":
    xr = xp_ref()
    anneaux = []
    for p in range(1, 11):
        k = palier(p)
        T = PALIERS[k]["T"]
        anneaux.append({"anneau": p, "palier": k, "T_po": T, "xp_brut_ref": round(xr[p]),
                        "po_par_xp": round(T / xr[p], 4)})
    tresor = {
        "statut": "Propose ([05], 10 dec.). Tient avec l'or des 4 styles (5.10) : en moyenne, une rencontre rapporte T(palier), comme dans la simulation.",
        "paliers": PALIERS,
        "par_anneau": anneaux,
        "regles": [
            "Valeur d'un groupe vaincu V = po_par_xp(anneau ou il est pose) x XP bruts du groupe (somme des XP D&D, sans multiplicateur). Un groupe moyen de l'anneau vaut donc T(palier).",
            "Tresor individuel (sur les creatures) : 25 % de V, en pieces. Les betes (type bete) n'en portent pas.",
            "Amas (dans le repaire, si le groupe est dans un repaire) : 112,5 % de V, ou 150 % de V pour un groupe de betes. Avec 2/3 des groupes en repaire (regle de [01]), la moyenne vaut 100 % de V.",
            "Tirage : chaque part vaut sa moyenne x (2d6 / 7).",
            "Composition de l'amas, en valeur : palier 1 et 2 : 70 % pieces, 30 % gemmes et objets d'art ; palier 3 et 4 : 50 % pieces, 50 % gemmes et objets d'art. Gemmes et objets d'art se vendent a pleine valeur locale (Valide).",
            "Objets magiques, en plus de V (regle D&D des amas) : chance par amas 25 % / 40 % / 50 % / 60 % selon le palier, rarete commun / commun ou peu commun / peu commun ou rare / rare ou tres rare. Vente : seulement la ou il y a une tour de mage ou une academie, a 50 % du prix D&D, dans la limite de la bourse.",
            "Individus nommes (rares et boss) : V x 2, et un objet magique assure de la rarete du palier.",
            "Sources (morts-vivants, elementaires, artificiels...) : tresor individuel nul ; amas dans le repaire de la source comme ci-dessus.",
        ],
        "option_puits_or": "Valide par Alexandre le 14 dec. : aux paliers 3 et 4, la moitie des pieces de l'amas est remplacee par un objet magique de meme valeur. Drapeau option_puits_or_active, active.",
        "valeur_rarete_po": VALEUR_RARETE,
        "objets_magiques": {str(k): {"chance": v[0], "rarete": v[1]} for k, v in OBJETS_MAGIQUES.items()},
    }
    json.dump(tresor, open(os.path.join(HERE, "tresor_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    for a in anneaux:
        print(a)
    objets = [armure_fiche(a) for a in ARMURES] + [objet_fiche(o) for o in OBJETS]
    json.dump({"statut": "Propose ([05], 10 dec.) : objets de base V1 sans fiche propre, valeurs D&D (SRD 2014). Les fiches de famille de l'app gardent leur exemple (armure de cuir, chemise de mailles, cotte de mailles, bouclier, potion de soins).",
               "champs_en_plus": "dex_max (None = Dex complet, 2 = max 2, 0 = sans Dex) et force_requise (0 = aucune) pour les armures ; famille_app = id de la fiche de famille",
               "objets": objets}, open(os.path.join(HERE, "objets_base_v1.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(len(objets), "objets")
