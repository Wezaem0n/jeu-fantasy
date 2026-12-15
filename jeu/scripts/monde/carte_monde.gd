class_name CarteMonde
extends RefCounted
## La carte du monde d'une partie, sans dessin (tâche 6.8) : elle se recalcule
## toujours pareil depuis la seed et les fiches Biome, donc elle n'est pas
## écrite dans la sauvegarde.
##
## Règles du jeu, « Le temps et la carte » :
## - Carte V1 : hexagone de rayon 60 autour de la ville de départ, 10 anneaux de 6 cases
##   (Proposé). La ville est la case (0, 0), hors anneau.
## - Zones de population : cases voisines de même biome et de même anneau, coupées en
##   zones de 15 à 40 cases (Validé : zone = biome ou morceau de biome ; Proposé : découpage).
##
## Les cases sont en coordonnées axiales (q, r), pointe en haut, comme GrilleHex.
## Le dessin (Carte) passe en coordonnées décalées avec GrilleHex.axial_vers_case.
##
## Génération (reprise du prototype de la PR #1, branchée sur Hasard) : trois bruits
## doux (altitude, humidité, température) ramenés en rangs de 0 à 100, puis le biome
## dont les fourchettes de la fiche (champ « generation ») sont les plus proches.
## Un quatrième bruit choisit le type de case dans le biome (champ « cases »).

const DOMAINE: String = "carte"
## 1 case = 3 km ; un héros à pied fait 8 cases par jour, 2 par action (Validé).
const POINTS_PAR_JOUR: int = 8
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]

var seed_partie: int = 0
## Les fiches qui ont servi à la générer (pas sauvegardé).
var catalogue: Catalogue
var rayon: int = 60
var largeur_anneau: int = 6
## Les fiches Biome utilisées, triées par id.
var biomes: Array[FicheData] = []
## Pour chaque case axiale : {biome: StringName, type: String, anneau: int, zone: int}.
var cases: Dictionary = {}
## Les zones, par numéro (index) : {numero, biome, anneau, cases: Array[Vector2i]}.
var zones: Array[Dictionary] = []
## Les rivières, chacune de la source à l'embouchure (Array[Vector2i]) ; voir Rivieres.
var rivieres: Array = []
## Les villes, villages et routes ; voir Etablissements.
var etablissements: Etablissements


## Les cartes déjà calculées : une carte ne change jamais une fois générée, et la même
## seed redonne la même carte, donc on peut la réutiliser (parties rechargées, tests).
static var _cartes_en_cache: Dictionary = {}
const TAILLE_DU_CACHE: int = 6


static func vider_le_cache() -> void:
	_cartes_en_cache.clear()


static func generer(seed_de_partie: int, catalogue: Catalogue, reglages: Reglages) -> CarteMonde:
	var cle := "%d|%d|%s" % [seed_de_partie, catalogue.get_instance_id(), JSON.stringify(reglages.valeur("carte", {}))]
	if _cartes_en_cache.has(cle):
		return _cartes_en_cache[cle]
	var carte := CarteMonde.new()
	carte.catalogue = catalogue
	carte.seed_partie = seed_de_partie
	carte.rayon = int(reglages.valeur("carte.rayon", 60))
	carte.largeur_anneau = int(reglages.valeur("carte.largeur_anneau", 6))
	for fiche in catalogue.categorie(&"biomes"):
		if fiche.tri == "v1" and fiche.valeur("generation") is Dictionary:
			carte.biomes.append(fiche)
	if carte.biomes.is_empty():
		push_error("Aucune fiche Biome de V1 pour générer la carte.")
		return carte
	carte._generer_biomes(float(reglages.valeur("carte.frequence_bruit", 0.012)))
	carte.zones = DecoupageZones.decouper(carte,
		int(reglages.valeur("carte.zone_min_cases", 15)), int(reglages.valeur("carte.zone_max_cases", 40)))
	carte.rivieres = Rivieres.tracer(carte, reglages)
	carte.etablissements = Etablissements.generer(carte, catalogue, reglages)
	if _cartes_en_cache.size() >= TAILLE_DU_CACHE:
		_cartes_en_cache.erase(_cartes_en_cache.keys()[0])
	_cartes_en_cache[cle] = carte
	return carte


## Toutes les cases de l'hexagone, dans un ordre fixe (r puis q).
static func cases_de_l_hexagone(rayon_hex: int) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for r in range(-rayon_hex, rayon_hex + 1):
		for q in range(maxi(-rayon_hex, -r - rayon_hex), mini(rayon_hex, -r + rayon_hex) + 1):
			liste.append(Vector2i(q, r))
	return liste


static func distance(a: Vector2i, b: Vector2i) -> int:
	var d := a - b
	return (absi(d.x) + absi(d.y) + absi(d.x + d.y)) / 2


static func voisines(case_axiale: Vector2i) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for direction in DIRECTIONS:
		liste.append(case_axiale + direction)
	return liste


## Les cases de la carte à « portee » cases ou moins de la case (elle comprise).
func cases_autour(centre: Vector2i, portee: int) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for dr in range(-portee, portee + 1):
		for dq in range(maxi(-portee, -dr - portee), mini(portee, -dr + portee) + 1):
			var c := centre + Vector2i(dq, dr)
			if cases.has(c):
				liste.append(c)
	return liste


func contient(case_axiale: Vector2i) -> bool:
	return cases.has(case_axiale)


## 0 pour la ville de départ, puis 1 à 10 : l'anneau p va de 6p − 5 à 6p cases de la ville.
func anneau(case_axiale: Vector2i) -> int:
	return ceili(float(distance(case_axiale, Vector2i.ZERO)) / largeur_anneau)


func biome(case_axiale: Vector2i) -> StringName:
	return cases[case_axiale]["biome"] if cases.has(case_axiale) else &""


## Le numéro de la rivière qui passe sur la case, ou -1.
func riviere(case_axiale: Vector2i) -> int:
	return int(cases[case_axiale].get("riviere", -1)) if cases.has(case_axiale) else -1


## Le numéro de zone de la case, ou -1 (ville de départ, hors carte).
func zone_de(case_axiale: Vector2i) -> int:
	return int(cases[case_axiale]["zone"]) if cases.has(case_axiale) else -1


## Résumé stable de la carte, pour vérifier qu'une seed redonne la même carte.
func empreinte() -> String:
	var contexte := HashingContext.new()
	contexte.start(HashingContext.HASH_SHA256)
	for case_axiale in cases_de_l_hexagone(rayon):
		var c: Dictionary = cases[case_axiale]
		contexte.update(("%d,%d:%s:%s:%d:%d;" % [case_axiale.x, case_axiale.y, c["biome"], c["type"], c["zone"],
			int(c.get("riviere", -1))]).to_utf8_buffer())
		if c.has("route"):
			contexte.update("R".to_utf8_buffer())
	if etablissements:
		for lieu in etablissements.lieux:
			contexte.update(("%s@%d,%d;" % [lieu["id"], lieu["case"].x, lieu["case"].y]).to_utf8_buffer())
	return contexte.finish().hex_encode()


func _generer_biomes(frequence: float) -> void:
	var liste := cases_de_l_hexagone(rayon)
	var bruits: Array[FastNoiseLite] = []
	for i in 4:
		var bruit := FastNoiseLite.new()
		bruit.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		bruit.seed = Hasard.flux(seed_partie, DOMAINE, ["bruit", i]).entier(0, 0x7FFFFFFF)
		bruit.frequency = frequence * [1.0, 1.3, 0.8, 6.0][i]
		bruit.fractal_octaves = [5, 4, 3, 2][i]
		bruits.append(bruit)
	var valeurs: Array = [[], [], [], []]
	for case_axiale in liste:
		# Centre de l'hexagone, en largeurs de case.
		var x := float(case_axiale.x) + case_axiale.y * 0.5
		var y := case_axiale.y * 0.8660254
		for i in 4:
			(valeurs[i] as Array).append(bruits[i].get_noise_2d(x, y))
	var rangs: Array = []
	for i in 4:
		rangs.append(_en_rangs(valeurs[i]))
	var choix := _choisir_biomes(rangs)
	for index in liste.size():
		var case_axiale := liste[index]
		var fiche := biomes[choix[index]]
		var type_case := _type_de_case(fiche, rangs[3][index])
		cases[case_axiale] = {
			"biome": fiche.identifiant,
			"type": type_case,
			"cout": _cout_du_type(fiche, type_case),
			"anneau": anneau(case_axiale),
			"zone": -1,
			"altitude": rangs[0][index],
		}


## Pour chaque case, l'index du biome choisi. Score d'un biome = écart à ses fourchettes ;
## un bonus par biome, réglé en quelques passes, ramène la part de chaque biome vers
## « part_carte_pct » de sa fiche (sinon les Montagnes, 30 % des altitudes, en prennent 30 %).
func _choisir_biomes(rangs: Array) -> PackedInt32Array:
	var n: int = (rangs[0] as Array).size()
	var nb := biomes.size()
	var scores := PackedFloat32Array()
	scores.resize(n * nb)
	var cibles: Array[float] = []
	var total_parts := 0.0
	for fiche in biomes:
		total_parts += maxf(0.0, float((fiche.valeur("generation") as Dictionary).get("part_carte_pct", 10)))
	for b in nb:
		var gen: Dictionary = biomes[b].valeur("generation")
		cibles.append(maxf(0.0, float(gen.get("part_carte_pct", 10))) / maxf(1.0, total_parts))
		for index in n:
			scores[index * nb + b] = _ecart(gen, rangs[2][index] * 100.0, rangs[1][index] * 100.0, rangs[0][index] * 100.0)
	var bonus: Array[float] = []
	bonus.resize(nb)
	bonus.fill(0.0)
	var choix := PackedInt32Array()
	choix.resize(n)
	for passe in 25:
		var comptes: Array[int] = []
		comptes.resize(nb)
		comptes.fill(0)
		for index in n:
			var meilleur := 0
			var meilleur_score := INF
			for b in nb:
				var score := scores[index * nb + b] - bonus[b]
				if score < meilleur_score:
					meilleur_score = score
					meilleur = b
			choix[index] = meilleur
			comptes[meilleur] += 1
		for b in nb:
			bonus[b] += 40.0 * (cibles[b] - float(comptes[b]) / n)
	return choix


## Écart d'un point (température, humidité, altitude, de 0 à 100) aux fourchettes d'une
## fiche : 0 dedans, sinon la distance ; plus un peu de distance au centre pour départager.
static func _ecart(gen: Dictionary, temperature: float, humidite: float, altitude: float) -> float:
	var hors := 0.0
	var centre := 0.0
	for paire: Array in [["temperature", temperature], ["humidite", humidite], ["altitude", altitude]]:
		var fourchette: Dictionary = gen.get(paire[0], {})
		var mini_ := float(fourchette.get("min", 0))
		var maxi_ := float(fourchette.get("max", 100))
		var v: float = paire[1]
		hors += maxf(0.0, maxf(mini_ - v, v - maxi_))
		centre += absf(v - (mini_ + maxi_) / 2.0) / maxf(1.0, maxi_ - mini_)
	return hors + 5.0 * centre


static func _cout_du_type(fiche: FicheData, nom_type: String) -> int:
	for t: Dictionary in fiche.valeur("cases", []):
		if str(t.get("nom", "")) == nom_type:
			return maxi(1, int(t.get("cout_deplacement", 1)))
	return 1


## Un champ du type de la case dans sa fiche Biome (« modif_vision », « nourriture »…).
func valeur_de_case(case_axiale: Vector2i, champ: String, defaut: Variant = 0) -> Variant:
	if not cases.has(case_axiale) or catalogue == null:
		return defaut
	var info: Dictionary = cases[case_axiale]
	var id_biome := StringName(str(info.get("biome", "")))
	if not catalogue.a(id_biome):
		return defaut
	for t: Dictionary in catalogue.fiche(id_biome).valeur("cases", []):
		if str(t.get("nom", "")) == str(info.get("type", "")):
			return t.get(champ, defaut)
	return defaut


## Le bonus de vision de la case (fiche Biome, « modif_vision »).
func vision(case_axiale: Vector2i) -> int:
	return int(valeur_de_case(case_axiale, "modif_vision", 0))


## Le coût pour entrer sur la case, en points de marche (fiche Biome).
func cout(case_axiale: Vector2i) -> int:
	return int(cases[case_axiale]["cout"]) if cases.has(case_axiale) else 999


static func _type_de_case(fiche: FicheData, valeur: float) -> String:
	var types: Array = fiche.valeur("cases", [])
	if types.is_empty():
		return ""
	var total := 0.0
	for t: Dictionary in types:
		total += float(t.get("proportion_pct", 0))
	var cumul := 0.0
	for t: Dictionary in types:
		cumul += float(t.get("proportion_pct", 0))
		if valeur * total <= cumul:
			return str(t.get("nom", ""))
	return str((types.back() as Dictionary).get("nom", ""))


## Chaque valeur devient son rang entre 0 et 1 (0,3 = plus haute que 30 % des cases) :
## les fourchettes des fiches deviennent des parts de la carte.
static func _en_rangs(valeurs: Array) -> Array[float]:
	var ordre: Array = range(valeurs.size())
	ordre.sort_custom(func(a: int, b: int) -> bool:
		return valeurs[a] < valeurs[b] or (valeurs[a] == valeurs[b] and a < b))
	var rangs: Array[float] = []
	rangs.resize(valeurs.size())
	var dernier := maxf(1.0, valeurs.size() - 1)
	for position in ordre.size():
		rangs[ordre[position]] = position / dernier
	return rangs
