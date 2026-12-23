class_name Etablissements
extends RefCounted
## Les villes et villages de la carte, et les routes qui les relient (génération « au
## hasard mais crédible », Alexandre, 15 déc. ; règles de [01] et [05], Proposé :
## economie_villages_factions_v1.json « placement_villes_faction » et
## villages_pnj_v1.json « reseau »).
##
## Ordre : les villes de faction (capitale sur le foyer, puis les autres villes),
## la plaque tournante, les autres villages, puis les routes. La plaque tournante est
## notée en regardant les villes de faction, d'où leur calcul en premier.
## - Foyer d'une faction : une case tirée par la seed dans ses biomes (une case au hasard,
##   donc une grande région de son biome attire plus qu'une petite), à 18 cases au moins
##   de la ville du joueur (30 si hostile). Un royaume ou un peuple pose sa capitale sur la
##   case de rivière ou de côte la plus proche à 3 cases ou moins, s'il y en a une.
## - Autres villes à 8 à 20 cases de la capitale, dans son biome si possible. Territoire :
##   les cases à 24 cases ou moins d'une de ses villes.
## - Un siège (ordre, culte, académie, cercle, cour…) se pose à 6 à 24 cases de la capitale
##   de son premier allié posé. Capitales de deux factions en guerre : 24 cases au moins ;
##   de deux alliés : 40 au plus si la carte le permet.
## - Entre deux villes : 12 cases au moins ; entre un village et tout autre lieu : 6.
## - Plaque tournante à 8 à 12 cases de la ville du joueur, sur la case la mieux notée
##   (rivière +2, plaine +1, vers la ville de faction non hostile la plus proche +1).
## - 12 villages au départ, plaque tournante comprise : 2 fois sur 3 dans le territoire
##   de leur faction, sinon dans leurs anneaux préférés ; dans leurs biomes ; près d'une
##   rivière si leur fiche le demande.
## - Routes : la plaque tournante est reliée aux villages avec commerce à 12 cases ou
##   moins, aux autres plaques tournantes à 30 cases ou moins et (ajout du fil [06],
##   Proposé (provisoire)) à la ville du joueur. Une route est le plus court chemin par les
##   cases franchissables (pas l'eau des lacs), en réutilisant les routes déjà tracées.
##   Sur une route, entrer sur une case coûte « routes.cout » (1) ; elle passe les
##   rivières par un pont.
## Ordre fixe des factions (puissance, puis id) : la seed suffit à refaire la carte.

const DOMAINE: String = "villes"
const CHEMIN_VILLAGES: String = "res://donnees/reglages/villages_pnj_v1.json"
const TYPES_SIEGE: Array[String] = ["ordre", "ordre_religieux", "ordre_militaire", "academie_magie",
	"cercle_druidique", "culte", "puissance"]
## Les mots des fiches (champ « biomes ») vers les biomes de la carte.
const MOTS_BIOMES: Array = [
	["forêt tempérée", "foret_temperee"], ["forêt ancienne", "foret_ancienne_et_feerique"],
	["féerique", "foret_ancienne_et_feerique"], ["plaine", "plaines_et_prairies"],
	["prairie", "plaines_et_prairies"], ["colline", "collines"], ["montagne", "montagnes"],
	["côte", "cotes"], ["rivière", "rivieres_et_lacs"], ["marais", "marais"],
	["désert", "desert"], ["toundra", "toundra_et_glaciers"], ["ruine", "ruines_cimetieres_tertres"],
	["crypte", "ruines_cimetieres_tertres"], ["souterrain", "souterrains"], ["volcan", "volcans_et_terres_brulees"],
	["terres désolées", "volcans_et_terres_brulees"], ["jungle", "jungle"],
]

## Les lieux : {id, nom, genre ("capitale", "ville", "plaque_tournante", "village",
## "cercle_de_pierres"),
## faction (id ou ""), village (id de villages_pnj_v1 ou ""), case: Vector2i, hostile: bool,
## auberge: bool, temple: bool}. Auberge et temple : champs de villages_pnj_v1 (fil [05],
## 15 déc.) ; une ville de faction a les deux.
var lieux: Array[Dictionary] = []
## Les factions qui n'ont pas trouvé de place : elles n'existent qu'en rumeur.
var hors_carte: Array[String] = []
## Les routes, chacune d'un bout à l'autre (Array[Vector2i]).
var routes: Array = []

var _carte: CarteMonde
var _reglages: Reglages
var _biome_id: Dictionary = {}
## Par case : son biome (id court) et si c'est de l'eau (calculés une fois).
var _biome_case: Dictionary = {}
var _eau: Dictionary = {}
## Les cases trop proches d'un lieu déjà posé pour une ville, pour un village.
var _interdit_ville: Dictionary = {}
var _interdit_village: Dictionary = {}
## Les cases de terre, dans l'ordre fixe de l'hexagone.
var _terre: Array[Vector2i] = []


static func generer(carte: CarteMonde, catalogue: Catalogue, reglages: Reglages) -> Etablissements:
	var e := Etablissements.new()
	e._carte = carte
	e._reglages = reglages
	var aquatiques: Dictionary = {}
	for fiche in carte.biomes:
		e._biome_id[fiche.identifiant] = str(fiche.valeur("id", ""))
		aquatiques[fiche.identifiant] = str(fiche.valeur("famille", "")) == Rivieres.AQUATIQUE
	for c in CarteMonde.cases_de_l_hexagone(carte.rayon):
		var b: StringName = carte.cases[c]["biome"]
		e._biome_case[c] = str(e._biome_id.get(b, ""))
		if aquatiques.get(b, false):
			e._eau[c] = true
		else:
			e._terre.append(c)
	if catalogue == null or carte.cases.is_empty():
		return e
	e._placer_factions(catalogue)
	e._placer_plaque_tournante()
	e._placer_villages()
	e._tracer_routes()
	e._placer_cercle_de_pierres()
	return e


func _r(cle: String, defaut: Variant) -> Variant:
	return _reglages.valeur("carte.etablissements." + cle, defaut)


## Les biomes de la carte que nomme le texte d'une fiche (« plaines, collines, rivières »).
static func biomes_du_texte(texte: String) -> Array[String]:
	var liste: Array[String] = []
	for morceau in texte.to_lower().split(","):
		var trouve := false
		for paire: Array in MOTS_BIOMES:
			if morceau.contains(paire[0]):
				trouve = true
				if not liste.has(paire[1]):
					liste.append(paire[1])
		if not trouve and morceau.contains("forêt"):
			for id in ["foret_temperee", "foret_ancienne_et_feerique"]:
				if not liste.has(id):
					liste.append(id)
	return liste


func biome_id(case_axiale: Vector2i) -> String:
	return _biome_case.get(case_axiale, "")


func pres_d_une_riviere(case_axiale: Vector2i, portee: int = 1) -> bool:
	if _carte.riviere(case_axiale) >= 0:
		return true
	for c in _carte.cases_autour(case_axiale, portee):
		if _carte.riviere(c) >= 0:
			return true
	return false


## Pose un lieu et note les cases devenues trop proches pour d'autres lieux.
func _ajouter(lieu: Dictionary) -> void:
	lieux.append(lieu)
	var c: Vector2i = lieu["case"]
	var est_ville: bool = lieu["genre"] == "capitale" or lieu["genre"] == "ville"
	var d_village := int(_r("distance_village", 6))
	for v in _carte.cases_autour(c, (int(_r("distance_ville", 12)) if est_ville else d_village) - 1):
		_interdit_ville[v] = true
	for v in _carte.cases_autour(c, d_village - 1):
		_interdit_village[v] = true


func lieu_sur(case_axiale: Vector2i) -> Dictionary:
	for lieu in lieux:
		if lieu["case"] == case_axiale:
			return lieu
	return {}


func villes_de(faction: String) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for lieu in lieux:
		if lieu["faction"] == faction and (lieu["genre"] == "capitale" or lieu["genre"] == "ville"):
			liste.append(lieu)
	return liste


## Les cases du territoire de la faction (clés d'un dictionnaire).
func territoire_de(faction: String) -> Dictionary:
	var cases_t: Dictionary = {}
	for lieu in villes_de(faction):
		for c in _carte.cases_autour(lieu["case"], int(_r("territoire", 24))):
			cases_t[c] = true
	return cases_t


## Vrai si la case est dans le territoire de la faction (24 cases d'une de ses villes).
func dans_le_territoire(case_axiale: Vector2i, faction: String) -> bool:
	var portee := int(_r("territoire", 24))
	for lieu in villes_de(faction):
		if CarteMonde.distance(case_axiale, lieu["case"]) <= portee:
			return true
	return false


# --- Villes de faction -----------------------------------------------------------

func _placer_factions(catalogue: Catalogue) -> void:
	var factions: Array[FicheData] = []
	for fiche in catalogue.categorie(&"factions"):
		var eco: Variant = fiche.valeur("economie", {})
		if eco is Dictionary and int((eco as Dictionary).get("villes_depart", 0)) > 0:
			factions.append(fiche)
	factions.sort_custom(func(a: FicheData, b: FicheData) -> bool:
		var sa := TYPES_SIEGE.has(str(a.valeur("type", "")))
		var sb := TYPES_SIEGE.has(str(b.valeur("type", "")))
		if sa != sb:
			return not sa
		var pa := int(a.valeur("puissance", 0))
		var pb := int(b.valeur("puissance", 0))
		if pa != pb:
			return pa > pb
		return str(a.valeur("id", "")) < str(b.valeur("id", "")))
	for fiche in factions:
		_placer_faction(fiche)


func _relations(fiche: FicheData, genre: String) -> Array[String]:
	var liste: Array[String] = []
	for r: Variant in fiche.valeur("relations", []):
		if r is Dictionary and str((r as Dictionary).get("relation", "")) == genre:
			liste.append(str((r as Dictionary).get("faction", "")))
	return liste


func _capitale_de(faction: String) -> Dictionary:
	for lieu in lieux:
		if lieu["faction"] == faction and lieu["genre"] == "capitale":
			return lieu
	return {}


## Une case où une ville peut se poser : sur la terre, loin des autres lieux.
func _case_libre_pour_ville(c: Vector2i, distance_joueur: int) -> bool:
	return not _eau.has(c) and not _interdit_ville.has(c) and CarteMonde.distance(c, Vector2i.ZERO) >= distance_joueur


func _placer_faction(fiche: FicheData) -> void:
	var id := str(fiche.valeur("id", ""))
	var hostile := str(fiche.valeur("attitude_depart", "")) == "hostile"
	var type_faction := str(fiche.valeur("type", ""))
	var flux := Hasard.flux(_carte.seed_partie, DOMAINE, [id])
	var distance_joueur := int(_r("distance_joueur_hostile", 30)) if hostile else int(_r("distance_joueur", 18))
	var biomes := biomes_du_texte(str(fiche.valeur("biomes", "")))
	var en_guerre := _relations(fiche, "guerre")
	var allies := _relations(fiche, "alliance")
	# Les capitales déjà posées des ennemis (24 cases au moins) et des alliés (40 au plus).
	var ennemies: Array[Vector2i] = []
	for autre in en_guerre:
		var cap := _capitale_de(autre)
		if not cap.is_empty():
			ennemies.append(cap["case"])
	var amies: Array[Vector2i] = []
	for allie in allies:
		var cap := _capitale_de(allie)
		if not cap.is_empty():
			amies.append(cap["case"])
	var d_guerre := int(_r("distance_guerre", 24))
	var d_allies := int(_r("distance_allies_max", 40))
	var possibles: Array[Vector2i] = []
	for c in _terre:
		if not _case_libre_pour_ville(c, distance_joueur):
			continue
		var ok := true
		for e in ennemies:
			if CarteMonde.distance(c, e) < d_guerre:
				ok = false
				break
		if ok:
			possibles.append(c)
	# Un siège se pose près de la capitale de son premier allié posé.
	if TYPES_SIEGE.has(type_faction) and not amies.is_empty():
		var cap_allie := amies[0]
		var s_min := int(_r("siege_min", 6))
		var s_max := int(_r("siege_max", 24))
		var pres: Array[Vector2i] = []
		for c in possibles:
			var d := CarteMonde.distance(c, cap_allie)
			if d >= s_min and d <= s_max:
				pres.append(c)
		if not pres.is_empty():
			possibles = pres
	# Deux alliés : 40 cases au plus, si la carte le permet.
	var proches: Array[Vector2i] = []
	for c in possibles:
		var ok := true
		for a in amies:
			if CarteMonde.distance(c, a) > d_allies:
				ok = false
				break
		if ok:
			proches.append(c)
	if not proches.is_empty():
		possibles = proches
	var dans_biome := possibles.filter(func(c: Vector2i) -> bool: return biomes.has(biome_id(c)))
	if not dans_biome.is_empty():
		possibles.assign(dans_biome)
	if possibles.is_empty():
		hors_carte.append(id)
		return
	var foyer: Vector2i = possibles[flux.entier(0, possibles.size() - 1)]
	var capitale := foyer
	if type_faction == "royaume" or type_faction == "peuple":
		var meilleure := 99
		for c: Vector2i in possibles:
			var d := CarteMonde.distance(c, foyer)
			if d <= int(_r("capitale_eau_max", 3)) and d < meilleure \
					and (_carte.riviere(c) >= 0 or biome_id(c) == "cotes" or _touche_la_cote(c)):
				meilleure = d
				capitale = c
	var nom := fiche.nom
	_ajouter({"id": "%s#0" % id, "nom": nom, "genre": "capitale", "faction": id, "village": "",
		"case": capitale, "hostile": hostile, "auberge": true, "temple": true})
	var biome_capitale := biome_id(capitale)
	var nombre := int((fiche.valeur("economie", {}) as Dictionary).get("villes_depart", 1))
	for n in range(1, nombre):
		var autour: Array[Vector2i] = []
		for c in _carte.cases_autour(capitale, int(_r("autres_villes_max", 20))):
			if CarteMonde.distance(c, capitale) >= int(_r("autres_villes_min", 8)) and _case_libre_pour_ville(c, distance_joueur):
				autour.append(c)
		if autour.is_empty():
			break
		var meme := autour.filter(func(c: Vector2i) -> bool: return biome_id(c) == biome_capitale)
		if meme.is_empty():
			meme = autour.filter(func(c: Vector2i) -> bool: return biomes.has(biome_id(c)))
		if not meme.is_empty():
			autour.assign(meme)
		_ajouter({"id": "%s#%d" % [id, n], "nom": nom, "genre": "ville", "faction": id, "village": "",
			"case": autour[flux.entier(0, autour.size() - 1)], "hostile": hostile,
			"auberge": true, "temple": true})


## Le cercle de pierres isolé du Cercle druidique, un de ses grands temples (religions_v1
## de [05], Proposé) : en forêt ou en collines, à 12 cases ou plus de toute ville (celle du
## joueur comprise) et hors de portée des villages. Posé après les routes, avec son propre
## tirage : le reste de la carte ne change pas.
func _placer_cercle_de_pierres() -> void:
	var biomes: Array = _reglages.valeur("religion.cercle_isole_biomes", [])
	var d_min := int(_reglages.valeur("religion.cercle_isole_distance_ville_min", 12))
	var villes: Array[Vector2i] = [Vector2i.ZERO]
	for lieu in lieux:
		if lieu["genre"] == "capitale" or lieu["genre"] == "ville":
			villes.append(lieu["case"])
	var possibles: Array[Vector2i] = []
	for c in _terre:
		if not biomes.has(biome_id(c)) or _interdit_village.has(c):
			continue
		var loin := true
		for v in villes:
			if CarteMonde.distance(c, v) < d_min:
				loin = false
				break
		if loin:
			possibles.append(c)
	if possibles.is_empty():
		return
	var flux := Hasard.flux(_carte.seed_partie, DOMAINE, ["cercle_de_pierres"])
	_ajouter({"id": "cercle-de-pierres", "nom": "Cercle de pierres", "genre": "cercle_de_pierres",
		"faction": "cercle_druidique", "village": "", "case": possibles[flux.entier(0, possibles.size() - 1)],
		"hostile": false, "auberge": false, "temple": false})


func _touche_la_cote(c: Vector2i) -> bool:
	for v in CarteMonde.voisines(c):
		if _carte.contient(v) and biome_id(v) == "cotes":
			return true
	return false


# --- Villages ----------------------------------------------------------------------

static func villages_pnj() -> Array:
	var lu: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHEMIN_VILLAGES))
	return (lu as Dictionary).get("villages", []) if lu is Dictionary else []


func _case_libre_pour_village(c: Vector2i, distance_min: int) -> bool:
	return not _eau.has(c) and not _interdit_village.has(c) and CarteMonde.distance(c, Vector2i.ZERO) >= distance_min


func _placer_plaque_tournante() -> void:
	var flux := Hasard.flux(_carte.seed_partie, DOMAINE, ["plaque_tournante"])
	var types: Array = []
	for v: Dictionary in villages_pnj():
		if bool(v.get("plaque_tournante", false)) and int(v.get("au_depart", 0)) > 0:
			types.append(v)
	if types.is_empty():
		return
	var village: Dictionary = types[flux.entier(0, types.size() - 1)]
	# La ville de faction non hostile la plus proche donne une direction.
	var cible := Vector2i.ZERO
	var meilleure := 9999
	for lieu in lieux:
		var d := CarteMonde.distance(lieu["case"], Vector2i.ZERO)
		if not bool(lieu["hostile"]) and d < meilleure:
			meilleure = d
			cible = lieu["case"]
	var candidates: Array = []
	for c in _carte.cases_autour(Vector2i.ZERO, int(_r("plaque_max", 12))):
		if CarteMonde.distance(c, Vector2i.ZERO) >= int(_r("plaque_min", 8)) \
				and _case_libre_pour_village(c, int(village.get("distance_min", 6))):
			candidates.append(c)
	flux.melanger(candidates)
	var meilleur_score := -1
	var choix := Vector2i.ZERO
	for c: Vector2i in candidates:
		var score := 0
		if pres_d_une_riviere(c, 0):
			score += 2
		if biome_id(c) == "plaines_et_prairies":
			score += 1
		if cible != Vector2i.ZERO and _vers(c, cible) > 0.5:
			score += 1
		if score > meilleur_score:
			meilleur_score = score
			choix = c
	if meilleur_score < 0:
		return
	_ajouter(_lieu_village(village, choix, "plaque_tournante"))


## Le cosinus de l'angle entre la direction de la case et celle de la cible (depuis la ville).
static func _vers(c: Vector2i, cible: Vector2i) -> float:
	var a := Vector2(c.x + c.y * 0.5, c.y * 0.8660254)
	var b := Vector2(cible.x + cible.y * 0.5, cible.y * 0.8660254)
	return a.normalized().dot(b.normalized())


func _lieu_village(village: Dictionary, c: Vector2i, genre: String) -> Dictionary:
	return {"id": str(village.get("id", "")), "nom": str(village.get("nom", "")), "genre": genre,
		"faction": str(village.get("faction", "")), "village": str(village.get("id", "")), "case": c,
		"hostile": bool(village.get("hostile", false)), "auberge": bool(village.get("auberge", false)),
		"temple": bool(village.get("temple", false))}


func _placer_villages() -> void:
	var total := int(_r("villages_au_depart", 12))
	var deja := lieux.filter(func(l: Dictionary) -> bool: return l["genre"] == "plaque_tournante").size()
	var pool: Array = []
	for v: Dictionary in villages_pnj():
		if int(v.get("au_depart", 0)) > 0 and not bool(v.get("plaque_tournante", false)):
			pool.append(v)
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["id"]) < str(b["id"]))
	Hasard.flux(_carte.seed_partie, DOMAINE, ["villages"]).melanger(pool)
	var part_territoire := float(_r("part_dans_le_territoire", 2.0 / 3.0))
	for village: Dictionary in pool:
		if deja >= total:
			break
		var flux := Hasard.flux(_carte.seed_partie, DOMAINE, ["village", str(village["id"])])
		var distance_min := int(village.get("distance_min", 6))
		var biomes := biomes_du_texte(str(village.get("biomes", "")))
		var faction := str(village.get("faction", ""))
		var libres: Array[Vector2i] = []
		for c in _terre:
			if _case_libre_pour_village(c, distance_min):
				libres.append(c)
		var possibles: Array = []
		if faction != "" and not villes_de(faction).is_empty() and flux.reel() < part_territoire:
			var territoire := territoire_de(faction)
			possibles = libres.filter(func(c: Vector2i) -> bool: return territoire.has(c))
		if possibles.is_empty():
			var anneaux: Array = village.get("anneaux_preferes", [1, 10])
			possibles = libres.filter(func(c: Vector2i) -> bool:
				var p := _carte.anneau(c)
				return p >= int(anneaux[0]) and p <= int(anneaux[1]))
		var dans_biome := possibles.filter(func(c: Vector2i) -> bool: return biomes.has(biome_id(c)))
		if not dans_biome.is_empty():
			possibles = dans_biome
		if str(village.get("placement", "")).contains("rivière") or biomes.has("rivieres_et_lacs"):
			var pres := possibles.filter(func(c: Vector2i) -> bool: return pres_d_une_riviere(c))
			if not pres.is_empty():
				possibles = pres
		if possibles.is_empty():
			continue
		_ajouter(_lieu_village(village, possibles[flux.entier(0, possibles.size() - 1)], "village"))
		deja += 1


# --- Routes ------------------------------------------------------------------------

func _tracer_routes() -> void:
	var commerce: Dictionary = {}
	for v: Dictionary in villages_pnj():
		commerce[str(v.get("id", ""))] = bool(v.get("commerce", false))
	var plaques := lieux.filter(func(l: Dictionary) -> bool: return l["genre"] == "plaque_tournante")
	var liaisons: Array = []
	for plaque: Dictionary in plaques:
		liaisons.append([plaque["case"], Vector2i.ZERO])
		for lieu in lieux:
			var d := CarteMonde.distance(lieu["case"], plaque["case"])
			if lieu == plaque:
				continue
			if lieu["genre"] == "plaque_tournante" and d <= int(_r("routes.plaques_max", 30)):
				if str(lieu["id"]) > str(plaque["id"]):
					liaisons.append([plaque["case"], lieu["case"]])
			elif lieu["genre"] == "village" and bool(commerce.get(lieu["village"], false)) \
					and d <= int(_r("routes.villages_max", 12)):
				liaisons.append([plaque["case"], lieu["case"]])
	var cout_route := int(_r("routes.cout", 1))
	for paire: Array in liaisons:
		var chemin := _plus_court_chemin(paire[0], paire[1], cout_route)
		if chemin.is_empty():
			continue
		for c in chemin:
			var info: Dictionary = _carte.cases[c]
			info["route"] = true
			info["cout"] = cout_route
		routes.append(chemin)


func _franchissable(c: Vector2i) -> bool:
	return _carte.contient(c) and (not _eau.has(c) or _carte.riviere(c) >= 0)


func _plus_court_chemin(depart: Vector2i, arrivee: Vector2i, cout_route: int) -> Array[Vector2i]:
	var couts: Dictionary = {depart: 0}
	var depuis: Dictionary = {}
	var tas := TasMin.new()
	var ordre := 0
	tas.pousser(0.0, ordre, depart)
	while not tas.vide():
		var c: Vector2i = tas.retirer()
		if c == arrivee:
			break
		for v in CarteMonde.voisines(c):
			if not _franchissable(v):
				continue
			var info: Dictionary = _carte.cases[v]
			var pas := cout_route if bool(info.get("route", false)) else int(info["cout"])
			var total: int = couts[c] + pas
			if not couts.has(v) or total < int(couts[v]):
				couts[v] = total
				depuis[v] = c
				ordre += 1
				tas.pousser(float(total), ordre, v)
	var chemin: Array[Vector2i] = []
	if not couts.has(arrivee):
		return chemin
	var c := arrivee
	while c != depart:
		chemin.push_front(c)
		c = depuis[c]
	chemin.push_front(depart)
	return chemin
