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


func generer(nouvelle_graine: int) -> void:
	graine = nouvelle_graine
	_cases.clear()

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
	var fin := GrilleHex.case_vers_pixel(Vector2i(largeur - 1, hauteur - 1))
	return Rect2(
		Vector2(-marge, -marge),
		Vector2(fin.x + GrilleHex.largeur_case() * 0.5 + marge * 2.0, fin.y + marge * 2.0)
	)


func _draw() -> void:
	for case_carte: Vector2i in _cases:
		var type_case := type_de(case_carte)
		var centre := GrilleHex.case_vers_pixel(case_carte)
		var couleur := type_case.couleur if type_case else Color.MAGENTA
		draw_colored_polygon(GrilleHex.coins(centre), couleur)
		if type_case:
			_dessiner_symbole(type_case.symbole, centre, couleur)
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
