extends GutTest
## Clarté (28 déc.) : gestes de la souris et du pavé, route qui continue, nouvelles, mots et
## explications du combat.

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func before_each() -> void:
	GestesSouris.oublier()


func _partie() -> Partie:
	return Partie.lancer(Lancement.new(424242, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func _cran(bouton: MouseButton, force: float = 1.0, ctrl: bool = false) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = bouton
	e.pressed = true
	e.factor = force
	e.ctrl_pressed = ctrl
	return e


func test_la_molette_zoome_et_le_pave_deplace() -> void:
	assert_gt(float(GestesSouris.lire(_cran(MOUSE_BUTTON_WHEEL_UP), 1.12)["zoom"]), 1.0, "molette : zoom")
	var deux_doigts := GestesSouris.lire(_cran(MOUSE_BUTTON_WHEEL_DOWN, 0.2), 1.12)
	assert_eq(deux_doigts["zoom"], 1.0)
	assert_gt((deux_doigts["deplacement"] as Vector2).y, 0.0, "deux doigts : la vue bouge")
	assert_gt(float(GestesSouris.lire(_cran(MOUSE_BUTTON_WHEEL_UP, 0.2, true), 1.12)["zoom"]), 1.0, "pincer : zoom")
	assert_true(GestesSouris.lire(_cran(MOUSE_BUTTON_LEFT), 1.12).is_empty())


func test_un_clic_glisse_bouge_la_carte_sans_marcher() -> void:
	var camera := CameraCarte.new()
	add_child_autofree(camera)
	var appui := _cran(MOUSE_BUTTON_LEFT)
	camera._unhandled_input(appui)
	var geste := InputEventMouseMotion.new()
	geste.button_mask = MOUSE_BUTTON_MASK_LEFT
	geste.relative = Vector2(3, 0)
	camera._unhandled_input(geste)
	assert_false(camera.a_glisse, "un clic qui tremble reste un clic")
	geste.relative = Vector2(40, 0)
	camera._unhandled_input(geste)
	assert_true(camera.a_glisse)
	assert_eq(camera.position, Vector2(-43, 0), "la carte suit la souris")
	assert_eq(CameraCarte.sens_du_bord(Vector2(1599, 400), Vector2(1600, 900)), Vector2.RIGHT)
	assert_eq(CameraCarte.sens_du_bord(Vector2(800, 400), Vector2(1600, 900)), Vector2.ZERO)


func test_le_trajet_compte_ses_actions() -> void:
	var m := ModelePartie.depuis_partie(_partie())
	var partie := m.partie
	for c: Vector2i in partie.monde().cases:
		if CarteMonde.distance(c, partie.position) != 3 or m.trajet_vers(c).is_empty():
			continue
		var prevu := int(m.trajet_vers(c)["actions"])
		if prevu > partie.horloge.actions_restantes():
			continue
		var jouees := 0
		while partie.position != c and jouees < 20 and m.combat_a_jouer() == null:
			assert_eq(m.marcher_vers(c), "")
			jouees += 1
		if partie.position == c:
			assert_eq(jouees, prevu)
		return


func test_une_quete_qui_avance_s_annonce() -> void:
	var m := ModelePartie.depuis_partie(_partie())
	assert_eq(m.donner(OrdreParlerQuete.new("accepter", str(m.partie.quetes[0]["id"]))), "")
	assert_eq(m.nouvelles.size(), 1)
	assert_eq(m.nouvelles[0]["titre"], "Quête acceptée")
	var q: Dictionary = m.partie.quetes[0]
	assert_string_contains(" ".join(m._nouvelle_de_la_quete(q, "objectif_rempli")["textes"]), "rendre la quête")
	assert_eq(m._nouvelle_de_la_quete(q, "reussie")["titre"], "Quête terminée !")
	# À l'écran : une feuille, puis le dialogue d'avant revient.
	var e := EcranPartie.new()
	add_child_autofree(e)
	e.ouvrir(m)
	assert_eq(e._dialogue_ouvert.get("genre"), "nouvelle")
	e._fermer_dialogue()
	assert_ne(e._dialogue_ouvert.get("genre", ""), "nouvelle")


func test_un_coup_rate_se_dit_et_les_attaques_s_expliquent() -> void:
	var joue := CombatJoue.ouvrir(_partie(), OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 3}]))
	var mots: Array[String] = []
	# Les monstres plus rapides ont déjà joué : on compte à partir d'ici.
	var deja := joue.combat.journal.size()
	joue.combat.evenement.connect(func(nom: StringName, d: Dictionary) -> void:
		if nom == &"mot":
			mots.append(str(d["texte"])))
	var c: Combattant = joue.combat.heros()[0]
	var aide := AideCombat.attaque(c, c.attaques[0])
	assert_string_contains(str(aide["details"][0]), "dégâts")
	joue.finir_avec_l_ia()
	var rates := joue.combat.journal.slice(deja).filter(func(l: String) -> bool: return l.ends_with(": raté.")).size()
	assert_eq(mots.count("Raté"), rates)
	assert_false((AideCombat.fin(joue.combat, "Victoire", "")["titre"] as String).is_empty())


func test_cliquer_un_ennemi_trop_loin_fait_approcher() -> void:
	var joue := CombatJoue.ouvrir(_partie(), OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 1}]))
	for tour in 10:
		var c := joue.heros_actif()
		if c == null:
			return
		var cible: Combattant = joue.combat.ennemis_de(c)[0]
		var depart := c.case
		var approche := joue.approche_vers(cible)
		assert_eq(c.case, depart, "chercher ne déplace pas")
		if joue.meilleure_attaque_contre(c, cible) < 0 and not approche.is_empty():
			assert_eq(joue.deplacer(approche["case"]), "")
			assert_gte(joue.meilleure_attaque_contre(c, cible), 0, "de là, l'attaque porte")
			return
		joue.finir_tour()
