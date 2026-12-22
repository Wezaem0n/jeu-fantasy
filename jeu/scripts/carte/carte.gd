class_name Carte
extends Node2D
## La carte du monde : elle crée les biomes, les dessine et calcule les déplacements.
##
## Comment la carte est générée (génération « procédurale ») :
## 1. On crée trois « bruits » : des valeurs aléatoires mais douces, qui changent
##    petit à petit d'une case à l'autre. Un pour l'altitude, un pour l'humidité,
##    un pour la température (plus froid vers le haut et le bas de la carte).
## 2. Pour chaque case, on cherche le biome dont les fourchettes contiennent ces
##    trois valeurs (voir BiomeData.correspond).
## 3. Dans ce biome, on choisit un type de case (ex. forêt dense ou clairière)
##    selon les proportions de la fiche.
## La même « graine » donne toujours la même carte.

signal carte_generee

@export var largeur: int = 48
@export var hauteur: int = 32
## Les biomes possibles. Ajoute ici un nouveau fichier de biome pour qu'il apparaisse.
@export var biomes: Array[BiomeData] = []
## Taille des continents : plus c'est petit, plus les zones sont grandes.
@export var frequence_bruit: float = 0.0013

var graine: int = 0

## Pour chaque case Vector2i : {"biome": BiomeData, "type": TypeCaseData}.
var _cases: Dictionary = {}
var _biomes_tries: Array[BiomeData] = []
## L'habillage d'une carte de partie (null pour l'ancien générateur, dessiné par _draw).
var peinte: CartePeinte
## Vrai quand la carte vient d'une partie (afficher_monde), faux pour l'ancien générateur.
var _carte_de_partie: bool = false
## Les rivières de la carte de partie, en points (centres des cases), pour le dessin.
var _rivieres_en_pixels: Array[PackedVector2Array] = []
const COULEUR_RIVIERE := Color(0.22, 0.5, 0.92)
const COULEUR_ROUTE := Color(0.55, 0.4, 0.22)
## Les routes et les lieux (villes, villages) de la carte de partie, pour le dessin.
var _routes_en_pixels: Array[PackedVector2Array] = []
## {centre: Vector2, genre: String, hostile: bool}.
var _lieux_en_pixels: Array[Dictionary] = []


func generer(nouvelle_graine: int) -> void:
	graine = nouvelle_graine
	_cases.clear()
	_carte_de_partie = false
	if peinte:
		peinte.queue_free()
		peinte = null

	_biomes_tries = biomes.duplicate()
	_biomes_tries.sort_custom(func(a: BiomeData, b: BiomeData) -> bool: return a.priorite > b.priorite)

	var bruit_altitude := _creer_bruit(graine, frequence_bruit, 5)
	var bruit_humidite := _creer_bruit(graine + 1, frequence_bruit * 1.3, 4)
	var bruit_temperature := _creer_bruit(graine + 2, frequence_bruit * 0.8, 3)
	var bruit_detail := _creer_bruit(graine + 3, frequence_bruit * 6.0, 2)

	var liste_cases: Array[Vector2i] = []
	var altitudes: Array[float] = []
	var humidites: Array[float] = []
	var temperatures: Array[float] = []
	var details: Array[float] = []

	for ligne in hauteur:
		for colonne in largeur:
			var case_carte := Vector2i(colonne, ligne)
			var p := GrilleHex.case_vers_pixel(case_carte)
			liste_cases.append(case_carte)
			altitudes.append(bruit_altitude.get_noise_2dv(p))
			humidites.append(bruit_humidite.get_noise_2dv(p))
			# Plus froid près des bords haut et bas, comme des pôles.
			var latitude := absf(float(ligne) / float(hauteur - 1) - 0.5) * 2.0
			temperatures.append(bruit_temperature.get_noise_2dv(p) * 0.6 - latitude)
			details.append(bruit_detail.get_noise_2dv(p))

	# On transforme chaque valeur en « rang » entre 0 et 1. Exemple : une altitude
	# de 0,3 veut dire « plus haute que 30 % des cases ». Ainsi, les fourchettes des
	# fiches correspondent directement à des pourcentages de la carte.
	altitudes = _en_rangs(altitudes)
	humidites = _en_rangs(humidites)
	temperatures = _en_rangs(temperatures)
	details = _en_rangs(details)

	for i in liste_cases.size():
		var biome := _trouver_biome(temperatures[i], humidites[i], altitudes[i])
		_cases[liste_cases[i]] = {
			"biome": biome,
			"type": biome.choisir_type_case(details[i]) if biome else null,
		}

	queue_redraw()
	carte_generee.emit()


## Couleur et symbole de chaque environnement de l'app, pour le dessin seulement.
const ASPECT_DES_ENVIRONNEMENTS := {
	&"biomes-plaines-et-prairies": [Color(0.61, 0.77, 0.42), "herbes"],
	&"biomes-foret-temperee": [Color(0.18, 0.42, 0.2), "arbres"],
	&"biomes-foret-ancienne-et-feerique": [Color(0.16, 0.36, 0.33), "arbres"],
	&"biomes-collines": [Color(0.66, 0.66, 0.37), "rochers"],
	&"biomes-montagnes": [Color(0.54, 0.5, 0.45), "montagne"],
	&"biomes-ruines-cimetieres-tertres": [Color(0.47, 0.44, 0.5), "rochers"],
}


## Montre la carte d'une partie (CarteMonde, tirée de la seed) au lieu d'en générer une.
## Les terrains et leurs coûts viennent des fiches Biome de l'app ; la
## ville de départ (axial 0, 0) tombe en coordonnées décalées (0, 0).
func afficher_monde(monde: CarteMonde, catalogue: Catalogue) -> void:
	graine = monde.seed_partie
	_cases.clear()
	_carte_de_partie = true
	var biomes_faits: Dictionary = {}
	for case_axiale: Vector2i in monde.cases:
		var infos: Dictionary = monde.cases[case_axiale]
		var id_biome: StringName = infos["biome"]
		if not biomes_faits.has(id_biome):
			biomes_faits[id_biome] = _biome_depuis_fiche(catalogue.fiche(id_biome))
		var biome: BiomeData = biomes_faits[id_biome]
		var type_case: TypeCaseData = biome.types_cases[0] if not biome.types_cases.is_empty() else null
		for t in biome.types_cases:
			if t.nom == infos["type"]:
				type_case = t
		# Le coût de la carte de partie (rivière : gué ou nage) prime sur celui du type.
		_cases[GrilleHex.axial_vers_case(case_axiale)] = {"biome": biome, "type": type_case,
			"cout": monde.cout(case_axiale)}
	_rivieres_en_pixels.clear()
	for trace: Array in monde.rivieres:
		var points := PackedVector2Array()
		for case_axiale: Vector2i in trace:
			points.append(GrilleHex.case_vers_pixel(GrilleHex.axial_vers_case(case_axiale)))
		_rivieres_en_pixels.append(points)
	_routes_en_pixels.clear()
	_lieux_en_pixels.clear()
	if monde.etablissements:
		for trace: Array in monde.etablissements.routes:
			var points := PackedVector2Array()
			for case_axiale: Vector2i in trace:
				points.append(GrilleHex.case_vers_pixel(GrilleHex.axial_vers_case(case_axiale)))
			_routes_en_pixels.append(points)
		for lieu: Dictionary in monde.etablissements.lieux:
			_lieux_en_pixels.append({"centre": GrilleHex.case_vers_pixel(GrilleHex.axial_vers_case(lieu["case"])),
				"genre": lieu["genre"], "hostile": lieu["hostile"]})
	if CartePeinte.disponible():
		if peinte == null:
			peinte = CartePeinte.new()
			add_child(peinte)
		peinte.afficher(monde)
	queue_redraw()
	carte_generee.emit()


static func _biome_depuis_fiche(fiche: FicheData) -> BiomeData:
	var biome := BiomeData.new()
	biome.nom = fiche.nom
	biome.identifiant = fiche.identifiant
	var aspect: Array = ASPECT_DES_ENVIRONNEMENTS.get(fiche.identifiant, [Color.GRAY, "aucun"])
	var cases: Array = fiche.valeur("cases", [])
	for i in cases.size():
		var donnees: Dictionary = cases[i]
		var type_case := TypeCaseData.new()
		type_case.nom = str(donnees.get("nom", ""))
		type_case.cout_deplacement = int(donnees.get("cout_deplacement", 1))
		type_case.bonus_defense = int(donnees.get("bonus_ca", 0))
		type_case.bonus_vision = int(donnees.get("modif_vision", 0))
		type_case.nourriture = int(donnees.get("nourriture", 0))
		type_case.production = int(donnees.get("production", 0))
		type_case.proportion = float(donnees.get("proportion_pct", 0))
		# Le premier type garde la couleur du biome, les suivants sont plus clairs.
		type_case.couleur = (aspect[0] as Color).lightened(0.12 * i)
		type_case.symbole = aspect[1] if i == 0 else "aucun"
		if fiche.identifiant == &"biomes-montagnes" and type_case.cout_deplacement >= 5:
			type_case.symbole = "pic"
		biome.types_cases.append(type_case)
	return biome


func case_existe(case_carte: Vector2i) -> bool:
	return _cases.has(case_carte)


func biome_de(case_carte: Vector2i) -> BiomeData:
	return _cases[case_carte]["biome"] if _cases.has(case_carte) else null


func type_de(case_carte: Vector2i) -> TypeCaseData:
	return _cases[case_carte]["type"] if _cases.has(case_carte) else null


## Coût pour entrer sur une case, ou -1 si on ne peut pas y aller de cette façon.
func cout_pour_entrer(case_carte: Vector2i, mode: String = "marche") -> int:
	var type_case := type_de(case_carte)
	if type_case == null or not type_case.est_franchissable(mode):
		return -1
	if mode == "marche" and _cases[case_carte].has("cout"):
		return maxi(type_case.cout_deplacement, int(_cases[case_carte]["cout"]))
	return type_case.cout_deplacement


## Toutes les cases qu'on peut atteindre avec « points » de mouvement.
## Renvoie un dictionnaire : case -> {"cout": total dépensé, "depuis": case précédente}.
## C'est l'algorithme de Dijkstra : on explore toujours d'abord la case la moins chère.
func cases_atteignables(depart: Vector2i, points: int, mode: String = "marche") -> Dictionary:
	var resultat := {depart: {"cout": 0, "depuis": depart}}
	var a_explorer: Array[Vector2i] = [depart]
	while not a_explorer.is_empty():
		# On prend la case la moins chère parmi celles qui restent.
		var meilleur_index := 0
		for i in a_explorer.size():
			if resultat[a_explorer[i]]["cout"] < resultat[a_explorer[meilleur_index]]["cout"]:
				meilleur_index = i
		var actuelle: Vector2i = a_explorer.pop_at(meilleur_index)
		var cout_actuel: int = resultat[actuelle]["cout"]

		for voisin in GrilleHex.voisins(actuelle):
			var cout_case := cout_pour_entrer(voisin, mode)
			if cout_case < 0:
				continue
			var nouveau_cout := cout_actuel + cout_case
			if nouveau_cout > points:
				continue
			if not resultat.has(voisin) or nouveau_cout < resultat[voisin]["cout"]:
				resultat[voisin] = {"cout": nouveau_cout, "depuis": actuelle}
				if not a_explorer.has(voisin):
					a_explorer.append(voisin)
	return resultat


## Reconstruit le chemin (sans la case de départ) à partir du résultat de cases_atteignables.
static func chemin_depuis(atteignables: Dictionary, arrivee: Vector2i) -> Array[Vector2i]:
	var chemin: Array[Vector2i] = []
	if not atteignables.has(arrivee):
		return chemin
	var actuelle := arrivee
	while atteignables[actuelle]["depuis"] != actuelle:
		chemin.push_front(actuelle)
		actuelle = atteignables[actuelle]["depuis"]
	return chemin


## Une case franchissable à pied, la plus proche possible du centre de la carte.
func case_de_depart() -> Vector2i:
	# Carte d'une partie : la ville de départ, au centre.
	if _carte_de_partie:
		return Vector2i.ZERO
	var centre := Vector2i(largeur / 2, hauteur / 2)
	var meilleure := centre
	var meilleure_distance := 1_000_000
	for case_carte: Vector2i in _cases:
		var type_case := type_de(case_carte)
		if type_case == null or not type_case.est_franchissable("marche"):
			continue
		# On préfère une case facile (coût 1) pour bien démarrer.
		var d := GrilleHex.distance(case_carte, centre) + (type_case.cout_deplacement - 1) * 3
		if d < meilleure_distance:
			meilleure_distance = d
			meilleure = case_carte
	return meilleure


## Rectangle (en pixels) qui contient toute la carte, utile pour la caméra.
func limites_en_pixels() -> Rect2:
	var marge := GrilleHex.TAILLE
	var limites := Rect2()
	var premiere := true
	for case_carte: Vector2i in _cases:
		var p := GrilleHex.case_vers_pixel(case_carte)
		if premiere:
			limites = Rect2(p, Vector2.ZERO)
			premiere = false
		else:
			limites = limites.expand(p)
	return limites.grow(marge * 1.5)


func _draw() -> void:
	# Une carte de partie est peinte par CartePeinte, bien plus vite que case par case.
	if _carte_de_partie and peinte:
		return
	for case_carte: Vector2i in _cases:
		var type_case := type_de(case_carte)
		var centre := GrilleHex.case_vers_pixel(case_carte)
		var couleur := type_case.couleur if type_case else Color.MAGENTA
		draw_colored_polygon(GrilleHex.coins(centre), couleur)
		if type_case:
			_dessiner_symbole(type_case.symbole, centre, couleur)
	for points in _rivieres_en_pixels:
		draw_polyline(points, COULEUR_RIVIERE, maxf(2.0, GrilleHex.TAILLE * 0.25), true)
	for points in _routes_en_pixels:
		draw_polyline(points, COULEUR_ROUTE, maxf(1.5, GrilleHex.TAILLE * 0.12), true)
	for lieu in _lieux_en_pixels:
		var t := GrilleHex.TAILLE
		var fond := Color(0.75, 0.2, 0.15) if lieu["hostile"] else Color(0.95, 0.92, 0.82)
		var centre: Vector2 = lieu["centre"]
		match str(lieu["genre"]):
			"capitale", "ville":
				var demi := t * (0.4 if lieu["genre"] == "capitale" else 0.3)
				var carre := Rect2(centre - Vector2(demi, demi), Vector2(demi, demi) * 2.0)
				draw_rect(carre, fond)
				draw_rect(carre, Color.BLACK, false, 1.5)
			_:
				draw_circle(centre, t * 0.22, fond)
				draw_arc(centre, t * 0.22, 0.0, TAU, 12, Color.BLACK, 1.5)
	# Les contours en dernier, pour qu'ils passent par-dessus.
	for case_carte: Vector2i in _cases:
		var points := GrilleHex.coins(GrilleHex.case_vers_pixel(case_carte))
		points.append(points[0])
		draw_polyline(points, Color(0, 0, 0, 0.18), 1.0)


## De petits dessins simples pour reconnaître les terrains d'un coup d'œil.
func _dessiner_symbole(symbole: String, centre: Vector2, couleur: Color) -> void:
	var fonce := couleur.darkened(0.35)
	var clair := couleur.lightened(0.35)
	var t := GrilleHex.TAILLE
	match symbole:
		"herbes":
			for dx in [-0.3, 0.0, 0.3]:
				var base := centre + Vector2(dx * t, 0.15 * t)
				draw_line(base, base + Vector2(-0.06 * t, -0.2 * t), fonce, 1.5)
				draw_line(base, base + Vector2(0.06 * t, -0.2 * t), fonce, 1.5)
		"arbres":
			for decalage in [Vector2(-0.3, 0.15), Vector2(0.3, 0.15), Vector2(0.0, -0.2)]:
				var c: Vector2 = centre + decalage * t
				draw_rect(Rect2(c + Vector2(-0.03 * t, 0.05 * t), Vector2(0.06 * t, 0.15 * t)), Color(0.3, 0.2, 0.1))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -0.3 * t), c + Vector2(0.18 * t, 0.07 * t), c + Vector2(-0.18 * t, 0.07 * t)
				]), fonce)
		"montagne", "pic":
			var hauteur_pic := 0.55 if symbole == "pic" else 0.4
			draw_colored_polygon(PackedVector2Array([
				centre + Vector2(-0.5 * t, 0.3 * t), centre + Vector2(0, -hauteur_pic * t), centre + Vector2(0.5 * t, 0.3 * t)
			]), fonce)
			draw_colored_polygon(PackedVector2Array([
				centre + Vector2(-0.12 * t, (-hauteur_pic + 0.17) * t), centre + Vector2(0, -hauteur_pic * t),
				centre + Vector2(0.12 * t, (-hauteur_pic + 0.17) * t)
			]), Color(0.95, 0.95, 0.97))
		"vagues":
			for dy in [-0.15, 0.15]:
				var y: float = centre.y + dy * t
				draw_arc(Vector2(centre.x - 0.15 * t, y), 0.15 * t, PI, TAU, 6, clair, 1.5)
				draw_arc(Vector2(centre.x + 0.15 * t, y), 0.15 * t, PI, TAU, 6, clair, 1.5)
		"dunes":
			draw_arc(centre + Vector2(-0.15 * t, 0.2 * t), 0.3 * t, PI * 1.15, PI * 1.85, 8, fonce, 2.0)
			draw_arc(centre + Vector2(0.2 * t, 0.35 * t), 0.25 * t, PI * 1.15, PI * 1.85, 8, fonce, 2.0)
		"roseaux":
			for dx in [-0.25, -0.05, 0.15, 0.3]:
				var base := centre + Vector2(dx * t, 0.25 * t)
				draw_line(base, base + Vector2(0, -0.4 * t), fonce, 1.5)
				draw_circle(base + Vector2(0, -0.4 * t), 0.05 * t, Color(0.4, 0.3, 0.15))
		"rochers":
			draw_circle(centre + Vector2(-0.15 * t, 0.1 * t), 0.15 * t, fonce)
			draw_circle(centre + Vector2(0.18 * t, 0.0), 0.11 * t, fonce)
		"neige":
			for decalage in [Vector2(-0.25, -0.1), Vector2(0.2, 0.15), Vector2(0.05, -0.3)]:
				draw_circle(centre + decalage * t, 0.06 * t, Color.WHITE)


func _trouver_biome(temperature: float, humidite: float, altitude: float) -> BiomeData:
	for biome in _biomes_tries:
		if biome.correspond(temperature, humidite, altitude):
			return biome
	# Aucun biome ne convient : on prend celui qui a la priorité la plus basse.
	return _biomes_tries.back() if not _biomes_tries.is_empty() else null


static func _creer_bruit(seed_bruit: int, frequence: float, octaves: int) -> FastNoiseLite:
	var bruit := FastNoiseLite.new()
	bruit.seed = seed_bruit
	bruit.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	bruit.frequency = frequence
	bruit.fractal_type = FastNoiseLite.FRACTAL_FBM
	bruit.fractal_octaves = octaves
	return bruit


static func _en_rangs(valeurs: Array[float]) -> Array[float]:
	var index := range(valeurs.size())
	index.sort_custom(func(a: int, b: int) -> bool: return valeurs[a] < valeurs[b])
	var rangs: Array[float] = []
	rangs.resize(valeurs.size())
	var dernier := maxf(1.0, valeurs.size() - 1.0)
	for position in index.size():
		rangs[index[position]] = position / dernier
	return rangs
