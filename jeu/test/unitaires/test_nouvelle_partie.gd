extends GutTest
## Tests de l'écran Nouvelle partie (6.3) : le modèle, puis l'écran sans fenêtre.

const SEED := 123456789

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func test_une_seed_tapee_donne_le_meme_monde_et_les_memes_series() -> void:
	var modele := ModeleNouvellePartie.new(catalogue, 1)
	modele.taper_seed("003N-QK8N")
	assert_eq(modele.seed_partie, SEED)
	assert_eq(modele.series(), CreationHeros.series(SEED))
	modele.taper_seed("   ")
	assert_eq(modele.seed_partie, SEED, "un texte vide ne change rien")


func test_echanger_deplace_les_valeurs_et_la_valeur_finale_compte_le_bonus() -> void:
	var modele := ModeleNouvellePartie.new(catalogue, SEED)
	var force := modele.valeur_tiree("force")
	var charisme := modele.valeur_tiree("charisme")
	modele.echanger("force", "charisme")
	assert_eq(modele.valeur_tiree("force"), charisme)
	assert_eq(modele.valeur_tiree("charisme"), force)
	modele.changer_espece(&"especes-nain")
	assert_eq(modele.bonus_espece("constitution"), 2)


func test_sans_nom_on_ne_peut_pas_commencer_mais_l_apercu_marche() -> void:
	var modele := ModeleNouvellePartie.new(catalogue, SEED)
	assert_string_contains(modele.raison(), "nom")
	assert_null(modele.lancer())
	assert_not_null(modele.apercu())
	modele.changer_nom("Aldric")
	assert_eq(modele.raison(), "")
	var partie := modele.lancer()
	assert_eq(partie.heros_principal().nom, "Aldric")
	assert_eq(partie.lancement.seed_partie, SEED)


func test_l_ecran_se_construit_et_lance_la_partie() -> void:
	var ecran: EcranNouvellePartie = load("res://scenes/ecrans/nouvelle_partie.tscn").instantiate()
	ecran.modele = ModeleNouvellePartie.new(catalogue, SEED)
	add_child_autofree(ecran)
	var lancees: Array = []
	ecran.partie_lancee.connect(func(p: Partie) -> void: lancees.append(p))
	assert_true(ecran._bouton_commencer.disabled, "pas de nom : bouton grisé")
	assert_eq(ecran._champ_seed.text, "003N-QK8N")
	ecran._boutons_series[2].pressed.emit()
	assert_eq(ecran.modele.serie, 2)
	ecran._champ_nom.text_changed.emit("Aldric")
	assert_false(ecran._bouton_commencer.disabled)
	ecran._bouton_commencer.pressed.emit()
	# Le monde se crée après l'écran « Création du monde… » (deux images plus tard).
	await wait_for_signal(ecran.partie_lancee, 30)
	assert_eq(lancees.size(), 1)
	if lancees.is_empty():
		return
	assert_eq((lancees[0] as Partie).heros_principal().nom, "Aldric")
