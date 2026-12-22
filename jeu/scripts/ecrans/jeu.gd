class_name Jeu
extends Node
## La scène principale : le menu, puis l'écran Nouvelle partie ou la partie rechargée,
## puis l'écran de partie. Un seul écran à la fois, remplacé à chaque étape.

var catalogue: Catalogue
var _ecran: Node


func _ready() -> void:
	catalogue = Catalogue.depuis_dossier()
	montrer_menu()


func _remplacer(ecran: Node) -> void:
	if _ecran:
		_ecran.queue_free()
	_ecran = ecran
	add_child(ecran)


func montrer_menu() -> void:
	var menu := Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fond := ColorRect.new()
	fond.color = Color(0.1, 0.1, 0.13)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(fond)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(centre)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 14)
	centre.add_child(colonne)
	var titre := Label.new()
	titre.text = "Jeu Fantasy"
	titre.add_theme_font_size_override("font_size", 40)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(titre)
	var derniere := ModelePartie.derniere_partie()
	_bouton(colonne, "Continuer", func() -> void: continuer(derniere)).disabled = derniere.is_empty()
	_bouton(colonne, "Nouvelle partie", montrer_nouvelle_partie)
	_bouton(colonne, "Quitter", func() -> void: get_tree().quit())
	_remplacer(menu)


func _bouton(parent: Node, texte: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(280, 44)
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
	var modele := ModelePartie.charger(chemin, catalogue)
	if modele == null:
		montrer_menu()
		return
	jouer(modele)


func jouer(modele: ModelePartie) -> void:
	var ecran := EcranPartie.new()
	_remplacer(ecran)
	ecran.ouvrir(modele)
	ecran.retour_au_menu.connect(montrer_menu)
