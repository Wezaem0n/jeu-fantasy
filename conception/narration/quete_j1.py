# -*- coding: utf-8 -*-
"""[04] 4.1 et 4.2 : une quete de J1 generee de bout en bout par le systeme modulaire.

python3 quete_j1.py [seed]   -> l'objet quete (format de donnees pour [06]) et son deroulement.
Tout est Proposé ou Provisoire (fil [04]). Monde de J1 : regles de [02], [03], [05], [06].
"""
import json, sys
import narration as N

def site_j1(seed):
    """Le donjon de J1 tel que [02] le decrit : 3 a 6 salles, 1 gobelin en salle 1, le chef de
    bande gobelin leger au fond, des salles du milieu a 100 XP ajustes au plus. Pas tire du neant :
    c'est le site que la carte de la seed a deja pose a 4 a 6 cases de la ville."""
    r = N.flux(seed, "donjon", "j1")
    n = r.randint(3, 6)
    salles = [{"salle": 1, "groupe": [("Gobelin", 1)]}]
    for i in range(2, n):
        t = r.choice(["vide", "piege", "coffre", "gobelins", "gobelins", "loups"])
        g = {"gobelins": [("Gobelin", r.randint(1, 2))], "loups": [("Loup", r.randint(1, 2))]}.get(t, [])
        salles.append({"salle": i, "contenu": t, "groupe": g})
    captif = r.random() < 0.5            # [06] : la quete peut donner un compagnon (Provisoire [03])
    salles.append({"salle": n, "groupe": [("Chef de bande gobelin leger", 1)], "captif": captif})
    return {"id": "site-j1-donjon", "nom": r.choice(["la grotte du Vallon", "la vieille mine", "le tertre aux ronces"]),
            "distance_cases": r.randint(4, 6), "terrain": r.choice([1.0, 1.0, 2.0]), "salles": salles}

XP_MONSTRE = {"Gobelin": 50, "Loup": 50, "Chef de bande gobelin leger": 100}

def points_site(site):
    tot = 0
    for s in site["salles"]:
        for nom, k in s.get("groupe", []):
            tot += XP_MONSTRE[nom] * k * N.mult_nombre(k)
    return tot

DONNEURS_J1 = [  # PNJ deja presents en ville au jour 1 (ville de depart de [05])
 {"id": "pnj-marchand", "role": "marchand de passage", "faction": "guilde_des_marchands",
  "attitude": "amical", "motif": "Ces gobelins ont pille ma derniere caravane."},
 {"id": "pnj-pretre", "role": "gardien du sanctuaire", "faction": "eglise_de_la_lumiere",
  "attitude": "amical", "motif": "Ils ont profane la tombe d'un pelerin."},
]

def generer_quete(seed, niveau_heros=1, jour=1):
    r = N.flux(seed, "quete", "j1-1")
    site = site_j1(seed)
    donneur = r.choice(DONNEURS_J1)
    jours_objectif = max(1, round(len(site["salles"]) / 4))          # 4 salles par jour (Provisoire)
    delai = N.delai_quete(site["distance_cases"], site["terrain"], jours_objectif)
    pts = points_site(site)
    taille = N.TAILLES["moyenne"]
    or_ = round(pts * taille["or_par_point"] * r.uniform(0.9, 1.1))  # +-10 % (regle Validee)
    q = {
     "id": f"quete-{seed}-j1-1", "type": "NETTOYER", "taille": "moyenne",
     "titre": "Les gobelins " + ("du " + site["nom"][3:] if site["nom"].startswith("le ") else "de " + site["nom"]),
     "donneur": donneur["id"], "faction": donneur["faction"],
     "cible": {"site": site["id"], "condition": "tous les groupes du site tues, en fuite ou soumis"},
     "offerte_le": jour, "accepter_avant": jour + 7,
     "delai_jours": delai, "echeance": "fixee a l'acceptation : jour d'acceptation + delai, verifiee a l'aube",
     "conditions": {"niveau_min": 1, "rang_min": None, "exclusive_de": [], "conseille": "2 personnages"},
     "recompenses": {
       "xp_part": taille["xp"],
       "xp": "calculee au retour chez le donneur : xp_part x XP du niveau du heros principal a ce moment (Provisoire [03])",
       "xp_exemples": {"seul (niveau 5 apres le site)": round(taille["xp"] * N.xp_niveau(5)),
                       "duo (niveau 3 apres le site, par heros)": round(taille["xp"] * N.xp_niveau(3))},
       "or_po": or_, "renommee": {donneur["faction"]: taille["renommee"]},
       "butin": "celui des monstres et du coffre du site (tables de tresor D&D)",
       "bonus": "captif libere -> candidat compagnon gratuit (Provisoire [03])" if site["salles"][-1]["captif"] else None},
     "echec": {
       "causes": ["echeance depassee", "fuite du site (R17 : quete echouee)", "donneur mort", "abandon"],
       "renommee": {donneur["faction"]: -1},
       "consequence": "a l'aube suivante, la bande du chef pille la ferme de la ville (1 batiment hors murs : "
                      "stock perdu, 7 jours d'arret, regle des raids de [05]) ; le site reste occupe et se "
                      "repeuple a la fin du mois (reproduction 15 %)."},
     "partielle": "chef enfui : moitie de l'or, quete reussie ; le chef reste dans sa zone (regle de [02])",
     "flux_hasard": ["quete", "j1-1"],
    }
    return q, site, donneur, pts

def deroulement(q, site, donneur):
    d = q["delai_jours"]
    lignes = [
     ("Jour 1, aube", "tableau de la ville", f"La quete apparait (gratuit a regarder, mention « conseille : 2 personnages »). Donneur : {donneur['role']} ({donneur['faction']}, amical)."),
     ("Jour 1, action 1", "dialogue", f"« {donneur['motif']} » Choix : accepter, demander des details (Perspicacite DD 10), "
                                       f"negocier la prime (Persuasion DD 12, avantage car amical), refuser. Parler ne coute aucune action."),
     ("Jour 1", "bus : quete_acceptee", f"Echeance = jour 1 + {d} = jour {1 + d}. Le journal affiche l'objectif et les jours restants."),
     (f"Jours 1-2", "carte", f"Marche vers {site['nom']} ({site['distance_cases']} cases, terrain x{site['terrain']:g})."),
     ("Salle 1 ...", "bus : groupe_detruit", "Chaque groupe tue ou en fuite coche une ligne de l'objectif (salles restantes visibles)."),
     (f"Salle {len(site['salles'])}", "bus : site_nettoye", "Le dernier groupe tombe : objectif rempli ; retour au donneur pour la recompense."
        + (" Un captif est libere : il propose de rejoindre le groupe." if site['salles'][-1]['captif'] else "")),
     ("Retour en ville", "bus : quete_reussie", f"+{q['recompenses']['or_po']} po, XP = {q['recompenses']['xp_part']:g} x XP du niveau du heros principal (seul : {q['recompenses']['xp_exemples']['seul (niveau 5 apres le site)']} XP ; duo : environ {q['recompenses']['xp_exemples']['duo (niveau 3 apres le site, par heros)']} XP par heros), renommee {donneur['faction']} +2."),
     (f"Sinon, aube du jour {2 + d}", "bus : quete_echouee", "Renommee -1 ; la bande pille la ferme ; le site reste occupe."),
    ]
    return lignes

if __name__ == "__main__":
    seed = int(sys.argv[1]) if len(sys.argv) > 1 else 1
    q, site, donneur, pts = generer_quete(seed)
    print(json.dumps({"site": site, "points_menace_du_site": pts, "quete": q}, ensure_ascii=False, indent=1))
    print("\nDeroulement :")
    for quand, ou, quoi in deroulement(q, site, donneur):
        print(f"- {quand} [{ou}] {quoi}")
    # Variete sur 1 000 seeds
    import collections
    st = collections.Counter(); delais = []; ors = []; capt = 0
    for s in range(1, 1001):
        q, site, d, pts = generer_quete(s)
        st[(len(site["salles"]), d["id"])] += 1; delais.append(q["delai_jours"]); ors.append(q["recompenses"]["or_po"])
        capt += bool(site["salles"][-1]["captif"])
    print(f"\n1 000 seeds : delai {min(delais)} a {max(delais)} jours (moyenne {sum(delais)/1000:.1f}), "
          f"or {min(ors)} a {max(ors)} po (moyenne {sum(ors)/1000:.0f}), captif {capt/10:.0f} %, "
          f"{len(st)} combinaisons salles x donneur.")
