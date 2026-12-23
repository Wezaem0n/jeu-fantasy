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


func test_les_des_montres_redonnent_les_series_de_la_seed() -> void:
	var series := CreationHeros.series(SEED)
	var des := CreationHeros.des_des_series(SEED)
	for s in CreationHeros.NOMBRE_DE_SERIES:
		for v in CreationHeros.VALEURS_PAR_SERIE:
			assert_eq(CreationHeros.total_des(des[s][v]), int(series[s][v]))


func test_lancer_devoile_les_series_une_a_une_et_place_au_mieux() -> void:
	var modele := ModeleNouvellePartie.new(catalogue, SEED)
	modele.changer_classe(&"classes-magicien")
	assert_eq(modele.lancers_faits, 0)
	modele.lancer_les_des()
	modele.lancer_les_des()
	assert_eq(modele.lancers_faits, 2)
	assert_eq(modele.serie, 1, "le dernier lancer est gardé")
	var serie: Array = modele.series()[1]
	assert_eq(modele.valeur_tiree("intelligence"), serie.max(), "la meilleure valeur va à l'Intelligence du magicien")
	modele.lancer_les_des()
	modele.lancer_les_des()
	assert_eq(modele.lancers_faits, 3, "pas plus de 3 lancers")
	modele.nouvelle_seed()
	assert_eq(modele.lancers_faits, 0, "un autre monde : les dés sont à relancer")


func test_l_ecran_se_construit_et_lance_la_partie() -> void:
	var ecran: EcranNouvellePartie = load("res://scenes/ecrans/nouvelle_partie.tscn").instantiate()
	ecran.modele = ModeleNouvellePartie.new(catalogue, SEED)
	add_child_autofree(ecran)
	var lancees: Array = []
	ecran.partie_lancee.connect(func(p: Partie) -> void: lancees.append(p))
	assert_eq(ecran.modele.etape, 0)
	ecran._suite()
	ecran._suite()
	assert_eq(ecran.modele.etape, 2)
	ecran._suite()
	assert_eq(ecran.modele.etape, 2, "pas de départ sans avoir lancé les dés")
	ecran._lancer()
	await wait_for_signal(ecran.modele.modifie, 5)
	assert_eq(ecran.modele.lancers_faits, 1)
	ecran._suite()
	assert_eq(ecran.modele.etape, 3)
	assert_eq(ecran._champ_seed.text, "003N-QK8N")
	assert_true(ecran._bouton_suite.disabled, "pas de nom : bouton grisé")
	ecran._champ_nom.text_changed.emit("Aldric")
	assert_false(ecran._bouton_suite.disabled)
	ecran._bouton_suite.pressed.emit()
	# Le monde se crée après l'écran « Création du monde… » (deux images plus tard).
	await wait_for_signal(ecran.partie_lancee, 30)
	assert_eq(lancees.size(), 1)
	if lancees.is_empty():
		return
	assert_eq((lancees[0] as Partie).heros_principal().nom, "Aldric")


func test_l_aubergiste_commente_chaque_etape() -> void:
	for classe in CreationHeros.CLASSES_J1:
		assert_ne(TextesPriseEnMain.replique_creation(0, classe, &"especes-humain", -1, false), "", String(classe))
	for espece in CreationHeros.ESPECES_J1:
		assert_ne(TextesPriseEnMain.replique_creation(1, &"classes-guerrier", espece, -1, false), "", String(espece))
	var avant := TextesPriseEnMain.replique_creation(2, &"classes-guerrier", &"especes-humain", -1, false)
	var bas := TextesPriseEnMain.replique_creation(2, &"classes-guerrier", &"especes-humain", 50, false)
	var haut := TextesPriseEnMain.replique_creation(2, &"classes-guerrier", &"especes-humain", 80, false)
	assert_ne(avant, "")
	assert_ne(bas, "")
	assert_ne(bas, haut, "un beau lancer n'a pas la même réplique qu'un mauvais")
	assert_ne(TextesPriseEnMain.replique_creation(3, &"classes-guerrier", &"especes-humain", 70, true),
		TextesPriseEnMain.replique_creation(3, &"classes-guerrier", &"especes-humain", 70, false))


func test_le_style_taverne_trouve_ses_images_et_ses_polices() -> void:
	for nom in ThemeJeu.CADRES:
		assert_true(ThemeJeu.cadre_image(nom) is StyleBoxTexture, nom)
	for chemin in [ThemeJeu.POLICE_TITRE, ThemeJeu.POLICE_CHIFFRES, ThemeJeu.POLICE_TEXTE, ThemeJeu.POLICE_GRAS,
			ThemeJeu.POLICE_TRES_GRAS, ThemeJeu.POLICE_ITALIQUE, ThemeJeu.POLICE_MANUSCRITE, ThemeJeu.IMAGE_TABLE]:
		assert_true(ResourceLoader.exists(chemin), chemin)
	for buste in EcranNouvellePartie.BUSTES.values() + ["nain", "marchand"]:
		assert_not_null(ThemeJeu.texture_buste(buste), buste)
	# Les images d'Alexandre (22 déc.) : accueil, aubergiste selon son humeur, héros en pied, objets.
	assert_true(ResourceLoader.exists(ThemeJeu.IMAGE_ACCUEIL))
	for humeur in ["moqueur", "hilare", "inquiet", "accueillant"]:
		assert_eq(ThemeJeu.texture_aubergiste(humeur).resource_path, ThemeJeu.DOSSIER_AUBERGISTE + humeur + ".png")
	for classe in ["classes-guerrier", "classes-magicien", "classes-roublard", "classes-clerc", "classes-rodeur",
			"classes-occultiste-warlock"]:
		assert_not_null(ThemeJeu.texture_classe(classe), classe)
	assert_not_null(ThemeJeu.texture_objet("epee_longue"))
	assert_eq(TextesPriseEnMain.humeur_creation(2, 80), "accueillant")
	assert_eq(TextesPriseEnMain.humeur_creation(2, 50), "hilare")


## La police du jeu sert partout, même sous un parent qui n'est pas un Control : sinon les
## textes s'élargissent et les boutons du bas sortent de l'écran.
func test_la_police_du_jeu_passe_les_parents_sans_theme() -> void:
	ThemeJeu.poser_partout()
	var parent := Node.new()
	add_child_autofree(parent)
	var texte := Label.new()
	parent.add_child(texte)
	assert_eq(texte.get_theme_font("font"), ThemeJeu.theme().get_font("font", "Label") if ThemeJeu.theme().has_font("font", "Label") else ThemeJeu.theme().default_font)


## Toute la description d'un peuple se lit (« Vision dans le noir » du nain) : elle tient dans
## la carte ou elle défile, et cliquer sur le texte choisit toujours le peuple.
func test_la_description_d_un_peuple_n_est_jamais_coupee() -> void:
	ThemeJeu.poser_partout()
	var ecran := EcranNouvellePartie.new()
	ecran.modele = ModeleNouvellePartie.new(catalogue)
	add_child_autofree(ecran)
	ecran._aller_a(1)
	await wait_process_frames(2)
	var textes := ecran.find_children("*", "Label", true, false).filter(func(l: Label) -> bool:
		return l.text == "Vision dans le noir" and not l.is_queued_for_deletion())
	assert_eq(textes.size(), 1)
	var parent: Node = textes[0].get_parent()
	while parent and not parent is ScrollContainer:
		parent = parent.get_parent()
	assert_not_null(parent, "la description défile")
	assert_eq((parent as ScrollContainer).mouse_filter, Control.MOUSE_FILTER_PASS, "le clic passe à la carte")
	assert_eq((parent as ScrollContainer).vertical_scroll_mode, ScrollContainer.SCROLL_MODE_AUTO)
