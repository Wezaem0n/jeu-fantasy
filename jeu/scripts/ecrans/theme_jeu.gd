class_name ThemeJeu
extends RefCounted
## L'habillage de tous les écrans, à un seul endroit : couleurs, polices, cadres et boutons.
##
## Les écrans ne choisissent jamais une couleur ou une police eux-mêmes : ils demandent
## ici un cadre, un titre, un bouton principal… Le style final (Alexandre choisira parmi
## les directions du fil de l'interface) se fera en changeant ce fichier seulement.
## Style provisoire : celui des maquettes du 22 déc. (fond bleu nuit, cadres dorés,
## Grenze Gotisch pour les titres, Alegreya Sans pour le reste).
## Icônes : Game-icons.net (CC BY 3.0), voir images/interface/CREDITS.md.

const FOND := Color("#0f1a20")
const CADRE := Color("#1a262e")
const CADRE_CHOISI := Color("#2c4450")
const BORD := Color("#4a5a63")
const OR := Color("#e0a458")
const OR_CLAIR := Color("#ffe0ae")
const TITRE := Color("#f0cb93")
const TEXTE := Color("#ece4d4")
const TEXTE_DOUX := Color("#a9b7bd")
const TEXTE_SUR_OR := Color("#2a1a08")
const CYAN := Color("#8fe0e0")
const BULLE := Color("#9fe3e3")
const VERT := Color("#7fd36a")
const ROUGE := Color("#e06a5a")

const POLICE_TITRE := "res://polices/GrenzeGotisch.ttf"
const POLICE_TEXTE := "res://polices/AlegreyaSans-Regular.ttf"
const POLICE_GRAS := "res://polices/AlegreyaSans-Bold.ttf"
const POLICE_ITALIQUE := "res://polices/AlegreyaSans-Italic.ttf"
const DOSSIER_ICONES := "res://images/interface/icones/"

static var _theme: Theme
static var _polices := {}
static var _icones := {}


## Le thème de toute la fenêtre (posé une fois par Jeu sur la fenêtre principale).
static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = police()
	t.default_font_size = 19
	t.set_color("font_color", "Label", TEXTE)
	t.set_color("default_color", "RichTextLabel", TEXTE)
	t.set_font("bold_font", "RichTextLabel", police_grasse())
	t.set_font("italics_font", "RichTextLabel", police_italique())
	for genre in ["Button", "OptionButton", "CheckBox", "CheckButton", "MenuButton"]:
		t.set_color("font_color", genre, TEXTE)
		t.set_color("font_hover_color", genre, OR_CLAIR)
		t.set_color("font_pressed_color", genre, OR_CLAIR)
		t.set_color("font_focus_color", genre, TEXTE)
		t.set_color("font_disabled_color", genre, Color(TEXTE_DOUX, 0.5))
	t.set_stylebox("normal", "Button", cadre(CADRE, BORD, 8, 1))
	t.set_stylebox("hover", "Button", cadre(CADRE_CHOISI, OR, 8, 1))
	t.set_stylebox("pressed", "Button", cadre(CADRE_CHOISI, OR, 8, 2))
	t.set_stylebox("disabled", "Button", cadre(Color(CADRE, 0.6), Color(BORD, 0.5), 8, 1))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for etat in ["normal", "focus", "read_only"]:
		t.set_stylebox(etat, "LineEdit", cadre(Color("#0c151a"), BORD, 6, 1))
	t.set_color("font_color", "LineEdit", TEXTE)
	t.set_color("font_placeholder_color", "LineEdit", Color(TEXTE_DOUX, 0.6))
	t.set_color("caret_color", "LineEdit", OR_CLAIR)
	t.set_stylebox("panel", "PanelContainer", cadre(CADRE, BORD, 10, 1))
	t.set_stylebox("panel", "TooltipPanel", cadre(Color("#0c151a"), OR, 6, 1))
	t.set_color("font_color", "TooltipLabel", TEXTE)
	t.set_stylebox("background", "ProgressBar", cadre(Color("#0c151a"), Color.TRANSPARENT, 3, 0))
	t.set_stylebox("fill", "ProgressBar", cadre(VERT, Color.TRANSPARENT, 3, 0))
	_theme = t
	return t


static func police() -> Font:
	return _police(POLICE_TEXTE)


static func police_grasse() -> Font:
	return _police(POLICE_GRAS)


static func police_italique() -> Font:
	return _police(POLICE_ITALIQUE)


static func police_titre() -> Font:
	return _police(POLICE_TITRE)


static func _police(chemin: String) -> Font:
	if not _polices.has(chemin):
		_polices[chemin] = load(chemin) if ResourceLoader.exists(chemin) else ThemeDB.fallback_font
	return _polices[chemin]


## Un cadre arrondi : fond, bord, rayon, épaisseur du bord.
static func cadre(fond: Color, bord: Color, rayon: int = 10, epaisseur: int = 1, marge: float = 10.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(epaisseur)
	s.set_corner_radius_all(rayon)
	s.set_content_margin_all(marge)
	s.anti_aliasing = true
	return s


## Le cadre d'un panneau : bord doré si « en_avant » (choisi, important).
static func panneau(en_avant: bool = false) -> StyleBoxFlat:
	return cadre(CADRE_CHOISI if en_avant else CADRE, OR if en_avant else BORD, 10, 2 if en_avant else 1, 14.0)


## Un PanelContainer avec le cadre d'un panneau.
static func boite(en_avant: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panneau(en_avant))
	return p


## Un titre (police gothique).
static func titre(texte: String, taille: int = 30, couleur: Color = TITRE) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_override("font", police_titre())
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	return l


## Un texte courant ; « largeur » > 0 : il passe à la ligne.
static func texte(contenu: String, taille: int = 17, couleur: Color = TEXTE, gras: bool = false) -> Label:
	var l := Label.new()
	l.text = contenu
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	if gras:
		l.add_theme_font_override("font", police_grasse())
	return l


## Un texte qui passe à la ligne dans la largeur qu'on lui donne.
static func paragraphe(contenu: String, taille: int = 17, couleur: Color = TEXTE) -> Label:
	var l := texte(contenu, taille, couleur)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Le bouton de l'action principale d'un écran (doré).
static func bouton_principal(contenu: String, taille: int = 18) -> Button:
	var b := Button.new()
	b.text = contenu
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", police_grasse())
	b.add_theme_font_size_override("font_size", taille)
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(etat, TEXTE_SUR_OR)
	b.add_theme_stylebox_override("normal", cadre(OR, OR_CLAIR, 10, 1, 12.0))
	b.add_theme_stylebox_override("hover", cadre(OR_CLAIR, Color.WHITE, 10, 1, 12.0))
	b.add_theme_stylebox_override("pressed", cadre(OR.darkened(0.15), OR_CLAIR, 10, 1, 12.0))
	b.add_theme_stylebox_override("disabled", cadre(Color(OR, 0.35), Color.TRANSPARENT, 10, 0, 12.0))
	b.custom_minimum_size.y = 46
	return b


## Un bouton secondaire (Retour, Copier…).
static func bouton(contenu: String, taille: int = 16) -> Button:
	var b := Button.new()
	b.text = contenu
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", taille)
	b.custom_minimum_size.y = 40
	return b


## Une carte qu'on peut choisir (classe, peuple, lancer…) : cadre doré quand elle l'est.
static func styler_carte(b: Button, choisie: bool) -> void:
	var fond := CADRE_CHOISI if choisie else CADRE
	var bord := OR if choisie else BORD
	b.add_theme_stylebox_override("normal", cadre(fond, bord, 10, 2 if choisie else 1, 10.0))
	b.add_theme_stylebox_override("hover", cadre(CADRE_CHOISI, OR_CLAIR if choisie else OR, 10, 2, 10.0))
	b.add_theme_stylebox_override("pressed", cadre(CADRE_CHOISI, OR, 10, 2, 10.0))
	b.add_theme_stylebox_override("disabled", cadre(fond, bord, 10, 2 if choisie else 1, 10.0))


## Une icône (images/interface/icones/<nom>.svg), teinte de la couleur donnée ; null si absente.
static func icone(nom: String, taille: float = 24.0, couleur: Color = OR_CLAIR) -> TextureRect:
	var texture := texture_icone(nom)
	if texture == null:
		return null
	var r := TextureRect.new()
	r.texture = texture
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(taille, taille)
	r.modulate = couleur
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func texture_icone(nom: String) -> Texture2D:
	if not _icones.has(nom):
		var chemin := DOSSIER_ICONES + nom + ".svg"
		_icones[nom] = load(chemin) if ResourceLoader.exists(chemin) else null
	return _icones[nom]


## Un portrait rond (images/combat/pions/<nom>.png), avec un anneau doré.
static func portrait(nom_image: String, diametre: float, anneau: Color = OR) -> Control:
	var boite_portrait := Control.new()
	boite_portrait.custom_minimum_size = Vector2(diametre, diametre)
	boite_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rond := Panel.new()
	var style := cadre(CADRE, anneau, int(diametre / 2.0), maxi(2, int(diametre / 40.0)), 0.0)
	rond.add_theme_stylebox_override("panel", style)
	rond.set_anchors_preset(Control.PRESET_FULL_RECT)
	rond.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	rond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boite_portrait.add_child(rond)
	var chemin := "res://images/combat/pions/%s.png" % nom_image
	if ResourceLoader.exists(chemin):
		var image := TextureRect.new()
		image.texture = load(chemin)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.set_anchors_preset(Control.PRESET_FULL_RECT)
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rond.add_child(image)
	var bord := Panel.new()
	var style_bord := cadre(Color.TRANSPARENT, anneau, int(diametre / 2.0), maxi(2, int(diametre / 40.0)), 0.0)
	bord.add_theme_stylebox_override("panel", style_bord)
	bord.set_anchors_preset(Control.PRESET_FULL_RECT)
	bord.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boite_portrait.add_child(bord)
	return boite_portrait


## Un fond plein écran de la couleur du jeu.
static func fond() -> ColorRect:
	var f := ColorRect.new()
	f.color = FOND
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return f


## Des marges autour d'un contenu.
static func marges(gauche: int, haut: int, droite: int, bas: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", gauche)
	m.add_theme_constant_override("margin_top", haut)
	m.add_theme_constant_override("margin_right", droite)
	m.add_theme_constant_override("margin_bottom", bas)
	return m


static func ligne(separation: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separation)
	return h


static func colonne(separation: int = 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separation)
	return v
