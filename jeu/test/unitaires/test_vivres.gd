extends GutTest
## Rations au crépuscule et épuisement (Vivres, écarts E4 et E5 de [01]).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie() -> Partie:
	return Partie.lancer(Lancement.new(31, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func _hors_de_la_ville(partie: Partie) -> void:
	partie.position += Vector2i(3, 0)
	assert_false(partie.en_ville())


func test_rations_de_depart_et_repas_du_soir() -> void:
	var partie := _partie()
	var p := partie.heros_principal()
	assert_eq(Vivres.rations(partie.groupe), 10)
	assert_eq(Vivres.jours_de_vivres(partie.groupe), 10)
	assert_eq(partie.executer(OrdreFinirJournee.new()), "")
	assert_eq(Vivres.rations(partie.groupe), 10, "en ville, l'auberge nourrit")
	_hors_de_la_ville(partie)
	assert_eq(partie.executer(OrdreFinirJournee.new()), "")
	assert_eq(Vivres.rations(partie.groupe), 9)
	assert_eq(p.jours_sans_manger, 0)


func test_faim_et_epuisement() -> void:
	var partie := _partie()
	var p := partie.heros_principal()
	p.sac.clear()
	_hors_de_la_ville(partie)
	var jours := 0
	while p.epuisement == 0 and jours < 10:
		assert_eq(partie.executer(OrdreFinirJournee.new()), "")
		jours += 1
	assert_eq(p.epuisement, 1, "la faim finit par épuiser")
	assert_eq(p.jours_sans_manger, jours)
	var c := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	p.epuisement = 0
	var frais := Combattant.depuis_personnage(p, catalogue, partie.reglages)
	assert_eq(int(c.attaques[0]["bonus"]), int(frais.attaques[0]["bonus"]) - 2, "−2 aux attaques")
	assert_eq(c.bonus_sauvegarde("force"), frais.bonus_sauvegarde("force") - 2, "−2 aux sauvegardes")
	assert_eq(c.vitesse(), frais.vitesse() - 1, "−1 case")


func test_jeune_long_epuise_sans_jet() -> void:
	var partie := _partie()
	var p := partie.heros_principal()
	p.caracteristiques["constitution"] = 30  # +10 : les jets de faim réussissent toujours
	assert_eq(Vivres.jours_de_jeune_toleres(p, partie.reglages), 13)
	p.caracteristiques["constitution"] = 10
	assert_eq(Vivres.jours_de_jeune_toleres(p, partie.reglages), 3)
	p.jours_sans_manger = 3
	p.sac.clear()
	_hors_de_la_ville(partie)
	assert_eq(partie.executer(OrdreFinirJournee.new()), "")
	assert_gte(p.epuisement, 1, "4e jour sans manger : +1 sans jet")


func test_mort_par_epuisement() -> void:
	var partie := _partie()
	var p := partie.heros_principal()
	partie.ajouter_epuisement(p, 5, "essai")
	assert_false(p.mort)
	partie.ajouter_epuisement(p, 1, "marche forcée")
	assert_true(p.mort)
	assert_eq(p.cause_de_mort, "épuisement")


func test_repos_long_retire_un_niveau_si_le_heros_a_mange() -> void:
	var partie := _partie()
	var p := partie.heros_principal()
	p.epuisement = 2
	assert_eq(partie.executer(OrdreSeReposer.new(&"long")), "")
	assert_eq(p.epuisement, 1, "a mangé : −1")
	p.jours_sans_manger = 1
	partie.horloge.jour += 0
	var effets := Repos.appliquer(p, &"long", Hasard.flux(1, "essai"), catalogue, partie.reglages)
	assert_eq(p.epuisement, 1, "n'a pas mangé : rien")
	assert_false(effets.has("epuisement"))


func test_sauvegarde() -> void:
	var p := _partie().heros_principal()
	p.epuisement = 2
	p.jours_sans_manger = 3
	var relu := Personnage.depuis_dict(JSON.parse_string(JSON.stringify(p.vers_dict())))
	assert_eq(relu.epuisement, 2)
	assert_eq(relu.jours_sans_manger, 3)
