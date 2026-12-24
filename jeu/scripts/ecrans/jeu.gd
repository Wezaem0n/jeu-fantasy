class_name Jeu
extends Node
## La scène principale : le menu, puis l'écran Nouvelle partie ou la partie rechargée,
## puis l'écran de partie. Un seul écran à la fois, remplacé à chaque étape.

var catalogue: Catalogue
var _ecran: Node


func _ready() -> void:
	# Tout l'habillage vient de ThemeJeu, posé une fois.
	ThemeJeu.poser_partout()
	add_child(Sons.new())
	ReglagesJoueur.charger()
	catalogue = Catalogue.depuis_dossier()
	if catalogue.nombre() == 0:
		_remplacer(_ecran_message("Les données du jeu sont introuvables (aucune fiche chargée).\nRelance le jeu ; si l'écran revient, signale-le."))
		return
	montrer_menu()


## Un écran plein qui ne montre qu'un texte (chargement ou erreur).
func _ecran_message(texte: String) -> Control:
	var ecran := Control.new()
	ecran.add_child(ThemeJeu.fond())
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	ecran.add_child(centre)
	var label := Label.new()
	label.text = texte
	label.add_theme_font_override("font", ThemeJeu.police_titre())
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_color_override("font_color", ThemeJeu.TITRE_SUR_BOIS)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	centre.add_child(label)
	return ecran


func _remplacer(ecran: Node) -> void:
	if _ecran:
		_ecran.queue_free()
	_ecran = ecran
	# Sous un Node, un Control ne prend pas seul toute la fenêtre : on le lui donne.
	if ecran is Control:
		(ecran as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ecran)


func montrer_menu() -> void:
	Sons.musique("menu")
	# Maquette « Accueil » : l'image d'Alexandre, le titre et les boutons à gauche.
	var menu := Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(ThemeJeu.fond(ThemeJeu.IMAGE_ACCUEIL, false))
	var titre := ThemeJeu.titre("Jeu Fantasy", 110)
	titre.position = Vector2(92, 80)
	menu.add_child(titre)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 18)
	colonne.position = Vector2(96, 300)
	colonne.custom_minimum_size.x = 400
	menu.add_child(colonne)
	var derniere := ModelePartie.derniere_partie()
	if not derniere.is_empty():
		_bouton(colonne, "Continuer", "menu_continuer", func() -> void: continuer(derniere))
	_bouton(colonne, "Nouvelle partie", "menu_nouvelle", montrer_nouvelle_partie)
	_bouton(colonne, "Paramètres", "lieu_construire", montrer_parametres.bind("parametres"))
	_bouton(colonne, "Aide", "onglet_journal", montrer_parametres.bind("aide"))
	_bouton(colonne, "Quitter", "menu_quitter", func() -> void: get_tree().quit())
	_remplacer(menu)


## Les paramètres et l'aide, ouverts depuis le menu.
func montrer_parametres(onglet: String) -> void:
	var ecran := EcranParametres.new()
	ecran.ouvrir(onglet)
	ecran.ferme.connect(montrer_menu)
	_remplacer(ecran)


## F11 : plein écran ou fenêtre, partout dans le jeu.
func _input(event: InputEvent) -> void:
	var touche := event as InputEventKey
	if touche and touche.pressed and not touche.echo and touche.keycode == KEY_F11:
		ReglagesJoueur.regler("plein_ecran", not bool(ReglagesJoueur.valeur("plein_ecran")))
		get_viewport().set_input_as_handled()


## Le premier bouton du menu est rouge, les autres en bois.
func _bouton(parent: Node, texte: String, icone: String, action: Callable) -> Button:
	var premier := parent.get_child_count() == 0
	var b := ThemeJeu.bouton_principal(texte, 30) if premier else ThemeJeu.bouton(texte, 24)
	b.custom_minimum_size = Vector2(400, 84 if premier else 60)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.icon = ThemeJeu.texture_icone(icone)
	b.add_theme_constant_override("icon_max_width", 36 if premier else 30)
	b.add_theme_constant_override("h_separation", 16)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func montrer_nouvelle_partie() -> void:
	var ecran := EcranNouvellePartie.new()
	ecran.modele = ModeleNouvellePartie.new(catalogue)
	ecran.partie_lancee.connect(func(partie: Partie) -> void: jouer(ModelePartie.nouvelle(partie)))
	ecran.retour.connect(montrer_menu)
	_remplacer(ecran)


func continuer(chemin: String) -> void:
	_remplacer(_ecran_message("Chargement de la partie…"))
	await get_tree().process_frame
	await get_tree().process_frame
	var modele := ModelePartie.charger(chemin, catalogue)
	if modele == null:
		_remplacer(_ecran_message("La sauvegarde n'a pas pu être relue."))
		await get_tree().create_timer(3.0).timeout
		montrer_menu()
		return
	jouer(modele)


func jouer(modele: ModelePartie) -> void:
	_remplacer(_ecran_message("Préparation de la carte…"))
	await get_tree().process_frame
	await get_tree().process_frame
	var ecran := EcranPartie.new()
	_remplacer(ecran)
	ecran.ouvrir(modele)
	ecran.retour_au_menu.connect(montrer_menu)
