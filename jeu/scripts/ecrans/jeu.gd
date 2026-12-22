class_name Jeu
extends Node
## La scène principale : le menu, puis l'écran Nouvelle partie ou la partie rechargée,
## puis l'écran de partie. Un seul écran à la fois, remplacé à chaque étape.

var catalogue: Catalogue
var _ecran: Node


func _ready() -> void:
	# Tout l'habillage vient de ThemeJeu, posé une fois sur la fenêtre.
	get_window().theme = ThemeJeu.theme()
	catalogue = Catalogue.depuis_dossier()
	if catalogue.nombre() == 0:
		_remplacer(_ecran_message("Les données du jeu sont introuvables (aucune fiche chargée).\nRelance le jeu ; si l'écran revient, signale-le."))
		return
	montrer_menu()


## Un écran plein qui ne montre qu'un texte (chargement ou erreur).
func _ecran_message(texte: String) -> Control:
	var ecran := Control.new()
	var fond := ColorRect.new()
	fond.color = ThemeJeu.FOND
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	ecran.add_child(fond)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	ecran.add_child(centre)
	var label := Label.new()
	label.text = texte
	label.add_theme_font_size_override("font_size", 24)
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
	var menu := Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fond := ColorRect.new()
	fond.color = ThemeJeu.FOND
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(fond)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(centre)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 14)
	centre.add_child(colonne)
	var titre := ThemeJeu.titre("Jeu Fantasy", 64)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(titre)
	var derniere := ModelePartie.derniere_partie()
	_bouton(colonne, "Continuer", func() -> void: continuer(derniere)).disabled = derniere.is_empty()
	_bouton(colonne, "Nouvelle partie", montrer_nouvelle_partie)
	_bouton(colonne, "Quitter", func() -> void: get_tree().quit())
	_remplacer(menu)


func _bouton(parent: Node, texte: String, action: Callable) -> Button:
	var b := ThemeJeu.bouton_principal(texte, 20) if parent.get_child_count() == 1 else ThemeJeu.bouton(texte, 18)
	b.custom_minimum_size = Vector2(320, 50)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func montrer_nouvelle_partie() -> void:
	var ecran := EcranNouvellePartie.new()
	ecran.modele = ModeleNouvellePartie.new(catalogue)
	var fond := ColorRect.new()
	fond.color = ThemeJeu.FOND
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	ecran.add_child(fond)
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
