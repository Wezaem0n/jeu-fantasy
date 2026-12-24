class_name QuetesHistoire
extends RefCounted
## Les quêtes ouvertes par les événements d'une histoire. Elles commencent d'elles-mêmes à
## l'annonce et finissent par une issue de l'événement : « gagne », ou « perd » à l'aube qui
## suit l'échéance. Les chiffres sont dans regles.json, « histoire.quetes » (Proposé).
##
## Une quête est un dictionnaire sauvegardé tel quel :
## {id, type, taille, titre, offre, etape, case, echeance, groupe, points, statut, interroges, tests}.
## « etape » et « case » disent ce qu'il faut faire maintenant, et où :
##   vaincre    battre le groupe posé sur la case (il peut se déplacer) ;
##   arriver    aller sur la case (le convoi, une fois l'embuscade battue) ;
##   observer   entrer sur la case du camp, gardée ;
##   revenir    rentrer à la base avec ce qu'on a vu ;
##   convaincre réussir un test sur la case (OrdreParlerHistoire : rallier le clan, gâcher
##              le festin), ou battre le groupe voisin ;
##   enqueter   interroger les PNJ à la base, puis accuser (OrdreParlerHistoire).
## Statuts : en_cours, reussie, echouee.

const ETAPES := {"convoi": "vaincre", "emissaire": "vaincre", "traque": "vaincre", "clans": "convaincre",
	"faiblesse": "observer", "espion": "enqueter", "mine": "vaincre", "festin": "convaincre", "duel": "vaincre"}


## Les réglages d'une quête : ceux de l'histoire (« histoire.par_histoire.<id>.quetes »), sinon
## les communs (« histoire.quetes », la horde).
static func _r(partie: Partie, id_ev: String, h: Histoire = null) -> Dictionary:
	if h != null and (h.config.get("quetes", {}) as Dictionary).has(id_ev):
		return h.config["quetes"][id_ev]
	return partie.reglages.valeur("histoire.quetes." + id_ev, {})


## La case du test d'une quête « convaincre » : le clan de la horde, ou le lieu de la quête.
static func case_du_test(h: Histoire, q: Dictionary) -> Vector2i:
	if q.has("case_test"):
		return Vector2i(int(q["case_test"][0]), int(q["case_test"][1]))
	return h.lieux.get("clan", h.lieux["base"])


static func de(h: Histoire, id_ev: String) -> Dictionary:
	for q in h.quetes:
		if str(q["id"]) == id_ev:
			return q
	return {}


## Une quête marquée « a_portee » n'arrive que si les héros peuvent être à la base à temps :
## les tueurs ne frappent pas pendant que le joueur est à l'autre bout de la carte.
static func est_jouable(partie: Partie, h: Histoire, e: Dictionary) -> bool:
	if partie == null or e["quete"] == null:
		return true
	var regle := _r(partie, str(e["id"]), h)
	return not bool(regle.get("a_portee", false)) or jours_de_marche(partie, [h.lieux["base"]]) <= int(regle.get("delai_jours", 3))


static func creer(h: Histoire, partie: Partie, e: Dictionary, jour: int) -> Dictionary:
	var id_ev := str(e["id"])
	var contenu: Dictionary = e["quete"]
	var q := {"id": id_ev, "type": str(contenu["type"]), "taille": str(contenu["taille"]),
		"titre": h.variante(id_ev, "titre", contenu["titre"]), "offre": h.variante(id_ev, "offre", contenu["offre"]),
		"etape": str(ETAPES[id_ev]) if ETAPES.has(id_ev) else str(_r(partie, id_ev, h).get("etape", "vaincre")) if partie else "vaincre", "case": [0, 0], "echeance": h.dernier_jour(), "groupe": -1, "points": 0,
		"statut": "en_cours", "interroges": [], "tests": {}}
	if partie == null:
		return q
	var base: Vector2i = h.lieux["base"]
	var etapes: Array = []
	var case_du_groupe := base
	match id_ev:
		"convoi":
			case_du_groupe = _embuscade(partie, base, h.lieux["village"])
			etapes = [case_du_groupe, h.lieux["village"]]
		"emissaire":
			case_du_groupe = h.lieux["camp"]
			var chemin := _chemin(partie, h.lieux["camp"], h.lieux["site"])
			q["chemin"] = chemin.map(func(c: Vector2i) -> Array: return [c.x, c.y])
			q["depart"] = jour
			etapes = [h.lieux["site"]]
		"traque":
			case_du_groupe = _case_libre_a_cote(partie, base)
			etapes = [base]
		"mine":
			case_du_groupe = _case_de_la_mine(h, partie)
			etapes = [case_du_groupe]
		"duel":
			case_du_groupe = h.lieux["clan"]
			etapes = [case_du_groupe]
		"clans", "festin":
			case_du_groupe = _case_libre_a_cote(partie, h.lieux["clan"])
			etapes = [h.lieux["clan"]]
		"faiblesse":
			case_du_groupe = h.lieux["camp"]
			etapes = [h.lieux["camp"], base]
		"espion":
			etapes = [base]
		_:
			# Les autres histoires : le lieu vient des réglages de la quête.
			var lieu := str(_r(partie, id_ev, h).get("lieu", "base"))
			var ici: Vector2i = base
			match lieu:
				"route":
					ici = _embuscade(partie, base, h.lieux["village"])
				"pres_du_village":
					ici = _case_de_la_mine(h, partie, id_ev)
				_:
					ici = h.lieux.get(lieu, base)
			if q["etape"] == "convaincre":
				q["case_test"] = _paire(ici)
				case_du_groupe = _case_libre_a_cote(partie, ici)
			elif q["etape"] == "enqueter":
				ici = base
			else:
				case_du_groupe = _case_libre_a_cote(partie, ici) if ici == base else ici
			etapes = [ici]
	var regle := _r(partie, id_ev, h)
	q["case"] = _paire(case_du_test(h, q) if q["etape"] == "convaincre" else case_du_groupe)
	# Jamais une échéance impossible : au moins le temps d'y marcher, plus un jour.
	var delai := maxi(int(regle.get("delai_jours", 3)), jours_de_marche(partie, etapes) + 1)
	q["echeance"] = mini(jour + delai, int(regle.get("jour_max", h.dernier_jour())))
	if regle.has("part_difficile"):
		var flux := Hasard.flux(h.seed_partie, Histoire.DOMAINE, h.cles([id_ev, "groupe"]))
		var membres := GroupesHistoire.composer(flux, partie, GroupesHistoire.xp_cible(partie, float(regle["part_difficile"])), [], false,
			regle.get("monstres", h.reglage(partie, "monstres", [])), str(h.reglage(partie, "monstre_prefere", "")))
		q["points"] = roundi(GroupesHistoire.xp_ajustee(membres, 4, partie.catalogue))
		q["groupe"] = h.poser_groupe(partie, case_du_groupe, membres, id_ev)
		if case_du_groupe == partie.position:
			h.engager(partie, q["groupe"])
	return q


## L'aube : l'émissaire avance, puis les quêtes en retard échouent.
static func aube(h: Histoire, partie: Partie, jour: int) -> void:
	for q in h.quetes:
		if q["statut"] != "en_cours":
			continue
		if jour > int(q["echeance"]):
			finir(h, partie, q, "perd", jour)
		elif q.has("chemin") and partie:
			_avancer(h, partie, q, jour)


static func finir(h: Histoire, partie: Partie, q: Dictionary, issue: String, jour: int = 0) -> void:
	if q["statut"] != "en_cours":
		return
	q["statut"] = "reussie" if issue == "gagne" else "echouee"
	h.retirer_groupe(partie, int(q["groupe"]))
	var quand := jour if partie == null else partie.horloge.jour
	h.resoudre(partie, str(q["id"]), issue, quand)
	if issue == "gagne":
		h.recompenser(partie, str(q["taille"]), int(q["points"]))


static func apres_combat(h: Histoire, partie: Partie, groupe: Dictionary, issue: String) -> void:
	var q := de(h, str(groupe["histoire"]))
	if q.is_empty() or q["statut"] != "en_cours":
		return
	var gagne := ["victoire", "monstres_fuient"].has(issue)
	match str(q["id"]):
		"convoi":
			if gagne:
				# La route est libre : il reste à mener le convoi au village.
				h.retirer_groupe(partie, int(q["groupe"]))
				q["etape"] = "arriver"
				q["case"] = _paire(h.lieux["village"])
				sur_case(h, partie)
		"faiblesse":
			if gagne:
				h.retirer_groupe(partie, int(q["groupe"]))
				q["etape"] = "revenir"
				q["case"] = _paire(h.lieux["base"])
			elif ["heros_fuient", "defaite"].has(issue):
				finir(h, partie, q, "perd")
		_:
			if gagne and bool(_r(partie, str(q["id"]), h).get("retour", false)) and not ETAPES.has(str(q["id"])):
				# Rapporter ce qu'on est venu chercher (la baliste, le cœur détruit) : rentrer à la base.
				h.retirer_groupe(partie, int(q["groupe"]))
				q["etape"] = "revenir"
				q["case"] = _paire(h.lieux["base"])
			elif gagne:
				finir(h, partie, q, "gagne")


## Les héros entrent sur une case : une quête qui attendait leur arrivée se termine.
static func sur_case(h: Histoire, partie: Partie) -> void:
	for q in h.quetes:
		if q["statut"] == "en_cours" and ["arriver", "revenir"].has(q["etape"]) and case_de(q) == partie.position:
			finir(h, partie, q, "gagne")


static func case_de(q: Dictionary) -> Vector2i:
	return Vector2i(int(q["case"][0]), int(q["case"][1]))


# --- L'enquête --------------------------------------------------------------------------

## Les PNJ à interroger : le donneur, le garde, et l'allié s'il vit.
static func temoins(h: Histoire, id_ev: String = "") -> Array[String]:
	var liste: Array[String] = ["donneur", "allie", "garde"]
	var e := h.evenement(id_ev) if not id_ev.is_empty() else {}
	if e.get("quete") is Dictionary and (e["quete"] as Dictionary).has("indices") and not (e["quete"]["indices"] as Dictionary).has("garde"):
		liste.clear()
		for pnj: String in e["quete"]["indices"]:
			if not pnj.begins_with("_"):
				liste.append(pnj)
	if h.faits.has("allie_mort"):
		liste.erase("allie")
	return liste


## Ce que dit un témoin de l'espion ; si l'allié est mort, le garde dit aussi son indice.
static func indice(h: Histoire, id_ev: String, pnj: String) -> String:
	var indices: Dictionary = h.evenement(id_ev)["quete"]["indices"]
	var texte := h.variante(id_ev, "indice:" + pnj, indices[pnj])
	if pnj == "garde" and h.faits.has("allie_mort"):
		texte += " " + h.variante(id_ev, "indice:allie", indices["allie"])
	return texte


# --- La carte ---------------------------------------------------------------------------

static func _paire(c: Vector2i) -> Array:
	return [c.x, c.y]


static func _chemin(partie: Partie, depart: Vector2i, arrivee: Vector2i) -> Array[Vector2i]:
	var budget := int(partie.reglages.valeur("histoire.lieux.marche_max", 80)) * 2
	return OrdreMarcher.chemin_dans(OrdreMarcher.cases_atteignables(partie, budget, arrivee, depart), arrivee)


## Les jours de marche pour passer par ces cases depuis la position du groupe.
static func jours_de_marche(partie: Partie, etapes: Array) -> int:
	var cout := 0
	var ici := partie.position
	for etape: Vector2i in etapes:
		for c in _chemin(partie, ici, etape):
			cout += partie.monde().cout(c)
		ici = etape
	return ceili(float(cout) / CarteMonde.POINTS_PAR_JOUR)


## Au milieu de la route, sur une case sans autre groupe si possible.
static func _embuscade(partie: Partie, base: Vector2i, village: Vector2i) -> Vector2i:
	var chemin := _route(partie, base, village)
	var milieu := chemin.size() / 2
	for ecart in range(0, maxi(1, milieu - 1)):
		for i: int in [milieu + ecart, milieu - ecart]:
			if i >= 1 and i < chemin.size() - 1 and partie.population().groupes_sur(chemin[i]).is_empty():
				return chemin[i]
	return chemin[milieu]


## La vraie route entre les deux lieux si elle existe, sinon le chemin le moins cher.
static func _route(partie: Partie, base: Vector2i, village: Vector2i) -> Array[Vector2i]:
	var route: Array[Vector2i] = []
	for r: Array in partie.monde().etablissements.routes:
		if (r[0] == base and r[-1] == village) or (r[0] == village and r[-1] == base):
			route.assign(r)
			return route
	return _chemin(partie, base, village)


## La mine de fer : une case à 2 ou 3 cases du village, sans autre groupe si possible.
static func _case_de_la_mine(h: Histoire, partie: Partie, id_ev: String = "mine") -> Vector2i:
	var village: Vector2i = h.lieux["village"]
	var proches := OrdreMarcher.cases_atteignables(partie, 12, null, village).keys().filter(func(c: Vector2i) -> bool:
		return CarteMonde.distance(c, village) in [2, 3] and c != h.lieux["base"])
	var libres := proches.filter(func(c: Vector2i) -> bool: return partie.population().groupes_sur(c).is_empty())
	if proches.is_empty():
		return _case_libre_a_cote(partie, village)
	return Hasard.flux(h.seed_partie, Histoire.DOMAINE, h.cles([id_ev, "case"])).choisir(proches if libres.is_empty() else libres)


static func _case_libre_a_cote(partie: Partie, centre: Vector2i) -> Vector2i:
	var voisines := CarteMonde.voisines(centre).filter(func(c: Vector2i) -> bool: return OrdreMarcher.case_franchissable(partie, c))
	for c: Vector2i in voisines:
		if c != partie.position and partie.population().groupes_sur(c).is_empty():
			return c
	return voisines[0] if not voisines.is_empty() else centre


## L'émissaire marche régulièrement pour arriver au site à l'aube qui suit l'échéance.
static func _avancer(h: Histoire, partie: Partie, q: Dictionary, jour: int) -> void:
	var chemin: Array = q["chemin"]
	var duree := int(q["echeance"]) - int(q["depart"]) + 1
	var i := chemin.size() * (jour - int(q["depart"])) / duree - 1
	if i < 0 or partie.rencontre_en_attente == int(q["groupe"]):
		return
	q["case"] = chemin[i]
	partie.population().groupes[int(q["groupe"])]["case"] = case_de(q)
	if case_de(q) == partie.position and partie.rencontre_en_attente < 0:
		h.engager(partie, int(q["groupe"]))
