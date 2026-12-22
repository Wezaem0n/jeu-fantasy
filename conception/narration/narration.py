# -*- coding: utf-8 -*-
"""[04] Quetes et narration : prototype des regles (taches 4.1, 4.3, 4.4, 4.5).

Tout est Proposé ou Provisoire (fil [04]). Le code du jeu (Godot, fil [06]) reprend
ces regles ; ce script sert a les verifier (quete J1 de bout en bout, variete sur 1 000 seeds).

Hasard : un tirage = (seed, domaine, contexte), comme Hasard.gd de [06].
Lancer : python3 narration.py   (affiche un exemple de partie pour la seed 1)
"""
import hashlib, json, math, os, random, sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
import histoires_jeu as HJ

EXPORT = "/mnt/project-files/export/fiches-app.json"
BESTIAIRE = "/mnt/project-files/ville-territoire/bestiaire_v1_biomes.json"
AJOUTS_E4 = "/mnt/project-files/ville-territoire/bestiaire_e4_ajouts.json"

def flux(seed, domaine, *contexte):
    """Un flux de des propre a (seed, domaine, contexte) : un tirage en plus ailleurs ne decale rien."""
    cle = f"{seed}|{domaine}|" + "|".join(str(c) for c in contexte)
    return random.Random(int(hashlib.sha256(cle.encode()).hexdigest()[:16], 16))

# --- Chiffres D&D et courbe de menace ------------------------------------------------
XP_FP = {"0": 10, "1/8": 25, "1/4": 50, "1/2": 100, "1": 200, "2": 450, "3": 700, "4": 1100,
         "5": 1800, "6": 2300, "7": 2900, "8": 3900, "9": 5000, "10": 5900, "11": 7200,
         "12": 8400, "13": 10000, "14": 11500, "15": 13000, "16": 15000, "17": 18000,
         "18": 20000, "19": 22000, "20": 25000, "21": 33000, "22": 41000, "23": 50000, "24": 62000}
DIFFICILE = [0, 75, 150, 225, 375, 750, 900, 1100, 1400, 1600, 1900, 2400, 3000, 3400, 3800,
             4300, 4800, 5900, 6300, 7300, 8500]   # seuil D&D par personnage, niveaux 1 a 20

def fp_val(fp):
    return {"1/8": .125, "1/4": .25, "1/2": .5}.get(fp, None) or float(fp)

def mult_nombre(n):
    """Multiplicateur de nombre D&D, plafonne a x2 (jauge de Puissance)."""
    m = 1 if n <= 1 else 1.5 if n == 2 else 2.0
    return min(m, 2.0)

def points_heros(niveau):
    d = max(1.0, niveau / 5)
    n = int(d); n = min(n, 19)
    return DIFFICILE[n] + (d - n) * (DIFFICILE[n + 1] - DIFFICILE[n])

def niveau_joueur_normal(jour):
    return math.sqrt(0.67 * jour / 0.12 + 1)

def P(jour):
    """Puissance de reference du jour (Progression) ; gelee apres la finale du jour 1 200."""
    j = min(jour, 1200)
    heros = 1 if j <= 15 else 2 if j <= 50 else 3 if j <= 120 else 4
    return heros * points_heros(niveau_joueur_normal(j)) * 1.25

FENETRES = [(20, 35, 0.8), (100, 140, 1.0), (270, 330, 1.0), (450, 550, 1.1), (700, 800, 1.2)]
JOUR_FINALE, FORCE_FINALE = 1200, 1.25

# --- Bestiaire V1 : remplir un role monstre par points --------------------------------
def charger_bestiaire():
    b = json.load(open(BESTIAIRE))
    for a in json.load(open(AJOUTS_E4)):
        b.append({"nom": a["nom"], "fp": a["fp"], "type": a["type"], "rang": a["rang_propose"],
                  "gmin": a["groupe_propose"][0], "gmax": a["groupe_propose"][1],
                  "biomes": [a["biome_v1_propose"]]})
    return b

# Ages des dragons (D&D ; dragonnet, jeune, adulte, ancien). Les fiches V1 sont les adultes :
# les autres ages sont des variantes a creer (Provisoire, [05] pour les metalliques).
AGES_DRAGONS = {"Dragon rouge": [4, 10, 17, 24], "Dragon vert": [2, 8, 15, 22]}
NOMS_AGES = ["dragonnet", "jeune", "adulte", "ancien"]

def pool_role(bestiaire, genre):
    """Candidats V1 pour un genre de role. Liste vide = role impossible avec le bestiaire V1."""
    t = lambda *ts: [m for m in bestiaire if m["type"] in ts]
    if genre == "dragon":
        out = []
        for nom, ages in AGES_DRAGONS.items():
            for i, fp in enumerate(ages):
                out.append({"nom": f"{nom} {NOMS_AGES[i]}", "fp": str(fp), "gmin": 1, "gmax": 1})
        return out
    if genre == "necromancien":   # chef : un mage PNJ, puis les grands morts-vivants
        return [m for m in bestiaire if m["nom"].startswith(("PNJ mage", "Mage", "Archimage"))] + \
               [m for m in bestiaire if m["type"] == "mort_vivant" and fp_val(m["fp"]) >= 13]
    if genre == "loup_garou":
        return [m for m in bestiaire if "garou" in m["nom"].lower()]
    if genre == "geant":
        return t("geant")
    if genre == "bete":
        return [m for m in t("bete", "monstruosite") if m["rang"] == "commun"]
    if genre in ("nid", "prime"):   # pas de PNJ, ni de celeste, ni de dragon metallique (bons)
        bons = ("airain", "d'or", "d'argent", "cuivre")
        return [m for m in bestiaire if m["type"] not in ("humanoide", "celeste")
                and not any(b in m["nom"] for b in bons) and m["rang"] in
                (("commun", "elite") if genre == "nid" else ("elite", "rare", "boss"))]
    if genre == "construit":     # proposition [04] pour La tour du mage (pas d'elementaire en V1)
        return t("artificiel", "elementaire")
    if genre == "horde":
        return [m for m in bestiaire if m["nom"].startswith(("Orc", "Ogre"))]
    if genre in ("fielon", "elementaire"):
        return t("fielon", "elementaire")
    return []

# Serviteurs d'un chef : on prend le plus fort dont le FP est au plus celui du chef - 3.
SERVITEURS = {"kobold": [("Kobold", "1/8"), ("Vouivre", "6")],
              "mort_vivant": [("Squelette", "1/4"), ("Zombie", "1/4"), ("Goule", "1"), ("Blême", "2"),
                              ("Nécrophage", "3"), ("Fantôme", "4")]}

def remplir_points(pool, cible, r, serviteur=None, max_groupes=12):
    """Regle de la Progression : la creature dont l'XP est la plus proche de la force voulue ;
    si aucune a +-15 %, la plus forte en dessous, completee par des groupes (8 creatures au plus
    par groupe, multiplicateur D&D plafonne a x2). Rend (chef, [groupes], points)."""
    if not pool:
        return None, [], 0
    tri = sorted(pool, key=lambda m: XP_FP[m["fp"]])
    proches = [m for m in tri if abs(XP_FP[m["fp"]] - cible) <= 0.15 * cible]
    if proches:
        chef = r.choice(proches)
        return chef, [], XP_FP[chef["fp"]]
    dessous = [m for m in tri if XP_FP[m["fp"]] <= cible] or tri[:1]
    meilleur = XP_FP[dessous[-1]["fp"]]
    chef = r.choice([m for m in dessous if XP_FP[m["fp"]] == meilleur])
    pts, groupes = XP_FP[chef["fp"]], []
    if serviteur:
        ok = [x for x in serviteur if fp_val(x[1]) <= max(0.125, fp_val(chef["fp"]) - 3)] or serviteur[:1]
        nom, fp = ok[-1]
        escorte = {"nom": nom, "fp": fp}
    else:
        # escorte : la plus forte creature du role dont le FP ne depasse pas celui du chef
        plancher = [m for m in tri if fp_val(m["fp"]) <= fp_val(chef["fp"]) and m is not chef] or [chef]
        top = max(XP_FP[m["fp"]] for m in plancher)
        escorte = r.choice([m for m in plancher if XP_FP[m["fp"]] == top])
    while pts < cible * 0.85 and len(groupes) < max_groupes:
        reste = cible - pts
        n = 1
        while n < 8 and XP_FP[escorte["fp"]] * (n + 1) * mult_nombre(n + 1) <= reste * 1.15:
            n += 1
        val = XP_FP[escorte["fp"]] * n * mult_nombre(n)
        if val > reste * 1.15 and groupes:
            break
        groupes.append((escorte["nom"], n)); pts += val
    return chef, groupes, pts

# --- Factions et lieux : un petit monde par seed --------------------------------------
def charger_app():
    return json.load(open(EXPORT))["categories"]

def monde(seed, app):
    """La ville du joueur et 12 villages PNJ ([05] : 12 villages au depart, Provisoire)."""
    r = flux(seed, "monde", "villages")
    types = [v["fiche"] for v in app["villages"] if v["tri"] == "v1" and v["fiche"]["id"] != "colonie_refugies"]
    lieux = [{"id": "capitale", "nom": "capitale du joueur", "faction": "joueur", "dist": 0, "joueur": True}]
    for i in range(12):
        v = r.choice(types)
        lieux.append({"id": f"v{i}", "nom": v["nom"], "faction": v.get("faction") or "aucune",
                      "type": v["id"], "dist": r.randint(4, 60), "joueur": False})
    return lieux

# --- 4.4 : tirer et placer les histoires d'une partie ----------------------------------
def tirer_partie(seed, app, regle="elargie", v1_seul=True, bestiaire=None, finale_egale=True):
    """Rend la liste des histoires d'une partie : histoire, debut, jours des etapes, force, roles."""
    bestiaire = bestiaire or charger_bestiaire()
    fiches = {h["fiche"]["id"]: h for h in app["histoires"]}
    hj = {h["id"]: h for h in HJ.H}
    dispo = [i for i in hj if (fiches[i]["tri"] == "v1" or not v1_seul)]
    chance = {i: fiches[i]["fiche"]["chance_pct"] / 100 for i in dispo}
    r = flux(seed, "histoires", "tirage")
    tirees = [i for i in dispo if r.random() < chance[i]]          # 1. tirage par rarete
    ajoutees = []
    def ajouter(candidats, rr):
        poids = [chance[c] for c in candidats]
        c = rr.choices(candidats, weights=poids)[0]
        ajoutees.append(c); tirees.append(c); return c
    # 2. finale parmi les invasions tirees
    fin_ok = [f for f in HJ.FINALES if f in dispo]
    rf = flux(seed, "histoires", "finale")
    cand = [f for f in fin_ok if f in tirees]
    if finale_egale:   # proposition [04] : la finale est tiree a chances egales parmi les invasions
        finale = rf.choice(fin_ok)
        if finale not in tirees:
            ajoutees.append(finale); tirees.append(finale)
    else:              # regle actuelle : au hasard parmi les invasions tirees, sinon on en ajoute une
        finale = rf.choice(cand) if cand else ajouter(fin_ok, rf)
    # 3. fenetres 1 a 5
    cle = "fen_strict" if regle == "stricte" else "fen_elargi"
    places, utilisees = {}, {finale}
    for k, (a, b, f) in enumerate(FENETRES):
        rw = flux(seed, "histoires", "fenetre", k)
        if k == 0:
            ok = [i for i in dispo if hj[i].get("fen1")]
        else:
            ok = [i for i in dispo if hj[i][cle]]
        ok = [i for i in ok if i not in utilisees]
        cand = [i for i in ok if i in tirees]
        if k >= 3:   # « de preference une rare »
            rares = [i for i in cand if fiches[i]["fiche"]["rarete"] == "rare"]
            cand = rares or cand
        if cand:
            h = rw.choice(cand)
        elif ok:
            h = ajouter(ok, rw)
        else:
            h = None
        if h:
            places[h] = (k, rw.randint(a, b), f); utilisees.add(h)
    # 4. calendrier : debut = jour de la fenetre - delai du temps fort (compresse si besoin)
    partie, forts = [], []
    def etapes_jours(h, jour_fort):
        et = fiches[h]["fiche"]["etapes"]; tf = hj[h]["tf"]
        d_tf = et[tf]["delai_mois"] * 30
        debut = jour_fort - d_tf
        jours = []
        for i, e in enumerate(et):
            d = e["delai_mois"] * 30
            if debut < 1 and i <= tf:   # histoire deja en cours : etapes d'avant compressees
                d = round(d * (jour_fort - 1) / d_tf) if d_tf else 0
                j = 1 + d
            else:
                j = debut + d
            jours.append(max(1, j))
        for i in range(1, len(jours)):   # 7 jours au moins entre deux etapes (rumeur)
            jours[i] = max(jours[i], jours[i - 1] + 7)
        return jours
    for h, (k, jour, f) in places.items():
        partie.append(dict(histoire=h, fenetre=k + 1, jours=etapes_jours(h, jour), force_fort=f, joueur=True))
        forts.append(jour)
    partie.append(dict(histoire=finale, fenetre="finale", jours=etapes_jours(finale, JOUR_FINALE),
                       force_fort=FORCE_FINALE, joueur=True))
    forts.append(JOUR_FINALE)
    # 5. les autres histoires tirees : debut libre (mois 1 a 36), temps fort a 0,5 x P
    for h in tirees:
        if h in places or h == finale:
            continue
        ro = flux(seed, "histoires", "debut", h)
        et = fiches[h]["fiche"]["etapes"]; tf = hj[h]["tf"]
        vise = hj[h]["role_joueur"] is not None and ro.random() < 0.5
        for essai in range(20):
            debut = 1 + 30 * ro.randint(0, 35) + ro.randint(0, 29)
            jf = debut + et[tf]["delai_mois"] * 30
            if not vise or all(abs(jf - x) >= 30 for x in forts):
                break
        else:
            vise = False
        partie.append(dict(histoire=h, fenetre=None, jours=etapes_jours(h, jf), force_fort=0.5, joueur=vise))
        if vise:
            forts.append(jf)
    # 6. roles monstres remplis par points, au jour du temps fort
    for p in partie:
        h = hj[p["histoire"]]; jf = p["jours"][h["tf"]]
        base = P(JOUR_FINALE) if p["fenetre"] == "finale" else P(jf)
        p["force"] = round(p["force_fort"] * base)
        p["roles_monstres"] = {}
        rr = flux(seed, "histoires", "roles", p["histoire"])
        for role, genre in h.get("monstres", {}).items():
            serv = SERVITEURS.get(h.get("serviteurs"))
            # une horde est un combat de masse par piles ([02]) : pas de limite de 12 groupes
            mg = 60 if genre == "horde" else 12
            chef, groupes, pts = remplir_points(pool_role(bestiaire, genre), p["force"], rr, serv, mg)
            p["roles_monstres"][role] = None if chef is None else \
                {"chef": chef["nom"], "fp": chef["fp"], "groupes": groupes, "points": round(pts)}
    partie.sort(key=lambda p: p["jours"][hj[p["histoire"]]["tf"]])
    # 7. apres la finale (proposition [04]) : plus de fenetre, courbe gelee a P(1200) ;
    # chaque mois, une histoire finie depuis au moins 24 mois (ou jamais tiree) demarre avec
    # une chance de (sa chance de rarete) / 24 : environ 3 histoires par an, comme avant la finale.
    apres, fin_derniere = [], {}
    for p in partie:
        fin_derniere[p["histoire"]] = p["jours"][-1]
    for mois in range(41, 41 + 36 * 3):
        jour = (mois - 1) * 30 + 1
        rm = flux(seed, "histoires", "apres_finale", mois)
        for h in dispo:
            if jour - fin_derniere.get(h, -10**6) >= 720 and rm.random() < chance[h] / 24:
                et = fiches[h]["fiche"]["etapes"]
                jours = [jour + e["delai_mois"] * 30 for e in et]
                apres.append(dict(histoire=h, debut=jour, force=round(0.5 * P(jour))))
                fin_derniere[h] = jours[-1]
    return dict(apres_finale=apres, seed=seed, histoires=partie, finale=finale, ajoutees=ajoutees, tirees=len(tirees))

# --- 4.1 : quetes ------------------------------------------------------------------------
TYPES_QUETE = {
 "NETTOYER":   "Vider un site : tous ses groupes tues, en fuite ou soumis (bus : groupe_detruit).",
 "CHASSER":    "Tuer une cible : un individu nomme, ou N creatures d'une espece dans une zone (monstre_tue).",
 "ESCORTER":   "Accompagner un PNJ ou un convoi d'un lieu a un autre ; il doit arriver vivant (arrivee_case).",
 "LIVRER":     "Apporter une quantite de ressource ou un objet a un lieu (objet_livre).",
 "RECUPERER":  "Rapporter un objet qui se trouve sur un site (objet_ramasse puis objet_livre).",
 "SAUVER":     "Trouver un captif ou un perdu et le ramener vivant ; peut donner un compagnon (captif_libere).",
 "EXPLORER":   "Atteindre ou explorer une case ou un site (case_exploree).",
 "ENQUETER":   "Reunir N indices : tests de competence sur des lieux et des PNJ, chacun avec son % (indice_trouve).",
 "DEFENDRE":   "Tenir un lieu a une date : repousser un raid ou une etape d'histoire (raid_repousse).",
 "PARLER":     "Convaincre un PNJ ou une faction : test en %, rang de faction ou or (dialogue_reussi).",
 "CONSTRUIRE": "Batir ou fournir pour un lieu : un batiment, des logements, des soldats (batiment_fini).",
}
TAILLES = {  # part de l'XP du niveau (Proposé, Progression), or par point de menace, renommee
 "petite":  {"xp": 0.10, "or_par_point": 0.25, "renommee": 1},
 "moyenne": {"xp": 0.25, "or_par_point": 0.5,  "renommee": 2},
 "majeure": {"xp": 0.50, "or_par_point": 1.0,  "renommee": 3},
}
TABLE_XP = {int(k): v for k, v in json.load(open(os.path.join(ICI, "table_xp.json"))).items()}

def xp_niveau(niveau):
    """XP pour passer du niveau L au niveau L + 1 (table des 100 niveaux, 1er dec.)."""
    return TABLE_XP[min(niveau + 1, 100)][0]

def jours_de_trajet(cases, terrain=1.0, points_par_jour=8):
    return math.ceil(cases * terrain / points_par_jour)

def delai_quete(cases, terrain, jours_objectif, minimum=7, maximum=60):
    """Delai = 2 x (aller-retour + temps de l'objectif), borne a 7 et 60 jours (Proposé)."""
    a_r = 2 * jours_de_trajet(cases, terrain)
    return max(minimum, min(maximum, 2 * (a_r + jours_objectif)))

def chance_test(bonus, dd, avantage=0):
    """Formule Validee : % de reussite d'un d20 + bonus contre un DD, borne 1 a 99 %."""
    p = max(0.0, min(1.0, (21 - (dd - bonus)) / 20))
    if avantage > 0: p = 1 - (1 - p) ** 2
    if avantage < 0: p = p ** 2
    return max(1, min(99, round(p * 100)))
