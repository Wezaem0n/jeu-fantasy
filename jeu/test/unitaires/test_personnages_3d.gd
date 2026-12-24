extends GutTest
## Les personnages 3D : planches, marche sur la carte, et la scène qui rejoue les coups du
## combat. Rien de cela ne change la partie.

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(classe: String) -> Partie:
	return Partie.lancer(Lancement.new(20261207, {"nom": "Aldric", "espece": "especes-humain",
		"classe": classe, "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func test_les_planches_ont_la_bonne_taille() -> void:
	for nom: String in Personnage3D.PLANCHES_DES_CLASSES.values() + Personnage3D.PLANCHES_D_ESPECE.values():
		var planche: Texture2D = load(Personnage3D.DOSSIER + nom + ".png")
		assert_eq(planche.get_size(), Vector2(Personnage3D.colonnes(), Personnage3D.DIRECTIONS.size()) * Personnage3D.COTE, nom)
	var fin := 0
	for a: Array in Personnage3D.ANIMATIONS.values():
		assert_eq(a[0], fin, "les animations se suivent")
		fin += a[1]
	assert_eq(fin, Personnage3D.colonnes())


func test_chaque_classe_jouable_a_sa_planche() -> void:
	for classe in CreationHeros.CLASSES_J1:
		assert_true(Personnage3D.PLANCHES_DES_CLASSES.has(classe), str(classe))
	var p := _partie("classes-guerrier").heros_principal()
	var humain := Personnage3D.planche_de(p)
	p.espece = &"especes-nain"
	assert_ne(Personnage3D.planche_de(p), humain, "le nain a son propre modèle")


func test_direction_et_image() -> void:
	assert_eq(Personnage3D.direction(Vector2.RIGHT), 0)
	assert_eq(Personnage3D.direction(Vector2.DOWN), Personnage3D.SUD)
	assert_eq(Personnage3D.direction(Vector2(1, -1)), 7)
	assert_eq(Personnage3D.direction(Vector2.ZERO), Personnage3D.SUD)
	assert_eq(Personnage3D.image_a("marche", 0.64), Personnage3D.image_a("marche", 0.0), "la marche boucle")
	assert_eq(Personnage3D.image_a("chute", 99.0), 27, "la chute s'arrête à la fin")


func test_la_marche_finit_sur_la_case_et_s_arrete() -> void:
	var pion := Heros.new()
	add_child_autofree(pion)
	pion.planche = load("res://images/personnages/guerrier.png")
	pion.placer(Vector2i(0, 0))
	pion.montrer_la_marche(pion.position, [Vector2i(1, 0), Vector2i(2, 0)] as Array[Vector2i])
	pion._process(0.1)
	assert_true(pion.est_en_marche())
	pion.placer(Vector2i(2, 0))
	assert_true(pion.est_en_marche(), "un rafraîchissement ne coupe pas la marche")
	pion._process(5.0)
	assert_false(pion.est_en_marche())
	assert_false(pion.is_processing(), "au repos, plus aucun calcul")
	assert_almost_eq(pion.position, GrilleHex.case_vers_pixel(Vector2i(2, 0)), Vector2.ONE * 0.01)


func test_la_scene_rejoue_puis_rend_l_etat_reel() -> void:
	for classe in ["classes-guerrier", "classes-magicien"]:
		var joue := CombatJoue.ouvrir(_partie(classe), OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 2}]))
		var scene := SceneDeCombat.new()
		scene.suivre(joue.combat)
		var gestes := 0
		for tour in 30:
			if joue.combat.est_fini():
				break
			joue.laisser_l_ia()
			scene.commencer()
			for i in 2000:
				if not scene.est_animee():
					break
				scene.avancer(0.05)
				for c in joue.combat.combattants:
					gestes += int(scene.image(c) != 0)
			assert_false(scene.est_animee(), "les animations finissent")
			for c in joue.combat.combattants:
				assert_eq(scene.place(c), Vector2(c.case))
				assert_eq(scene.pv(c), c.pv)
		assert_gt(gestes, 0)


func test_une_fleche_n_est_pas_un_sort() -> void:
	for cas in [["classes-rodeur", false], ["classes-magicien", true]]:
		var joue := CombatJoue.ouvrir(_partie(cas[0]), OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 1}]))
		var c := joue.heros_actif()
		var gobelin: Combattant = joue.combat.ennemis_de(c)[0]
		gobelin.case = c.case + Vector2i(4, 0)
		var scene := SceneDeCombat.new()
		scene.suivre(joue.combat)
		var attaque: Dictionary = c.attaques.filter(func(a: Dictionary) -> bool: return int(a.get("portee", 1)) > 4)[0]
		joue.combat._resoudre_attaque(c, gobelin, attaque)
		scene.avancer(0.01)
		assert_eq(scene.tir.get("magie"), cas[1], str(attaque.get("nom")))


func test_passer_montre_tout_de_suite_le_resultat() -> void:
	var joue := CombatJoue.ouvrir(_partie("classes-guerrier"), OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 2}]))
	var scene := SceneDeCombat.new()
	scene.suivre(joue.combat)
	joue.finir_avec_l_ia()
	scene.commencer()
	scene.passer()
	assert_false(scene.est_animee())
	for c in joue.combat.combattants:
		assert_eq(scene.pv(c), c.pv)
