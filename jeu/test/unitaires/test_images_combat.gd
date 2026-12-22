extends GutTest
## L'habillage du plan de combat : le clic suit le zoom, le cadrage montre tout le monde,
## et les images attendues existent (sinon l'ancien dessin les remplace).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _ecran() -> EcranCombat:
	var partie := Partie.lancer(Lancement.new(2024, {"nom": "Aldric", "espece": "especes-nain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var ecran := EcranCombat.new()
	add_child_autofree(ecran)
	assert_eq(ecran.ouvrir(partie, OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 2}])), "")
	ecran.plan.size = Vector2(900, 700)
	ecran.plan.cadrer()
	return ecran


func _clic(point: Vector2, bouton: MouseButton = MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var clic := InputEventMouseButton.new()
	clic.button_index = bouton
	clic.pressed = true
	clic.position = point
	return clic


func test_le_cadrage_montre_tous_les_combattants() -> void:
	var plan := _ecran().plan
	assert_gt(plan.zoom, 1.0, "la vue se rapproche du combat")
	for c in plan.combat.combattants:
		assert_true(Rect2(Vector2.ZERO, plan.size).has_point(plan.centre_de(c.case)), "%s est visible" % c.nom)


func test_le_clic_et_le_survol_suivent_le_zoom() -> void:
	var plan := _ecran().plan
	# Seul le plan nous intéresse : on coupe l'écran pour que le clic ne joue rien.
	for connexion in plan.case_cliquee.get_connections():
		plan.case_cliquee.disconnect(connexion["callable"])
	watch_signals(plan)
	var cible := plan.combat.combattants[0].case
	for facteur in [1.0, 1.7, 1.7, 0.3, 0.01]:
		plan.zoomer(facteur, Vector2(300, 250))
		for c in [cible, plan.case_sous(plan.size / 2.0)]:
			assert_eq(plan.case_sous(plan.centre_de(c)), c)
		var milieu := plan.case_sous(plan.size / 2.0)
		plan._gui_input(_clic(plan.centre_de(milieu)))
		assert_signal_emitted_with_parameters(plan, "case_cliquee", [milieu])
		var survol := InputEventMouseMotion.new()
		survol.position = plan.centre_de(milieu + Vector2i(1, 0))
		plan._gui_input(survol)
		assert_eq(plan.survolee, milieu + Vector2i(1, 0))
	assert_eq(plan.zoom, 1.0, "on ne dézoome pas au-delà du plan entier")


func test_la_molette_garde_la_case_sous_la_souris() -> void:
	var plan := _ecran().plan
	var point := plan.size / 2.0
	var avant := (point - plan.origine) / plan.taille_de_case()
	plan._gui_input(_clic(point, MOUSE_BUTTON_WHEEL_UP))
	var apres := (point - plan.origine) / plan.taille_de_case()
	assert_almost_eq(apres.distance_to(avant), 0.0, 0.1)


func test_un_clic_hors_du_plan_ne_fait_rien() -> void:
	var plan := _ecran().plan
	plan.size = Vector2(900, 300)
	plan.zoom = 1.0
	plan._borner()
	watch_signals(plan)
	plan._gui_input(_clic(Vector2(2, 150)))
	assert_signal_not_emitted(plan, "case_cliquee")


func test_les_images_annoncees_existent() -> void:
	var noms: Array = ImagesCombat.PORTRAITS_DES_CLASSES.values() + ImagesCombat.PORTRAITS_D_ESPECE.values() \
		+ ImagesCombat.PORTRAITS_DES_MONSTRES.values() + ["fond_heros", "fond_monstres", "anneau_heros", "anneau_monstres", "ombre"]
	for nom: String in noms:
		assert_not_null(ImagesCombat.image("pions/" + nom), nom)
	for nom: String in ImagesCombat.SOLS.values() + ["terre", "eau", "eau_profonde", "roche", "hautes_herbes", "ronces", "bruit"]:
		assert_not_null(ImagesCombat.image("sols/" + nom), nom)
	for recette: Array in PlanDeCombat.IMAGES_DECOR.values() + PlanDeCombat.IMAGES_DECOR_DONJON.values():
		for nom: String in recette[0]:
			assert_not_null(ImagesCombat.image("decors/" + nom), nom)
	for id: StringName in ImagesCombat.PORTRAITS_DES_MONSTRES:
		assert_not_null(catalogue.fiche(id), "fiche %s" % id)


func test_une_classe_jouable_au_jour_1_a_son_portrait() -> void:
	for classe in CreationHeros.CLASSES_J1:
		assert_true(ImagesCombat.PORTRAITS_DES_CLASSES.has(classe), classe)


func test_un_monstre_sans_image_garde_sa_lettre() -> void:
	var c := Combattant.new()
	c.fiche_id = &"monstres-inconnu"
	assert_null(ImagesCombat.portrait(c))


func test_le_plan_connait_son_type_de_case() -> void:
	var reglages := Reglages.charger()
	assert_eq(GenerateurPlan.pour_case(1, Vector2i.ZERO, "Forêt ancienne", reglages).type_case, "Forêt dense")
	assert_eq(GenerateurPlan.salle_de_donjon(1, Vector2i.ZERO, 1, reglages).type_case, GrilleCarree.SALLE_DE_DONJON)
