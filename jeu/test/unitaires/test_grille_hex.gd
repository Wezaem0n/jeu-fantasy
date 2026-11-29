extends GutTest
## Tests automatiques de la grille et des déplacements (lancés avec le plugin GUT).
## Dans Godot : panneau GUT en bas de l'éditeur, puis « Run All ».


func test_aller_retour_case_pixel() -> void:
	for ligne in range(-3, 6):
		for colonne in range(-3, 6):
			var case_carte := Vector2i(colonne, ligne)
			assert_eq(GrilleHex.pixel_vers_case(GrilleHex.case_vers_pixel(case_carte)), case_carte)


func test_une_case_a_six_voisins_a_distance_un() -> void:
	for case_carte in [Vector2i(4, 4), Vector2i(4, 5)]:
		var voisins := GrilleHex.voisins(case_carte)
		assert_eq(voisins.size(), 6)
		for voisin in voisins:
			assert_eq(GrilleHex.distance(case_carte, voisin), 1)


func test_choix_du_type_de_case_selon_les_proportions() -> void:
	var biome := BiomeData.new()
	var dense := TypeCaseData.new()
	dense.proportion = 70
	var clairiere := TypeCaseData.new()
	clairiere.proportion = 30
	biome.types_cases = [dense, clairiere]
	assert_eq(biome.choisir_type_case(0.5), dense)
	assert_eq(biome.choisir_type_case(0.9), clairiere)


func test_le_cout_du_terrain_limite_le_deplacement() -> void:
	var carte := Carte.new()
	add_child_autofree(carte)
	var plaine := BiomeData.new()
	var prairie := TypeCaseData.new()
	prairie.cout_deplacement = 1
	plaine.types_cases = [prairie]
	var montagnes := BiomeData.new()
	var montagne := TypeCaseData.new()
	montagne.cout_deplacement = 3
	montagnes.types_cases = [montagne]
	montagnes.priorite = 10
	montagnes.altitude_min = 2.0 # jamais choisie par le générateur
	carte.largeur = 10
	carte.hauteur = 10
	carte.biomes = [plaine, montagnes]
	carte.generer(1)
	# Que de la prairie : 3 points = 3 pas.
	var atteignables := carte.cases_atteignables(Vector2i(5, 5), 3)
	assert_true(atteignables.has(Vector2i(8, 5)))
	assert_false(atteignables.has(Vector2i(9, 5)))
	assert_eq(Carte.chemin_depuis(atteignables, Vector2i(8, 5)).size(), 3)
