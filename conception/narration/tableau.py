# -*- coding: utf-8 -*-
"""[04] Les quêtes du tableau de la ville : les 11 types, au format de données de [06].

python3 tableau.py            -> exemples (seed 1, jours 1, 60, 300) + mesure sur 1 000 seeds
python3 tableau.py --json     -> tableau_exemples.json (une offre de chaque type, format pour [06])

Règle (Proposé, fil [04], 4.1) : à l'aube du 1er jour de chaque semaine (jours 1, 8, 15…),
2 offres neuves au tableau de la capitale, plus 1 par village Amical ou mieux à 12 cases ou
moins ; une offre reste 7 jours. Une offre vise toujours un élément réel du monde : un groupe
de la Population, un site de repaire, un village, une ressource, un bâtiment. Jamais un
monstre tiré du néant.

Ici le monde est simulé (ville, villages, groupes par anneau comme la Population de [06]) pour
mesurer ; dans le jeu, le même tirage lit Partie.population, la carte et les villages. Tout
tirage passe par le flux « quete », [« tableau », jour, lieu, n° de l'offre].
"""
import json, math, re, sys, collections
import narration as N

# --- réglages : la future section regles.json « quetes.tableau » --------------------------
REGLES = {
 "offres_capitale": 2, "offres_par_village_amical": 1, "rayon_village_amical": 12,
 "jours_par_semaine": 7, "duree_offre_jours": 7, "quetes_actives_max": 5,
 "poids_taille": {"petite": 40, "moyenne": 45, "majeure": 15},
 # distance max (cases) du lieu de la quête à la cible, par taille
 "distance_max": {"petite": 16, "moyenne": 30, "majeure": 42},   # 2, 4 et 6 jours de marche
 # bande de force de la cible, en multiples des seuils D&D du groupe du joueur
 # (facile, moyen, difficile, mortel) : [seuil, facteur] mini, [seuil, facteur] maxi
 "bande": {"petite": [["facile", 1], ["moyen", 1]],
           "moyenne": [["moyen", 1], ["difficile", 3]],
           "majeure": [["difficile", 1], ["difficile", 6]]},
 # le plus fort groupe de la cible ne dépasse pas ce seuil (sinon trop dur en un combat)
 "groupe_max": {"petite": ["moyen", 1], "moyenne": ["mortel", 1], "majeure": ["mortel", 1.5]},
 # points de référence des quêtes sans combat (explorer, livrer, construire, parler sans combat)
 "reference": {"petite": ["moyen", 1], "moyenne": ["moyen", 3], "majeure": ["difficile", 3]},
 "poids_type": {"nettoyer": 16, "chasser": 16, "recuperer": 10, "sauver": 8, "escorter": 10,
                "defendre": 8, "enqueter": 8, "explorer": 8, "parler": 6, "livrer": 6, "construire": 4},
 "raid_dans_jours": [5, 10],
 "indices": {"petite": [2, 10], "moyenne": [3, 12], "majeure": [4, 15]},   # nombre, DD
 "parler_dd": {"petite": 10, "moyenne": 13, "majeure": 16},
 "livrer_quantite": {"petite": 20, "moyenne": 50, "majeure": 120},
 "prix_ressource_po": {"nourriture": 0.5, "bois": 1, "pierre": 1, "fer": 2, "cuir": 1},
 "chance_compagnon_sauver": 0.5,
 "renfort_echec": 0.25,
}
TYPES_COMBAT = {"nettoyer", "chasser", "recuperer", "sauver", "escorter", "defendre", "enqueter", "parler"}
SEUIL_I = {"facile": 0, "moyen": 1, "difficile": 2, "mortel": 3}
INTELLIGENTS = {"humanoide", "geant", "fee"}           # peuvent parler, retenir un captif, raider
PILLARDS = {"humanoide", "geant", "bete", "monstruosite"}

# Les donneurs du tableau : PNJ de la capitale (V1), avec leur faction et leurs types préférés (× 3).
DONNEURS = [
 {"id": "pnj-marchand", "role": "marchand", "faction": "guilde_des_marchands",
  "preferes": ["escorter", "livrer", "recuperer", "chasser"]},
 {"id": "pnj-pretre", "role": "prêtre du sanctuaire", "faction": "eglise_de_la_lumiere",
  "preferes": ["sauver", "nettoyer", "enqueter", "parler"]},
 {"id": "pnj-capitaine", "role": "capitaine de la garde", "faction": "royaume_des_hommes",
  "preferes": ["defendre", "chasser", "nettoyer", "explorer"]},
 {"id": "pnj-druide", "role": "druide de passage", "faction": "cercle_druidique",
  "preferes": ["chasser", "explorer", "sauver"]},
 {"id": "pnj-mage", "role": "mage de l'académie", "faction": "academie_des_mages",
  "preferes": ["recuperer", "explorer", "enqueter"]},
 {"id": "pnj-maitre-oeuvre", "role": "maître d'œuvre", "faction": "royaume_des_hommes",
  "preferes": ["construire", "livrer", "escorter"]},
]
DONNEUR_VILLAGE = {"role": "chef du village", "preferes": ["defendre", "chasser", "livrer", "sauver"]}

# Objets, captifs et PNJ escortés au masculin singulier : les textes (textes/tableau_textes.json) s'accordent ainsi.
OBJETS = ["le registre du convoi", "le reliquaire du sanctuaire", "le sceau du bailli", "un grimoire volé",
          "le coffret de la dot", "le plan des anciennes mines"]
CAPTIFS = [("le fils du meunier", ""), ("un pèlerin", ""), ("un éclaireur de la garde", ""), ("un herboriste", ""),
           ("un apprenti mage", "")]
PNJ_ESCORTE = ["un colporteur", "un prêtre itinérant", "un collecteur d'impôts", "un chef de colons"]
MEFAITS = ["le bétail disparaît la nuit", "des voyageurs ne sont jamais arrivés", "le grain du moulin est volé",
           "on a retrouvé des traces étranges près des champs"]
LIEUX = ["la colline aux corbeaux", "le gué des saules", "la vieille tour", "les ruines du moulin", "la combe noire",
         "la carrière abandonnée", "le bois des pendus", "le cairn du roi", "la mare aux fées", "le col venteux"]
BATIMENTS_QUETE = [("batiments-palissade", "une palissade de 4 cases", 400, "d'une palissade (4 cases)"), ("batiments-ferme", "une ferme", 100, "d'une ferme"),
                   ("batiments-maison", "trois maisons pour des réfugiés", 150, "de 3 maisons pour des réfugiés"), ("batiments-camp-de-bucherons", "un camp de bûcherons", 50, "d'un camp de bûcherons")]
TEXTES = json.load(open(N.os.path.join(N.ICI, "textes", "tableau_textes.json")))
ARTICLE_DONNEUR = {"chef du village": "le chef du village"}

def forme_accord(groupes, type_):
    """0 masculin singulier, 1 féminin singulier, 2 pluriel (convention « accords » des textes)."""
    if type_ == "nettoyer" or not groupes or len(groupes) > 1 or groupes[0]["membres"][0][1] > 1:
        return 2
    return 1 if nom_espece(groupes[0]["membres"][0][0]).split(" ")[0] in FEMININS else 0

def remplir(txt, marqueurs, forme):
    """Remplit les accords [a|b] ou [a|b|c] puis les marqueurs, et met une majuscule au début."""
    if txt is None:
        return None
    def choix(m):
        o = m.group(1).split("|")
        return (o[0] if forme < 2 else o[1]) if len(o) == 2 else o[forme]
    txt = re.sub(r"\[([^\[\]]*)\]", choix, txt).format_map(marqueurs)
    # majuscule en début de texte et après une fin de phrase (un marqueur peut ouvrir une phrase)
    return \
        re.sub(r"(^|[.!?]\s+)([a-zàâçéèêëîïôûùüÿ])", lambda m: m.group(1) + m.group(2).upper(), txt)

# --- groupe du joueur ---------------------------------------------------------------------
def nb_heros(jour):
    return 1 if jour <= 15 else 2 if jour <= 50 else 3 if jour <= 120 else 4

SEUILS = {1: [25, 50, 75, 100], 2: [50, 100, 150, 200], 3: [75, 150, 225, 400], 4: [125, 250, 375, 500],
          5: [250, 500, 750, 1100], 6: [300, 600, 900, 1400], 7: [350, 750, 1100, 1700], 8: [450, 900, 1400, 2100],
          9: [550, 1100, 1600, 2400], 10: [600, 1200, 1900, 2800], 11: [800, 1600, 2400, 3600],
          12: [1000, 2000, 3000, 4500], 13: [1100, 2200, 3400, 5100], 14: [1250, 2500, 3800, 5700],
          15: [1400, 2800, 4300, 6400], 16: [1600, 3200, 4800, 7200], 17: [2000, 3900, 5900, 8800],
          18: [2100, 4200, 6300, 9500], 19: [2400, 4900, 7300, 10900], 20: [2800, 5700, 8500, 12700]}

def seuils_groupe(niveau, n):
    """Même calcul que DifficulteRencontre.seuils_du_groupe de [06]."""
    d = max(1.0, min(20.0, niveau / 5.0)); i = int(d)
    bas, haut = SEUILS[i], SEUILS[min(i + 1, 20)]
    return [(bas[k] + (d - i) * (haut[k] - bas[k])) * n for k in range(4)]

def seuil(s, regle):
    return s[SEUIL_I[regle[0]]] * regle[1]

def mult(nombre, groupe):
    """DifficulteRencontre.multiplicateur de [06]."""
    ech = [0.5, 1, 1.5, 2, 2.5, 3, 4, 5]
    i = 1 if nombre == 1 else 2 if nombre == 2 else 3 if nombre <= 6 else 4 if nombre <= 10 else 5 if nombre <= 14 else 6
    i += 1 if groupe < 3 else -1 if groupe >= 6 else 0
    return ech[max(0, min(7, i))]

def points_groupe(g):
    """Points de menace d'un groupe (jauge de [04] : XP × multiplicateur plafonné à 2)."""
    if "pts" in g:
        return g["pts"]
    return sum(N.XP_FP[m["fp"]] * k for m, k in g["membres"]) * N.mult_nombre(sum(k for _, k in g["membres"]))

def conseille(groupes, niveau):
    """Le plus petit nombre de personnages pour qui chaque groupe est au plus « difficile » (D&D)."""
    for n in range(1, 7):
        s = seuils_groupe(niveau, n)
        if all(sum(N.XP_FP[m["fp"]] * k for m, k in g["membres"]) * mult(sum(k for _, k in g["membres"]), n)
               <= s[2] for g in groupes):
            return n
    return 6

# --- monde simulé (dans le jeu : Population, carte et villages de [06]) ----------------------
def monde_simule(seed, bestiaire):
    """Groupes posés comme la Population de [06] : anneaux de 6 cases, stock par anneau, groupe =
    rencontre moyenne à difficile pour 4 héros de niveau 10p − 5 ; près de la ville, petits groupes ;
    2 groupes sur 3 en repaire, un site par tranche de 3 repaires."""
    r = N.flux(seed, "population", "simulee")
    stock = [22, 60, 100, 150, 195, 240, 280]            # anneaux 1 à 7 : jusqu'à 42 cases
    communs = [m for m in bestiaire if m["rang"] in ("commun", "elite") and m["type"] not in ("dragon", "celeste")
               and not m["nom"].startswith("PNJ civils")]
    petits = [m for m in communs if N.fp_val(m["fp"]) <= 0.25]
    groupes, sites = [], []
    for p, nb in enumerate(stock, start=1):
        niv = 10 * p - 5
        s4 = seuils_groupe(niv, 4)
        repaires = []
        for _ in range(nb):
            dist = r.randint(max(2, 6 * p - 5), 6 * p)
            if dist <= 3:
                m = r.choice(petits); membres = [(m, 1)]
            elif dist <= 6 and r.random() < 0.5:
                m = r.choice(petits); membres = [(m, r.randint(2, 3))]
            else:
                cible = r.uniform(s4[1], s4[2])
                ok = [m for m in communs if N.fp_val(m["fp"]) >= max(0.125, p - 1) * 0.5 and N.XP_FP[m["fp"]] <= cible]
                m = r.choice(ok or petits)
                k = 1
                while k < min(8, max(m["gmax"], 1) * (2 if p >= 4 else 1)) and \
                        N.XP_FP[m["fp"]] * (k + 1) * N.mult_nombre(k + 1) <= cible:
                    k += 1
                membres = [(m, k)]
            g = {"id": len(groupes), "dist": dist, "repaire": r.random() < 2 / 3, "membres": membres,
                 "zone": f"z{p}-{r.randint(1, 3 + p)}", "lieu": r.choice(LIEUX), "site": None}
            g["pts"] = points_groupe(g)
            groupes.append(g)
            if g["repaire"]:
                repaires.append(g)
        # sites : un par tranche de 3 repaires ; les groupes d'un site partagent sa case
        r.shuffle(repaires)
        for i in range(0, len(repaires), 3):
            lot = repaires[i:i + 3]
            sid = f"site-{len(sites)}"
            for g in lot:
                g["site"], g["dist"], g["lieu"], g["zone"] = sid, lot[0]["dist"], lot[0]["lieu"], lot[0]["zone"]
            sites.append({"id": sid, "groupes": [g["id"] for g in lot], "dist": lot[0]["dist"], "lieu": lot[0]["lieu"]})
    return groupes, sites

def villages_amicaux(seed, app, jour):
    """Villages PNJ Amicaux ou mieux à 12 cases ou moins (simulé : 1 village proche Amical sur 2,
    dès le jour 30)."""
    vs = [v for v in N.monde(seed, app) if not v["joueur"] and v["dist"] <= REGLES["rayon_village_amical"]]
    r = N.flux(seed, "monde", "amities")
    return [v for v in vs if jour >= 30 and r.random() < 0.5]

# --- génération d'une offre --------------------------------------------------------------
def choix_pondere(r, poids):
    tot = sum(poids.values()); x = r.uniform(0, tot)
    for k, v in poids.items():
        x -= v
        if x <= 0:
            return k
    return k

def bande_ok(points, groupes, taille, s):
    lo, hi = REGLES["bande"][taille]
    if not (seuil(s, lo) <= points <= seuil(s, hi)):
        return False
    gmax = seuil(s, REGLES["groupe_max"][taille])
    return all(points_groupe(g) <= gmax for g in groupes)

NOMS_PNJ = {"PNJ combattants": "bandit", "PNJ discrets": "éclaireur", "PNJ religieux": "cultiste", "PNJ mages": "mage"}
FEMININS = {"araignée", "harpie", "chimère", "banshee", "gargouille", "armure", "dryade", "guenaude", "goule", "ombre",
            "licorne", "vouivre", "mimique", "hyène", "manticore", "cocatrix", "brindilles"}

def pluriel(nom):
    return " ".join(w if w.endswith(("s", "x")) or w in ("de", "des", "du") else w + ("x" if w.endswith("eau") else "s")
                    for w in nom.split(" ")) if " de " not in nom else nom.split(" de ")[0] + "s de " + nom.split(" de ")[1]

def nom_espece(m):
    base = m["nom"].split(" (")[0]
    return NOMS_PNJ.get(base, base).lower()

def nom_groupe(groupes):
    m, k = groupes[0]["membres"][0]
    nom = nom_espece(m)
    if len(groupes) > 1:
        return f"une bande de {pluriel(nom)}"
    if k > 1:
        return f"{k} {pluriel(nom)}"
    return ("une " if nom.split(" ")[0] in FEMININS else "un ") + nom

def de(lieu):
    return "du " + lieu[3:] if lieu.startswith("le ") else "des " + lieu[4:] if lieu.startswith("les ") else "de " + lieu

def a(lieu):
    return "au " + lieu[3:] if lieu.startswith("le ") else "aux " + lieu[4:] if lieu.startswith("les ") else "à " + lieu

def cibles_combat(type_, monde, taille, s, dist_max, pris):
    groupes, sites = monde
    libres = [g for g in groupes if g["id"] not in pris and g["dist"] <= dist_max]
    if type_ == "nettoyer":
        out = []
        for st in sites:
            gs = [groupes[i] for i in st["groupes"] if i not in pris]
            if st["dist"] <= dist_max and len(gs) >= 2 and bande_ok(sum(map(points_groupe, gs)), gs, taille, s):
                out.append(gs)
        return out
    if type_ in ("chasser", "enqueter"):
        return [[g] for g in libres if bande_ok(points_groupe(g), [g], taille, s)]
    if type_ in ("recuperer",):
        return [[g] for g in libres if g["repaire"] and bande_ok(points_groupe(g), [g], taille, s)]
    if type_ == "sauver":
        return [[g] for g in libres if g["repaire"] and g["membres"][0][0]["type"] in INTELLIGENTS | {"mort_vivant", "geant"}
                and bande_ok(points_groupe(g), [g], taille, s)]
    if type_ == "defendre":
        return [[g] for g in libres if g["dist"] <= 12 and g["membres"][0][0]["type"] in PILLARDS
                and bande_ok(points_groupe(g), [g], taille, s)]
    if type_ == "parler":
        return [[g] for g in libres if g["membres"][0][0]["type"] in INTELLIGENTS and bande_ok(points_groupe(g), [g], taille, s)]
    if type_ == "escorter":     # l'embuscade : un groupe errant à mi-route, plus faible qu'une quête de combat
        return [[g] for g in libres if not g["repaire"] and bande_ok(points_groupe(g) * 1.5, [g], taille, s)]
    return []

def generer_offre(seed, jour, lieu, num, monde, villages, niveau, n, pris, donneur=None):
    r = N.flux(seed, "quete", "tableau", jour, lieu["id"], num)
    s = seuils_groupe(niveau, n)
    if donneur is None:
        donneur = dict(r.choice(DONNEURS))
    poids_t = {t: p * (3 if t in donneur["preferes"] else 1) for t, p in REGLES["poids_type"].items()}
    taille0 = choix_pondere(r, REGLES["poids_taille"])
    ordre_tailles = {"majeure": ["majeure", "moyenne", "petite"], "moyenne": ["moyenne", "petite", "majeure"], "petite": ["petite", "moyenne", "majeure"]}[taille0]
    for _essai in range(12):                       # un type sans cible possible est retiré du tirage
        if not poids_t:
            return None
        type_ = choix_pondere(r, poids_t)
        for taille in ordre_tailles:
            q = construire_offre(r, type_, taille, jour, lieu, donneur, monde, villages, niveau, n, s, pris, seed, num)
            if q:
                return q
        poids_t.pop(type_)
        # un type de combat sans cible : on retire d'abord parmi les autres types de combat,
        # pour que les quêtes sans combat ne prennent pas toute la place (elles ont toujours une cible)
        combat = {t: p for t, p in poids_t.items() if t in TYPES_COMBAT}
        if type_ in TYPES_COMBAT and combat:
            poids_t = combat
    return None

def construire_offre(r, type_, taille, jour, lieu, donneur, monde, villages, niveau, n, s, pris, seed, num):
    T = N.TAILLES[taille]
    dmax = REGLES["distance_max"][taille]
    qid = f"tab-{jour}-{lieu['id']}-{num}"
    cible, groupes, points, dist, jours_obj, extra = {}, [], 0, 0, 1, {}
    partielle, echec_csq = None, ""
    ref = seuil(s, REGLES["reference"][taille])
    if type_ in ("nettoyer", "chasser", "recuperer", "sauver", "defendre", "parler", "escorter", "enqueter"):
        cands = cibles_combat(type_, monde, taille, s, dmax, pris)
        if type_ == "escorter":
            dest = [v for v in villages_proches(seed) if v["dist"] <= dmax]
            if not dest:
                return None
        if not cands:
            return None
        groupes = r.choice(cands)
        points = round(sum(map(points_groupe, groupes)))
        dist = groupes[0]["dist"]
        esp = nom_groupe(groupes)
        g0 = groupes[0]
        base = {"groupes": [g["id"] for g in groupes], "case": f"<case du groupe {g0['id']}>", "zone": g0["zone"],
                "nom_lieu": g0["lieu"], "distance": dist}
        if type_ == "nettoyer":
            cible = dict(base, site=g0["site"], condition="tous les groupes du site tués, en fuite ou soumis")
            jours_obj = max(1, round(len(groupes) / 4))
            partielle = "chef enfui : moitié de l'or, quête réussie"
            echec_csq = csq_menace(dist)
        elif type_ == "chasser":
            cible = dict(base, espece=g0["membres"][0][0]["nom"], nombre=g0["membres"][0][1],
                         condition="tous les membres du groupe tués ou en fuite")
            partielle = "au moins la moitié du groupe tuée : moitié de l'or"
            echec_csq = csq_menace(dist)
        elif type_ == "recuperer":
            obj = r.choice(OBJETS)
            cible = dict(base, objet=obj, condition="objet ramassé sur le groupe vaincu (objet_ramasse) puis rendu au donneur")
            extra["objet"] = obj
            echec_csq = "l'objet est perdu ; le donneur ne propose plus de quête pendant 30 jours"
        elif type_ == "sauver":
            capt, accord = r.choice(CAPTIFS)
            extra["accord"] = accord
            cible = dict(base, captif=capt, compagnon=r.random() < REGLES["chance_compagnon_sauver"],
                         condition="captif libéré (captif_libere) puis ramené vivant au donneur")
            extra["captif"] = capt
            echec_csq = "le captif meurt : 1 habitant de moins, et −1 de renommée de plus chez le donneur"
        elif type_ == "defendre":
            dans = r.randint(*REGLES["raid_dans_jours"])
            cible = dict(base, lieu=lieu["id"], jour_du_raid=jour + dans,
                         condition="le raid est repoussé (raid_repousse) : le groupe est tué ou en fuite avant d'atteindre le lieu, ou vaincu sur place")
            extra["jours"] = dans
            partielle = "raid repoussé mais un bâtiment hors murs a été pillé : moitié de l'or"
            echec_csq = "le raid réussit (règle des raids de [05]) : un bâtiment hors murs pillé, 7 jours d'arrêt"
        elif type_ == "parler":
            dd = REGLES["parler_dd"][taille]
            cible = dict(base, test={"competence": "persuasion", "caracteristique": "charisme", "dd": dd},
                         alternatives={"payer_po": round(points * 0.5), "rang_faction": "Amical chez la faction du groupe, s'il en a une"},
                         condition="le groupe accepte (dialogue_reussi) : il quitte la case pour sa zone, il ne compte plus comme menace ; le combattre fait aussi réussir la quête, avec la moitié de l'or")
            partielle = "le groupe a été combattu au lieu d'être convaincu : moitié de l'or"
            echec_csq = "le groupe se sent menacé : il raide la route du donneur dans les 7 jours"
        elif type_ == "escorter":
            v = r.choice(dest)
            pnj = r.choice(PNJ_ESCORTE)
            dist = v["dist"]
            cible = {"pnj": pnj, "depart": lieu["id"], "destination": v["id"], "nom_destination": v["nom"],
                     "distance": dist, "embuscade": {"groupe": g0["id"], "a_mi_route": True},
                     "condition": "le PNJ arrive vivant à destination (arrivee_case)"}
            extra.update(pnj=pnj, destination=v["nom"])
            points = round(points_groupe(g0) * 1.5)          # le risque de perdre le PNJ compte
            jours_obj = 0
            partielle = "convoi arrivé avec des pertes : moitié de l'or"
            echec_csq = "le PNJ meurt ; chez le marchand, prix +10 % pendant 30 jours" if donneur["id"] == "pnj-marchand" \
                else "le PNJ meurt ; le donneur ne propose plus de quête pendant 30 jours"
        elif type_ == "enqueter":
            nb, dd = REGLES["indices"][taille]
            mef = r.choice(MEFAITS)
            lieux_ind = ["un PNJ de la ville (Perspicacité)", "le lieu du méfait (Investigation)",
                         "les environs (Survie)", "un témoin d'un village (Persuasion)"][:nb]
            cible = {"indices": [{"ou": l, "dd": dd + i} for i, l in enumerate(lieux_ind)],
                     "coupable": {"groupe": g0["id"], "cache": True},
                     "condition": "tous les indices trouvés (indice_trouve) : le coupable est révélé sur la carte, et le donneur offre aussitôt une quête Chasser de même taille sur ce groupe (gratuite, hors tableau)",
                     "test_rate": "un indice raté se retente le lendemain, au même DD"}
            extra["mefait"] = mef
            jours_obj = nb
            echec_csq = "le coupable frappe à l'aube suivante : raid sur un bâtiment hors murs"
    elif type_ == "explorer":
        lo, hi = {"petite": (6, 12), "moyenne": (12, 24), "majeure": (24, 40)}[taille]
        dist = r.randint(lo, hi)
        nom = r.choice(LIEUX)
        cible = {"zone": f"<zone jamais vue à {dist} cases>", "case": "<case de repère de la zone>", "nom_lieu": nom,
                 "distance": dist, "condition": "un héros entre sur la case (case_exploree) et en revient"}
        extra["lieu_cible"] = nom
        points = round(ref); jours_obj = 1
        echec_csq = "la zone reste inconnue ; le donneur ne repropose pas d'exploration pendant 30 jours"
    elif type_ == "livrer":
        vs = [v for v in villages_proches(seed) if v["dist"] <= dmax]
        if not vs:
            return None
        v = r.choice(vs)
        res = r.choice(list(REGLES["prix_ressource_po"]))
        qte = REGLES["livrer_quantite"][taille]
        valeur = qte * REGLES["prix_ressource_po"][res]
        dist = v["dist"]
        cible = {"ressource": res, "quantite": qte, "destination": v["id"], "nom_destination": v["nom"], "distance": dist,
                 "remboursement_po": round(valeur), "condition": "la quantité est remise au chef du village (objet_livre)"}
        extra.update(destination=v["nom"], ressource=res, quantite=qte)
        points = round(ref); jours_obj = 0
        partielle = "au moins la moitié livrée : or et remboursement au prorata"
        echec_csq = "le village a faim : prospérité −10 % pendant 30 jours"
    elif type_ == "construire":
        if taille != "petite":
            return None                    # construire est toujours petite : le bâtiment reste au joueur
        bid, nom, cout, nom_de = r.choice(BATIMENTS_QUETE)
        cible = {"batiment": bid, "nombre": 3 if bid == "batiments-maison" else 1, "lieu": lieu["id"],
                 "condition": "le bâtiment est fini (batiment_fini) dans le délai ; il appartient à la ville du joueur"}
        extra.update(batiment=nom, batiment_de=nom_de, cout=cout)
        points = 0; jours_obj = 10; dist = 0
        echec_csq = "le donneur retire son aide : la moitié promise n'est pas versée"
    else:
        return None

    or_ = round(points * T["or_par_point"] * r.uniform(1 - 0.1, 1 + 0.1))
    if type_ == "construire":
        or_ = round(extra["cout"] * 0.5)   # la moitié du prix, versée à la fin ; pas de prime en plus
    delai = N.delai_quete(dist, 1.0, jours_obj)
    if type_ == "defendre":
        delai = extra["jours"]
    lieu_c = cible.get("nom_lieu", extra.get("lieu_cible", ""))
    esp_t = nom_groupe(groupes) if groupes else ""
    if type_ == "nettoyer" and groupes:
        esp_t = "des " + pluriel(nom_espece(groupes[0]["membres"][0][0]))
    marqueurs = {"donneur": ARTICLE_DONNEUR.get(donneur["role"], "le " + donneur["role"]), "lieu": lieu["nom"],
                 "lieu_cible": lieu_c, "de_lieu_cible": de(lieu_c), "a_lieu_cible": a(lieu_c), "espece": esp_t,
                 "objet": extra.get("objet", ""), "captif": extra.get("captif", ""), "pnj": extra.get("pnj", ""),
                 "destination": extra.get("destination", ""), "ressource": extra.get("ressource", ""),
                 "quantite": extra.get("quantite", ""), "batiment": extra.get("batiment", ""), "jours": delai,
                 "or": or_, "mefait": extra.get("mefait", "")}
    rt = N.flux(seed, "quete", qid, "texte")
    variante = rt.choice(TEXTES["types"][type_][taille])
    forme = forme_accord(groupes, type_)
    textes = {k: remplir(v, marqueurs, forme) for k, v in variante.items()}
    return {
     "id": qid, "type": type_, "taille": taille, "titre": textes["titre"], "texte": textes["offre"], "textes": textes,
     "donneur": {k: donneur[k] for k in ("id", "role", "faction")} | ({"lieu": lieu["id"]}),
     "cible": cible, "points_menace": points,
     "offerte_le": jour, "accepter_avant": jour + REGLES["duree_offre_jours"],
     "delai_jours": delai, "or_base_po": or_, "or_po": or_, "xp_part": T["xp"], "renommee": T["renommee"],
     "conseille": f"{conseille(groupes, niveau)} personnage(s)" if groupes else None,
     "anneau": max(1, -(-cible["distance"] // 6)) if cible.get("distance") else None,
     "statut": "offerte", "echeance": -1, "cause_echec": "",
     "echec": {"causes": causes_echec(type_), "renommee": -1, "consequence": echec_csq},
     "partielle": partielle, "flux_hasard": ["quete", "tableau", jour, lieu["id"], num],
    }

def csq_menace(dist):
    return ("le groupe pille un bâtiment hors murs à l'aube suivante (règle des raids de [05])" if dist <= 12
            else f"le groupe se renforce : +{int(REGLES['renfort_echec'] * 100)} % d'effectif (dans le plafond de sa zone)")

def causes_echec(type_):
    c = ["échéance dépassée", "abandon", "donneur mort"]
    if type_ in ("nettoyer", "recuperer", "sauver"):
        c.append("fuite du site (R17)")
    if type_ == "chasser":
        c.append("cible tuée par un autre")
    if type_ == "escorter":
        c.append("PNJ escorté mort")
    if type_ == "sauver":
        c.append("captif mort")
    if type_ == "defendre":
        c.append("raid réussi")
    if type_ == "parler":
        c.append("dialogue raté sans autre solution (or ou rang) avant l'échéance")
    return c

_VILLAGES = {}
def villages_proches(seed):
    return _VILLAGES.get(seed, [])

# --- le tableau d'une semaine --------------------------------------------------------------
def tableau_semaine(seed, jour, monde, app, pris=None):
    pris = set() if pris is None else pris
    niveau = N.niveau_joueur_normal(jour); n = nb_heros(jour)
    offres = []
    lieux = [{"id": "capitale", "nom": "la capitale"}] * REGLES["offres_capitale"]
    for num, lieu in enumerate(lieux):
        q = generer_offre(seed, jour, lieu, num, monde, villages_proches(seed), niveau, n, pris)
        if q:
            offres.append(q); pris.update(q["cible"].get("groupes", []))
    for v in villages_amicaux(seed, app, jour):
        d = dict(DONNEUR_VILLAGE, id=f"chef-{v['id']}", faction=v["faction"])
        q = generer_offre(seed, jour, {"id": v["id"], "nom": v["nom"]}, 0, monde, villages_proches(seed), niveau, n, pris, d)
        if q:
            offres.append(q); pris.update(q["cible"].get("groupes", []))
    return offres

def preparer(seed, app, bestiaire):
    _VILLAGES[seed] = [v for v in N.monde(seed, app) if not v["joueur"]]
    return monde_simule(seed, bestiaire)

if __name__ == "__main__":
    app = json.load(open(N.EXPORT))["categories"]
    best = N.charger_bestiaire()
    if "--json" in sys.argv:
        ex = {}
        for seed in range(1, 400):
            m = preparer(seed, app, best)
            for jour in (1, 22, 64, 120, 302):
                for q in tableau_semaine(seed, jour, m, app):
                    ex.setdefault(q["type"], q)
            if len(ex) == 11:
                break
        json.dump({"_regle": "Offres du tableau de la ville, une par type (fil [04], Proposé). Les <…> sont remplis par le jeu (cases réelles).",
                   "reglages": REGLES, "offres": [ex[t] for t in REGLES["poids_type"] if t in ex]},
                  open(N.os.path.join(N.ICI, "tableau_exemples.json"), "w"), ensure_ascii=False, indent=1)
        print("types :", sorted(ex))
        sys.exit()
    # exemples
    m = preparer(1, app, best)
    for jour in (1, 64, 302):
        print(f"\n== Seed 1, jour {jour} (niveau {N.niveau_joueur_normal(jour):.1f}, {nb_heros(jour)} héros) ==")
        for q in tableau_semaine(1, jour, m, app):
            print(f"- [{q['type']}, {q['taille']}] {q['titre']} — {q['texte']} | {q['points_menace']} pts, "
                  f"{q['or_po']} po, délai {q['delai_jours']} j, conseillé {q['conseille']}")
    # mesure sur 1 000 seeds, jours 1 à 1 200
    types, tailles, vides, offres_mois, or_moy, conseil = collections.Counter(), collections.Counter(), 0, [], [], collections.Counter()
    eq_moy = []
    NB = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    for seed in range(1, NB + 1):
        m = preparer(seed, app, best)
        tues = set(); racc = N.flux(seed, "simulation", "joueur")
        tot = 0; eq = 0
        for jour in range(1, 1201, 7):
            pris = set(tues)               # une offre réserve sa cible pendant sa semaine ; une cible tuée l'est pour de bon
            offs = tableau_semaine(seed, jour, m, app, pris)
            attendues = REGLES["offres_capitale"] + len(villages_amicaux(seed, app, jour))
            vides += attendues - len(offs)
            for q in offs:
                types[q["type"]] += 1; tailles[q["taille"]] += 1; tot += 1
                eq += {"petite": 0.4, "moyenne": 1, "majeure": 2}[q["taille"]]
                if q["conseille"]:
                    conseil[int(q["conseille"][0]) <= nb_heros(jour)] += 1
            # le joueur accepte une offre de combat 1 semaine sur 3 (≈ 1,4 par mois, le besoin mesuré en 4.6) : sa cible meurt
            combat = [q for q in offs if q["cible"].get("groupes")]
            if combat and racc.random() < 1 / 3:
                tues.update(racc.choice(combat)["cible"]["groupes"])
        offres_mois.append(tot / 40); eq_moy.append(eq / 40)
    print(f'({NB} seeds)')
    tt = sum(types.values())
    print("\n== 1 000 seeds, jours 1 à 1 200 ==")
    print(f"offres par mois : {sum(offres_mois)/NB:.1f} ; équivalent en quêtes moyennes offertes par mois : {sum(eq_moy)/NB:.1f}")
    print("types :", ", ".join(f"{t} {100*c/tt:.0f} %" for t, c in types.most_common()))
    print("tailles :", ", ".join(f"{t} {100*c/tt:.0f} %" for t, c in tailles.most_common()))
    print(f"offres manquées faute de cible : {vides} ({100*vides/(vides+tt):.1f} %)")
    print(f"offres de combat faisables par le groupe du joueur (conseillé <= ses héros) : {100*conseil[True]/max(1,sum(conseil.values())):.0f} %")
