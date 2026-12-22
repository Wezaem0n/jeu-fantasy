extends GutTest
## L'habillage de la carte du monde : tout type de case a son aspect, le brouillard suit
## la partie, et rien n'est dessiné case par case (la carte a 11 000 cases).

var catalogue: Catalogue
var partie: Partie


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	partie = Partie.lancer(Lancement.new(2024, {"nom": "Aldric", "espece": "especes-nain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func _peinte() -> CartePeinte:
	var peinte := CartePeinte.new()
	add_child_autofree(peinte)
	peinte.afficher(partie.monde())
	return peinte


func _etat(peinte: CartePeinte, c: Vector2i) -> float:
	return snappedf(peinte._image_etats.get_pixelv(GrilleHex.axial_vers_case(c) - peinte._premiere).r, 0.1)


func test_les_images_de_la_carte_existent() -> void:
	assert_true(CartePeinte.disponible())
	var sols: TextureLayered = load(CartePeinte.DOSSIER + "sols.webp")
	assert_eq(sols.get_layers(), CartePeinte.SOLS.size())


func test_chaque_type_de_case_a_son_aspect() -> void:
	for id: StringName in Carte.ASPECT_DES_ENVIRONNEMENTS:
		for donnees: Dictionary in catalogue.fiche(id).valeur("cases", []):
			assert_true(CartePeinte.TERRAINS.has(str(donnees["nom"])), "%s (%s)" % [donnees["nom"], id])
	for nom: String in CartePeinte.TERRAINS:
		assert_true(CartePeinte.SOLS.has(CartePeinte.TERRAINS[nom][0]), nom)
		for dessin: String in CartePeinte.TERRAINS[nom][2]:
			assert_true(CartePeinte.DESSINS.has(dessin), dessin)
	for genre: String in CartePeinte.LIEUX:
		assert_true(CartePeinte.DESSINS.has(CartePeinte.LIEUX[genre][0]), genre)


func test_le_brouillard_suit_la_partie() -> void:
	var peinte := _peinte()
	var ici := Vector2i.ZERO
	var a_cote := Vector2i(1, 0)
	var loin := Vector2i(9, 0)
	peinte.mettre_a_jour({ici: true}, [ici, a_cote] as Array[Vector2i])
	assert_eq(_etat(peinte, ici), 1.0, "visible")
	assert_eq(_etat(peinte, a_cote), 1.0, "visible")
	assert_eq(_etat(peinte, loin), 0.0, "inconnue")
	peinte.mettre_a_jour({ici: true, a_cote: true}, [a_cote] as Array[Vector2i])
	assert_eq(_etat(peinte, ici), 0.5, "connue, hors de vue")
	assert_eq(_etat(peinte, a_cote), 1.0)


func test_les_decors_ne_trahissent_pas_les_cases_inconnues() -> void:
	var peinte := _peinte()
	var visibles := Vision.cases_visibles(partie)
	peinte.mettre_a_jour({}, visibles)
	var avant := peinte._poses.size()
	assert_eq(peinte._garnies.size(), visibles.size(), "seulement les cases vues")
	peinte.mettre_a_jour({}, visibles)
	assert_eq(peinte._poses.size(), avant, "une case n'est garnie qu'une fois")
	for p in peinte._poses:
		var c := GrilleHex.case_vers_axial(GrilleHex.pixel_vers_case(p["pied"]))
		assert_true(visibles.any(func(v: Vector2i) -> bool: return CarteMonde.distance(v, c) <= 1))


func test_la_carte_entiere_tient_en_peu_de_noeuds() -> void:
	var peinte := _peinte()
	var connues := {}
	for c: Vector2i in partie.monde().cases:
		connues[c] = true
	peinte.mettre_a_jour(connues, [] as Array[Vector2i])
	assert_eq(peinte.get_child_count(), 4, "sol, tracés, décors et brouillard")
	assert_gt(peinte._decors.multimesh.instance_count, 5000, "tous les décors dans un seul MultiMesh")


func test_chaque_repaire_de_quete_a_son_dessin() -> void:
	assert_eq(CartePeinte.genre_du_repaire("la vieille mine"), "mine")
	assert_eq(CartePeinte.genre_du_repaire("le tertre aux ronces"), "tertre")
	assert_eq(CartePeinte.genre_du_repaire("la grotte du Vallon"), "repaire")
	for genre in CartePeinte.REPAIRES:
		assert_true(CartePeinte.LIEUX.has(genre), genre)
