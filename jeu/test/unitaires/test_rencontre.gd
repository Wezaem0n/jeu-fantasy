extends GutTest
## L'ordre « combattre » : une rencontre résolue par le moteur de combat et rendue à
## la partie (PV, XP, morts, temps), sur le plan de pleine nature par défaut.

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _lancement(seed_partie: int) -> Lancement:
	return Lancement.new(seed_partie, {"nom": "Aldric", "espece": "especes-humain", "classe": "classes-guerrier",
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]})


func _partie(seed_partie: int = 99) -> Partie:
	return Partie.lancer(_lancement(seed_partie), catalogue)


func test_le_plan_par_defaut_est_la_grille_carree() -> void:
	var partie := _partie()
	assert_true(partie.fabrique_de_plan.call(partie, 1) is GrilleCarree)


func test_refuse_une_rencontre_mal_formee() -> void:
	var partie := _partie()
	assert_ne(partie.executer(OrdreCombattre.new([])), "")
	assert_ne(partie.executer(OrdreCombattre.new([{"fiche": "armes-baton", "nombre": 1}])), "", "pas un monstre")
	assert_ne(partie.executer(OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 13}])), "")
	assert_eq(partie.journal_ordres.size(), 0)


func test_une_rencontre_coute_une_action_et_rend_son_bilan() -> void:
	var partie := _partie()
	var fins: Array = []
	partie.bus.ecouter(&"combat_fini", func(d: Dictionary) -> void: fins.append(d))
	var ordre := OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 1}])
	var heros := partie.heros_principal()
	assert_eq(partie.executer(ordre), "")
	assert_eq(partie.horloge.actions_jouees, 1)
	assert_eq(fins.size(), 1)
	assert_eq(partie.rencontres_jouees, 1)
	assert_false(ordre.journal_du_combat.is_empty())
	if fins[0]["issue"] == "victoire":
		assert_eq(heros.xp, 100, "XP du gobelin (fiche, 50) × xp_combat_mult (2) au seul héros")
		assert_between(heros.pv, 1, heros.pv_max)


func test_meme_lancement_memes_ordres_meme_partie() -> void:
	var partie := _partie(1234)
	var composition := [{"fiche": "monstres-loup", "nombre": 1}]
	partie.executer(OrdreCombattre.new(composition))
	partie.executer(OrdreSeReposer.new(&"court"))
	if not partie.est_terminee() and partie.heros_principal() and partie.heros_principal().pv > 0:
		partie.executer(OrdreCombattre.new(composition))
	var rejouee := Partie.rejouer(partie.lancement, partie.journal_ordres, catalogue)
	assert_eq(rejouee.empreinte(), partie.empreinte())
	var rechargee := Partie.depuis_dict(partie.vers_dict(), catalogue)
	assert_eq(rechargee.rencontres_jouees, partie.rencontres_jouees)
	assert_eq(rechargee.empreinte(), partie.empreinte())


func test_un_heros_principal_tue_ouvre_la_succession() -> void:
	var trouve := false
	for seed_partie in range(1, 40):
		var partie := _partie(seed_partie)
		partie.executer(OrdreCombattre.new([{"fiche": "monstres-ogre", "nombre": 1}]))
		if partie.morts.is_empty():
			continue
		trouve = true
		assert_true(partie.groupe.is_empty())
		assert_false(partie.heritier_attendu.is_empty(), "un nouveau héros est attendu")
		assert_false(partie.est_terminee(), "la ville tient : la partie continue")
		assert_ne(partie.morts[0].cause_de_mort, "")
		break
	assert_true(trouve, "un ogre finit par tuer un Guerrier de niveau 1")


func test_estimation_avant_la_rencontre() -> void:
	var partie := _partie(77)
	var empreinte := partie.empreinte()
	var facile := EstimationRencontre.estimer(partie, [{"fiche": "monstres-kobold", "nombre": 1}], 1)
	var dure := EstimationRencontre.estimer(partie, [{"fiche": "monstres-ogre", "nombre": 1}], 1)
	gut.p("kobold : %s ; ogre : %s" % [facile, dure])
	assert_eq(partie.empreinte(), empreinte, "estimer ne change pas la partie")
	assert_eq(facile["bande"], "favorable")
	assert_eq(dure["bande"], "defavorable")
	assert_true(dure["risque_de_mort"])
	assert_false(dure["resolution_possible"])
	assert_eq(EstimationRencontre.estimer(partie, [{"fiche": "monstres-ogre", "nombre": 1}], 1), dure, "même rencontre, même estimation")


func test_un_heros_stabilise_reprend_1_pv_a_la_fin_de_l_action_suivante() -> void:
	var trouve := false
	for seed_partie in range(1, 60):
		var partie := _partie(seed_partie)
		partie.executer(OrdreCombattre.new([{"fiche": "monstres-ogre", "nombre": 1}]))
		var heros := partie.heros_principal()
		if heros == null or heros.pv > 0:
			continue
		trouve = true
		assert_eq(heros.reprise_dans, 1, "la fin de l'action du combat est passée")
		var rechargee := Partie.depuis_dict(partie.vers_dict(), catalogue)
		assert_eq(rechargee.heros_principal().reprise_dans, 1, "l'attente se sauvegarde")
		assert_eq(partie.executer(OrdreCombattre.new([{"fiche": "monstres-kobold", "nombre": 1}])), "Aucun héros en état de combattre.")
		# Sans dé de vie dépensé, seule la reprise joue (les dés de vie : test_repos).
		assert_eq(partie.executer(OrdreSeReposer.new(&"court").avec_des_de_vie(heros.identifiant, 0)), "")
		assert_eq(heros.pv, 1)
		assert_eq(heros.reprise_dans, 0)
		break
	assert_true(trouve, "un ogre finit par mettre un Guerrier de niveau 1 à 0 PV sans le tuer")


func test_finir_la_journee_fait_aussi_reprendre_1_pv() -> void:
	var partie := _partie()
	var heros := partie.heros_principal()
	heros.pv = 0
	heros.reprise_dans = 1
	partie.executer(OrdreFinirJournee.new())
	# 4 actions libres = repos long (écart E3 de [01]) : il se remet entièrement.
	assert_eq(heros.pv, heros.pv_max)
	assert_eq(heros.reprise_dans, 0)


func test_estimation_dans_la_salle_du_donjon() -> void:
	var partie := Partie.lancer(Lancement.new(7, {"nom": "Ilse", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var id := partie.population().ajouter_groupe(-1, partie.position, {&"monstres-gobelin": 2}, &"", "site-essai", 1)
	var estimation := EstimationRencontre.estimer(partie, [{"fiche": "monstres-gobelin", "nombre": 2}], 1, id)
	assert_eq(int(estimation["essais"]), 20)
	assert_eq(partie.groupe_en_combat, -1)
	assert_eq(EstimationRencontre.estimer(partie, [{"fiche": "monstres-gobelin", "nombre": 2}], 1, id), estimation, "même estimation")
