class_name PoolPnj
extends RefCounted
## Le pool des PNJ aventuriers (Alexandre, 15 déc., Validé : une seule règle avec ou sans
## ville, remplace R2 et les candidats tirés de l'auberge ; chiffres Validés le 22 déc., de [03] et
## [05], progression-groupe/pnj_aventuriers.json et ville-territoire/v1/nomade_v1.json).
##
## - Départ : 1 PNJ par village non hostile avec auberge (champ « auberge » de [05]), 2 à la
##   plaque tournante, 3 par ville de faction non hostile. Ville du joueur : les candidats du jour 1 (niveaux 1 à 3).
## - Chacun a un facteur m tiré une fois : 0,5 à 1,0, ou 1,2 une fois sur 10. Niveau =
##   arrondi(m × niveau_normal(jour)), au moins 1 ; à chaque mois il devient le plus grand
##   du niveau actuel et de cette valeur.
## - Arrivées : chaque mois, 1 pour 5 lieux non hostiles (au moins 1), dans un lieu à 40 cases
##   ou moins du groupe ; 1 sur 4 vient chercher le groupe (plancher √(L̄² − 670)). Au plus 3
##   PNJ non recrutés par lieu : au-delà, le plus ancien part.
## - Départs : sans recrutement pendant 90 jours, il part vers un autre lieu.
## - L'auberge de la ville du joueur attire chaque semaine le PNJ le plus proche, à 40 cases
##   ou moins ; sans auberge, rien.
## Entrée du pool : {personnage (dict), prime_po, lieu (id du lieu), m, jour (arrivée au lieu)}.
## Les PNJ présents dans la ville du joueur sont dans Partie.candidats_auberge (même forme).

const DOMAINE := "pnj_aventuriers"
const PAR_GENRE := {"village": 1, "plaque_tournante": 2, "ville": 3, "capitale": 3}


static func _r(reglages: Reglages, cle: String, defaut: Variant) -> Variant:
	return reglages.valeur("pnj_aventuriers." + cle, defaut)


## Les lieux non hostiles de la carte où vivent des PNJ aventuriers (ceux qui ont une auberge).
static func lieux(carte: CarteMonde) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	if carte == null or carte.etablissements == null:
		return liste
	for lieu: Dictionary in carte.etablissements.lieux:
		if not bool(lieu.get("hostile", false)) and PAR_GENRE.has(str(lieu["genre"])) \
				and bool(lieu.get("auberge", true)):
			liste.append(lieu)
	return liste


static func tirer_m(flux: FluxHasard, reglages: Reglages) -> float:
	if flux.reussite(int(_r(reglages, "chance_fort_pct", 10))):
		return float(_r(reglages, "m_fort", 1.2))
	return lerpf(float(_r(reglages, "m_min", 0.5)), float(_r(reglages, "m_max", 1.0)), flux.reel())


static func niveau_pour(m: float, jour: int, reglages: Reglages) -> int:
	return clampi(roundi(m * Auberge.niveau_normal(jour, reglages)), 1, Progression.NIVEAU_MAX)


## Un PNJ du pool, tiré par la seed (domaine « pnj_aventuriers », clé propre).
static func creer(seed_partie: int, cle: String, lieu: String, jour: int, niveau_min: int,
		catalogue: Catalogue, reglages: Reglages) -> Dictionary:
	var flux := Hasard.flux(seed_partie, DOMAINE, [cle])
	var m := tirer_m(flux, reglages)
	var niveau := maxi(niveau_min, niveau_pour(m, jour, reglages))
	var p := Auberge.creer_compagnon(flux, cle, niveau, seed_partie, catalogue, reglages)
	var chance := int(reglages.valeur("auberge.chance_preference_part", 50))
	p.preference = &"part" if Hasard.flux(seed_partie, DOMAINE, [cle, "preference"]).reussite(chance) else &"solde"
	p.statut = p.preference
	return {"personnage": p.vers_dict(), "prime_po": Auberge.prime_selon_statut(niveau, p.statut, reglages),
		"lieu": lieu, "m": m, "jour": jour}


## Les PNJ de départ, lieu par lieu.
static func depart(seed_partie: int, carte: CarteMonde, catalogue: Catalogue, reglages: Reglages) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for lieu in lieux(carte):
		for i in int(PAR_GENRE[str(lieu["genre"])]):
			pool.append(creer(seed_partie, "depart-%s-%d" % [lieu["id"], i + 1], str(lieu["id"]), 1, 1, catalogue, reglages))
	return pool


## Donne un facteur m aux candidats du jour 1 de la ville du joueur (tirage à part).
static func donner_m(candidats: Array[Dictionary], seed_partie: int, reglages: Reglages) -> void:
	for i in candidats.size():
		if not candidats[i].has("m"):
			candidats[i]["m"] = tirer_m(Hasard.flux(seed_partie, DOMAINE, ["ville", i + 1, "m"]), reglages)
			candidats[i]["lieu"] = "ville"
			candidats[i]["jour"] = 1


## Le 1er du mois : chaque PNJ non recruté monte au plus grand de son niveau et de
## arrondi(m × niveau_normal(jour)) ; l'XP et la prime suivent.
static func progresser(liste: Array[Dictionary], jour: int, seed_partie: int, catalogue: Catalogue, reglages: Reglages) -> void:
	for entree in liste:
		var p := Personnage.depuis_dict(entree["personnage"])
		var cible := niveau_pour(float(entree.get("m", 0.75)), jour, reglages)
		if cible <= p.niveau:
			continue
		p.xp = Progression.xp_pour_niveau(cible)
		Progression.appliquer(p, seed_partie, catalogue)
		entree["personnage"] = p.vers_dict()
		if int(entree["prime_po"]) > 0:
			entree["prime_po"] = Auberge.prime_selon_statut(p.niveau, p.statut, reglages)


## Les arrivées du mois (mois numéroté depuis 1). « position » : la case du groupe ;
## « niveau_moyen » : celui du groupe, pour les arrivées qui viennent le chercher.
static func arrivees(pool: Array[Dictionary], mois: int, jour: int, position: Vector2i, niveau_moyen: float,
		seed_partie: int, carte: CarteMonde, catalogue: Catalogue, reglages: Reglages) -> Array[Dictionary]:
	var tous := lieux(carte)
	var portee := int(_r(reglages, "portee_cases", 40))
	var proches := tous.filter(func(l: Dictionary) -> bool: return CarteMonde.distance(l["case"], position) <= portee)
	var arrives: Array[Dictionary] = []
	if proches.is_empty():
		return arrives
	var nombre := maxi(1, tous.size() / int(_r(reglages, "lieux_par_arrivee", 5)))
	var flux := Hasard.flux(seed_partie, DOMAINE, ["arrivees", mois])
	for i in nombre:
		var lieu: Dictionary = flux.choisir(proches)
		var plancher := 1
		if flux.reussite(int(_r(reglages, "attires_pct", 25))):
			plancher = roundi(sqrt(maxf(1.0, niveau_moyen * niveau_moyen - 670.0)))
		var entree := creer(seed_partie, "arrivee-%d-%d" % [mois, i + 1], str(lieu["id"]), jour, plancher, catalogue, reglages)
		pool.append(entree)
		arrives.append(entree)
		limiter(pool, str(lieu["id"]), int(_r(reglages, "max_par_lieu", 3)))
	return arrives


## Au plus « maximum » PNJ dans un lieu : les plus anciens partent.
static func limiter(liste: Array[Dictionary], lieu: String, maximum: int) -> void:
	var ici := liste.filter(func(e: Dictionary) -> bool: return str(e["lieu"]) == lieu)
	while ici.size() > maximum:
		var plus_ancien: Dictionary = ici[0]
		for e: Dictionary in ici:
			if int(e["jour"]) < int(plus_ancien["jour"]):
				plus_ancien = e
		liste.erase(plus_ancien)
		ici.erase(plus_ancien)


## Sans recrutement pendant 90 jours, un PNJ part vers un autre lieu non hostile.
static func departs(pool: Array[Dictionary], jour: int, seed_partie: int, carte: CarteMonde, reglages: Reglages) -> void:
	var tous := lieux(carte)
	if tous.size() < 2:
		return
	var delai := int(_r(reglages, "depart_apres_jours", 90))
	for e in pool:
		if jour - int(e["jour"]) < delai:
			continue
		var autres := tous.filter(func(l: Dictionary) -> bool: return str(l["id"]) != str(e["lieu"]))
		var flux := Hasard.flux(seed_partie, DOMAINE, ["depart", str(e["personnage"].get("cle_hasard", "")), jour])
		e["lieu"] = str((flux.choisir(autres) as Dictionary)["id"])
		e["jour"] = jour


## L'auberge de la ville du joueur attire le PNJ le plus proche (40 cases ou moins) :
## il quitte le pool pour la liste de la ville. Renvoie l'entrée, ou {}.
static func attirer_a_l_auberge(pool: Array[Dictionary], candidats: Array[Dictionary], case_ville: Vector2i,
		jour: int, carte: CarteMonde, reglages: Reglages) -> Dictionary:
	var portee := int(_r(reglages, "portee_cases", 40))
	var meilleur: Dictionary = {}
	var meilleure_distance := portee + 1
	for e in pool:
		var lieu := lieu_de(carte, str(e["lieu"]))
		if lieu.is_empty():
			continue
		var d := CarteMonde.distance(lieu["case"], case_ville)
		if d < meilleure_distance:
			meilleure_distance = d
			meilleur = e
	if meilleur.is_empty():
		return {}
	pool.erase(meilleur)
	meilleur["lieu"] = "ville"
	meilleur["jour"] = jour
	candidats.append(meilleur)
	limiter(candidats, "ville", int(_r(reglages, "max_par_lieu", 3)))
	return meilleur


static func lieu_de(carte: CarteMonde, id: String) -> Dictionary:
	for lieu in lieux(carte):
		if str(lieu["id"]) == id:
			return lieu
	return {}


## Les PNJ présents sur cette case (un lieu de la carte), dans l'ordre du pool.
static func presents(pool: Array[Dictionary], carte: CarteMonde, case_axiale: Vector2i) -> Array[Dictionary]:
	var ici: Array[Dictionary] = []
	for e in pool:
		var lieu := lieu_de(carte, str(e["lieu"]))
		if not lieu.is_empty() and lieu["case"] == case_axiale:
			ici.append(e)
	return ici
