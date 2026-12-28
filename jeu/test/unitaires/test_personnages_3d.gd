extends GutTest
## Les personnages 3D : planches, marche sur la carte, et la scène qui rejoue les coups du
## combat. Rien de cela ne change la partie.

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(classe: String) -> Partie:
	return Partie.lancer(Lancement.new(20261207, {"nom": "Aldric", "espece": "especes-humain",
		"classe": classe, "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func test_les_planches_ont_toutes_leurs_images() -> void:
	for nom: String in Personnage3D.PLANCHES_DES_CLASSES.values() + Personnage3D.PLANCHES_D_ESPECE.values():
		var planche: Texture2D = load(Personnage3D.DOSSIER + nom + ".webp")
		var images: Array = Personnage3D.decoupe(planche)["images"]
		assert_eq(images.size(), Personnage3D.colonnes() * Personnage3D.DIRECTIONS.size(), nom)
		var cadre := Rect2(Vector2.ZERO, planche.get_size())
		assert_true(images.all(func(r: Array) -> bool: return cadre.encloses(Rect2(r[0], r[1], r[2], r[3]))), nom)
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
	assert_eq(Personnage3D.image_a("marche", 0.7), Personnage3D.image_a("marche", 0.0), "la marche boucle")
	assert_eq(Personnage3D.image_a("chute", 99.0), 58, "la chute s'arrête à la fin")


func test_la_marche_finit_sur_la_case_et_s_arrete() -> void:
	var pion := Heros.new()
	add_child_autofree(pion)
	pion.planche = load("res://images/personnages/guerrier.webp")
	pion.placer(Vector2i(0, 0))
	pion.montrer_la_marche(pion.position, [Vector2i(1, 0), Vector2i(2, 0)] as Array[Vector2i])
	pion._process(0.1)
	assert_true(pion.est_en_marche())
	pion.placer(Vector2i(2, 0))
	assert_true(pion.est_en_marche(), "un rafraîchissement ne coupe pas la marche")
	pion._process(5.0)
	assert_false(pion.est_en_marche())
	assert_true(pion.is_processing(), "au repos, il respire")
	ThemeJeu.animations_reduites = true
	pion.placer(Vector2i(2, 0))
	assert_false(pion.is_processing(), "animations réduites : plus aucun calcul au repos")
	ThemeJeu.animations_reduites = false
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


## Les gestes en particules qu'une attaque de la classe montre, à cette distance.
func _effets_d_une_attaque(classe: String, distance: int, pv: int = 0) -> Dictionary:
	var joue := CombatJoue.ouvrir(_partie(classe), OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 1}]))
	var c := joue.heros_actif()
	var gobelin: Combattant = joue.combat.ennemis_de(c)[0]
	gobelin.case = c.case + Vector2i(distance, 0)
	if pv > 0:
		gobelin.pv = pv
	var plan := PlanDeCombat.new()
	add_child_autofree(plan)
	plan.combat = joue.combat
	var vus := []
	plan.scene.effet.connect(func(e: Dictionary) -> void: vus.append(e))
	var attaque: Dictionary = c.attaques.filter(func(a: Dictionary) -> bool: return (int(a.get("portee", 1)) > 4) == (distance > 1))[0]
	joue.combat._resoudre_attaque(c, gobelin, attaque)
	if pv > 0:
		joue.combat.infliger_degats(gobelin, 99, "feu", false, c)
	plan.scene.avancer(0.01)
	var fleche := not plan.scene.tir.is_empty()
	for i in 200:
		plan.scene.avancer(0.05)
	return {"gestes": vus.map(func(e: Dictionary) -> StringName: return e["geste"]), "effets": vus, "fleche": fleche,
		"plan": plan, "gobelin": gobelin}


func test_chaque_attaque_a_ses_particules() -> void:
	var epee := _effets_d_une_attaque("classes-guerrier", 1)
	assert_has(epee["gestes"], &"taillade")
	assert_false(epee["fleche"])
	var arc := _effets_d_une_attaque("classes-rodeur", 4)
	assert_true(arc["fleche"], "une flèche reste une flèche")
	assert_does_not_have(arc["gestes"], &"vol")
	var sort := _effets_d_une_attaque("classes-magicien", 4)
	assert_has(sort["gestes"], &"vol")
	assert_false(sort["fleche"], "un sort n'est pas une flèche")


func test_un_monstre_abattu_se_defait_en_particules() -> void:
	var vu := _effets_d_une_attaque("classes-guerrier", 1, 1)
	assert_eq(vu["gestes"].count(&"disparition"), 1)
	assert_true(vu["plan"].scene.a_disparu(vu["gobelin"]))
	assert_gt(vu["plan"]._effets.get_child_count(), 0)
	for e: EffetDeCombat in vu["plan"]._effets.get_children():
		e._process(5.0)
		e._process(5.0)
		assert_true(e.is_queued_for_deletion(), "un effet fini ne coûte plus rien")


func test_chaque_type_de_degats_a_sa_couleur() -> void:
	for type_degats in ["feu", "froid", "foudre", "tonnerre", "acide", "poison", "necrotique", "radiant", "force", "psychique", "soin"]:
		assert_eq(EffetDeCombat.famille(type_degats), type_degats)
	assert_eq(EffetDeCombat.famille("tranchant"), "arme")
	assert_eq(EffetDeCombat.famille("inconnu"), "force")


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


func test_un_deplacement_suit_son_chemin_case_par_case() -> void:
	var joue := CombatJoue.ouvrir(_partie("classes-guerrier"), OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 1}]))
	var c := joue.heros_actif()
	var scene := SceneDeCombat.new()
	scene.suivre(joue.combat)
	var depart := c.case
	# Un détour en L : la ligne droite ne passerait pas par le coin.
	var chemin: Array[Vector2i] = [depart + Vector2i(1, 0), depart + Vector2i(2, 0), depart + Vector2i(2, 1), depart + Vector2i(2, 2)]
	c.case = chemin[-1]
	joue.combat.evenement.emit(&"deplacement", {"id": c.id, "case": c.case, "chemin": chemin})
	var au_coin := false
	var images := {}
	for i in 200:
		if not scene.est_animee():
			break
		scene.avancer(0.02)
		au_coin = au_coin or scene.place(c).distance_to(Vector2(depart + Vector2i(2, 0))) < 0.15
		images[scene.image(c)] = true
	assert_true(au_coin, "il passe par le coin du chemin")
	assert_gt(images.size(), 12, "on voit chaque pas")
	assert_eq(scene.place(c), Vector2(c.case))


func test_chaque_heros_a_sa_lumiere() -> void:
	for nom: String in Personnage3D.PLANCHES_DES_CLASSES.values() + Personnage3D.PLANCHES_D_ESPECE.values():
		assert_true(Personnage3D.LUMIERES.has(nom), nom)
