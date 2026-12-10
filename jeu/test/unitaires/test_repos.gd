extends GutTest
## Les effets du repos (Repos, écarts E1 à E3 de [01]) : PV, dés de vie, mana, charges,
## et repos des actions non jouées au crépuscule.

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(classe: String = "classes-guerrier") -> Partie:
	return Partie.lancer(Lancement.new(31, {"nom": "Aldric", "espece": "especes-humain",
		"classe": classe, "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func test_des_de_vie_par_rang() -> void:
	var p := _partie().heros_principal()
	assert_eq(Repos.des_de_vie_max(p), 1, "rang 1 : 1 dé")
	p.niveau = 11
	assert_eq(Repos.des_de_vie_max(p), 3, "niveau 11 = rang 3")
	p.dons.append({"id": "corps-de-legende", "palier": 8, "caracteristique": "force"})
	assert_eq(Repos.des_de_vie_max(p), 4, "Corps de légende : +1 dé")
	assert_eq(Repos.faces_du_de_de_vie(p, catalogue), 10, "d10 du guerrier")


func test_repos_court_automatique_jusqu_a_75_pourcent() -> void:
	var partie := _partie()
	var p := partie.heros_principal()
	p.niveau = 21  # 5 dés
	p.pv_max = 60
	p.pv = 10
	assert_eq(partie.executer(OrdreSeReposer.new(&"court")), "")
	assert_gt(p.pv, 10, "le repos court soigne")
	assert_gt(p.des_de_vie_depenses, 0)
	assert_true(p.pv >= 45 or Repos.des_de_vie_restants(p) == 0, "jusqu'à 75 % ou plus de dés")
	if p.des_de_vie_depenses > 1:
		# Le dernier dé n'a été lancé que parce que le seuil n'était pas atteint.
		assert_true(p.pv <= 60)


func test_repos_court_au_choix_et_sans_de() -> void:
	var partie := _partie()
	var p := partie.heros_principal()
	p.pv = 1
	assert_string_contains(partie.executer(OrdreSeReposer.new(&"court").avec_des_de_vie(p.identifiant, 2)), "1 dé(s)")
	assert_eq(partie.executer(OrdreSeReposer.new(&"court").avec_des_de_vie(p.identifiant, 0)), "")
	assert_eq(p.pv, 1, "aucun dé dépensé")
	assert_eq(partie.executer(OrdreSeReposer.new(&"court").avec_des_de_vie(p.identifiant, 1)), "")
	assert_gt(p.pv, 1)
	assert_eq(Repos.des_de_vie_restants(p), 0)
	var pv := p.pv
	assert_eq(partie.executer(OrdreSeReposer.new(&"court")), "")
	assert_eq(p.pv, pv, "plus de dé : plus de soin")


func test_repos_long_rend_tout_et_la_moitie_des_des() -> void:
	var partie := _partie()
	var p := partie.heros_principal()
	p.niveau = 21  # 5 dés
	p.pv = 3
	p.des_de_vie_depenses = 5
	p.charges_utilisees = {"capacites-second-souffle": 2}
	assert_eq(partie.executer(OrdreSeReposer.new(&"long")), "")
	assert_eq(p.pv, p.pv_max)
	assert_eq(p.des_de_vie_depenses, 3, "5 / 2 = 2 dés rendus")
	assert_true(p.charges_utilisees.is_empty())


func test_charges_selon_la_recharge() -> void:
	var court := catalogue.fiche(&"capacites-second-souffle")
	assert_eq(Repos.charges_rendues(court, &"court", 2, 2), 2, "repos_court : tout")
	var indomptable := catalogue.fiche(&"capacites-indomptable")
	assert_eq(str(Repos.recharge_de(indomptable)), "repos_long")
	assert_eq(Repos.charges_rendues(indomptable, &"court", 1, 1), 0)
	assert_eq(Repos.charges_rendues(indomptable, &"moyen", 1, 1), 1, "moitié arrondie au-dessus")
	assert_eq(Repos.charges_rendues(indomptable, &"moyen", 3, 3), 2)
	assert_eq(Repos.charges_rendues(indomptable, &"long", 3, 3), 3)
	var conduit := catalogue.fiche(&"capacites-conduit-divin")
	if conduit and Repos.recharge_de(conduit) is Dictionary:
		assert_eq(Repos.charges_rendues(conduit, &"court", 2, 2), 1, "1 au repos court")
		assert_eq(Repos.charges_rendues(conduit, &"long", 2, 2), 2)


func test_charges_gardees_d_un_combat_a_l_autre() -> void:
	var partie := _partie()
	var p := partie.heros_principal()
	var c := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	var maximum := int(c.ressources["capacites-second-souffle"])
	c.ressources["capacites-second-souffle"] = maximum - 1
	OrdreCombattre._garder_les_charges(c, p)
	assert_eq(p.charges_utilisees, {"capacites-second-souffle": 1})
	var suivant := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(int(suivant.ressources["capacites-second-souffle"]), maximum - 1, "pas remis à neuf")
	assert_eq(partie.executer(OrdreSeReposer.new(&"court")), "")
	assert_true(p.charges_utilisees.is_empty(), "rendu au repos court")


func test_repos_moyen_moitie_du_mana() -> void:
	var partie := _partie("classes-magicien")
	var p := partie.heros_principal()
	p.niveau = 6
	var reserve := Mana.reserve(p, catalogue, partie.reglages)
	p.mana_depense = reserve
	assert_eq(partie.executer(OrdreSeReposer.new(&"moyen")), "")
	assert_eq(p.mana_depense, reserve - ceili(reserve / 2.0))


func test_actions_non_jouees_reposent() -> void:
	assert_eq(Repos.duree_des_actions_libres(0), &"")
	assert_eq(Repos.duree_des_actions_libres(1), &"court")
	assert_eq(Repos.duree_des_actions_libres(3), &"moyen")
	assert_eq(Repos.duree_des_actions_libres(4), &"long")
	var partie := _partie()
	var p := partie.heros_principal()
	p.pv = 2
	var annonces: Array = []
	partie.bus.evenement.connect(func(nom: StringName, d: Dictionary) -> void:
		if nom == &"repos":
			annonces.append(d))
	assert_eq(partie.executer(OrdreFinirJournee.new()), "")
	assert_eq(p.pv, p.pv_max, "4 actions libres = repos long")
	assert_eq(annonces.size(), 1)
	assert_eq(int(annonces[0]["actions_libres"]), 4)


func test_sauvegarde_des_des_et_charges() -> void:
	var p := _partie().heros_principal()
	p.des_de_vie_depenses = 1
	p.charges_utilisees = {"capacites-second-souffle": 1}
	var relu := Personnage.depuis_dict(JSON.parse_string(JSON.stringify(p.vers_dict())))
	assert_eq(relu.des_de_vie_depenses, 1)
	assert_eq(relu.charges_utilisees, {"capacites-second-souffle": 1})
