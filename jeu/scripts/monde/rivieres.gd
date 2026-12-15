class_name Rivieres
extends RefCounted
## Les rivières de la carte du monde (génération « au hasard mais crédible », Alexandre,
## 15 déc. ; règles de tracé Proposé (provisoire), fil [06]).
##
## - Chaque case connaît son « aval » : la case vers laquelle l'eau coule. On le calcule
##   par remplissage depuis les exutoires (bord de la carte et cases du biome aquatique,
##   les lacs) en montant toujours par la case la plus basse : l'eau ne reste jamais
##   coincée dans un creux, elle déborde par le col le plus bas.
## - Les sources sont tirées par la seed parmi les cases hautes (rang d'altitude
##   ≥ « altitude_source_min »), à « ecart_sources » cases au moins l'une de l'autre.
## - Une rivière suit l'aval depuis sa source jusqu'à un exutoire, ou jusqu'à une autre
##   rivière (confluent). Une rivière plus courte que « longueur_min » est oubliée.
## - Entrer sur une case de rivière coûte au moins « cout_min » (passer à gué ou nager :
##   terrain difficile, coût 2, règle D&D). Une route y fait un pont (coût de la route).

const AQUATIQUE: String = "aquatique"


## Trace les rivières sur la carte : pose cases[c]["riviere"] (numéro de la rivière)
## et rend la liste des rivières, chacune de la source à l'embouchure.
static func tracer(carte: CarteMonde, reglages: Reglages) -> Array:
	var nombre := int(reglages.valeur("carte.rivieres.nombre", 10))
	if nombre <= 0 or carte.cases.is_empty():
		return []
	var aval := calculer_aval(carte)
	var sources := _choisir_sources(carte, nombre,
		float(reglages.valeur("carte.rivieres.altitude_source_min", 0.8)),
		int(reglages.valeur("carte.rivieres.ecart_sources", 15)))
	var longueur_min := int(reglages.valeur("carte.rivieres.longueur_min", 8))
	var cout_min := int(reglages.valeur("carte.rivieres.cout_min", 2))
	var rivieres: Array = []
	var eau := biomes_aquatiques(carte)
	for source: Vector2i in sources:
		var trace: Array[Vector2i] = []
		var case_axiale := source
		var confluent := false
		while true:
			trace.append(case_axiale)
			if not aval.has(case_axiale):
				break
			case_axiale = aval[case_axiale]
			if carte.cases[case_axiale].has("riviere"):
				trace.append(case_axiale)
				confluent = true
				break
			if eau.has(carte.biome(case_axiale)):
				break
		if trace.size() < longueur_min:
			continue
		var numero := rivieres.size()
		for i in trace.size():
			var c: Dictionary = carte.cases[trace[i]]
			if confluent and i == trace.size() - 1:
				continue
			c["riviere"] = numero
			c["cout"] = maxi(int(c["cout"]), cout_min)
		rivieres.append(trace)
	return rivieres


static func est_aquatique(carte: CarteMonde, case_axiale: Vector2i) -> bool:
	return biomes_aquatiques(carte).has(carte.biome(case_axiale))


## Les biomes d'eau de la carte (clés d'un dictionnaire).
static func biomes_aquatiques(carte: CarteMonde) -> Dictionary:
	var liste: Dictionary = {}
	for fiche in carte.biomes:
		if str(fiche.valeur("famille", "")) == AQUATIQUE:
			liste[fiche.identifiant] = true
	return liste


## Pour chaque case qui n'est pas un exutoire, la case voisine vers laquelle l'eau coule.
## Remplissage par priorité (« priority flood ») depuis le bord et les lacs.
static func calculer_aval(carte: CarteMonde) -> Dictionary:
	var aval: Dictionary = {}
	var niveau: Dictionary = {}
	var tas := TasMin.new()
	var ordre := 0
	var eau := biomes_aquatiques(carte)
	for case_axiale in CarteMonde.cases_de_l_hexagone(carte.rayon):
		var bord := CarteMonde.distance(case_axiale, Vector2i.ZERO) == carte.rayon
		if bord or eau.has(carte.biome(case_axiale)):
			var h := float(carte.cases[case_axiale].get("altitude", 0.0))
			niveau[case_axiale] = h
			tas.pousser(h, ordre, case_axiale)
			ordre += 1
	while not tas.vide():
		var case_axiale: Vector2i = tas.retirer()
		var h: float = niveau[case_axiale]
		for voisine in CarteMonde.voisines(case_axiale):
			if not carte.cases.has(voisine) or niveau.has(voisine):
				continue
			var hv := maxf(h, float(carte.cases[voisine].get("altitude", 0.0)))
			niveau[voisine] = hv
			aval[voisine] = case_axiale
			tas.pousser(hv, ordre, voisine)
			ordre += 1
	return aval


static func _choisir_sources(carte: CarteMonde, nombre: int, altitude_min: float, ecart: int) -> Array[Vector2i]:
	var candidates: Array = []
	var eau := biomes_aquatiques(carte)
	for case_axiale in CarteMonde.cases_de_l_hexagone(carte.rayon):
		if float(carte.cases[case_axiale].get("altitude", 0.0)) >= altitude_min \
				and not eau.has(carte.biome(case_axiale)):
			candidates.append(case_axiale)
	Hasard.flux(carte.seed_partie, CarteMonde.DOMAINE, ["sources"]).melanger(candidates)
	var sources: Array[Vector2i] = []
	for case_axiale: Vector2i in candidates:
		var assez_loin := true
		for autre in sources:
			if CarteMonde.distance(case_axiale, autre) < ecart:
				assez_loin = false
				break
		if assez_loin:
			sources.append(case_axiale)
			if sources.size() >= nombre:
				break
	return sources

