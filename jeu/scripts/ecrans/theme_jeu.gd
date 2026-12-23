class_name ThemeJeu
extends RefCounted
## L'habillage de tous les écrans, à un seul endroit : couleurs, polices, cadres et boutons.
##
## Style A, « la table de la taverne », choisi par Alexandre le 22 déc. : une table en bois,
## des feuilles de papier punaisées, des cartes à jouer, des boutons en bois et en cire rouge.
## Source : /mnt/project-files/interface/theme_taverne.json (fil « Refondre l'interface »).
## Les cadres, la table et l'aubergiste sont provisoires : on les remplace en changeant les
## images de images/interface/taverne/, sans toucher aux écrans.
##
## Les écrans ne choisissent jamais une couleur, une police ou un cadre eux-mêmes : ils
## demandent ici un rôle (panneau, carte de choix, bouton principal, jeton…).
## Deux surfaces : le BOIS (textes clairs) et le PAPIER (textes foncés).
## Icônes : Game-icons.net (CC BY 3.0) ; polices sous OFL ; voir images/interface/CREDITS.md.

# --- Couleurs -------------------------------------------------------------------------------

## Sur papier.
const TEXTE := Color("#2a160c")
const TEXTE_DOUX := Color("#6b4a2c")
const TITRE := Color("#8a1f17")
const PAPIER := Color("#f3dfb4")
const PAPIER_CHOISI := Color("#fff3d0")
const PAPIER_CREUX := Color("#e2c68e")
const CONTOUR := Color("#2a160c")
## Sur bois.
const SUR_BOIS := Color("#ffeccb")
const SUR_BOIS_DOUX := Color("#d9b585")
const TITRE_SUR_BOIS := Color("#ffdc9c")
const BOIS := Color("#3b2213")
const BOIS_CLAIR := Color("#6d4527")
## Partout.
const CHOISI := Color("#ffcf6b")
const BIEN := Color("#2f6238")
const MAL := Color("#a8231a")
const VOILE := Color("#1d0d06b0")
const JAUGE_FOND := Color("#6b4526")
const JAUGE_VIE := Color("#4f8a3c")
const TAPIS := [Color("#2f6b4a"), Color("#173a28")]
const SAC := [Color("#6d4527"), Color("#3b2213")]

## Anciens noms, gardés pour les écrans pas encore passés au style taverne.
const FOND := BOIS
const OR := CHOISI
const OR_CLAIR := TITRE_SUR_BOIS
const ROUGE := MAL
const VERT := BIEN

## Une couleur par classe : [claire au centre, foncée au bord].
const COULEURS_CLASSES := {
	&"classes-guerrier": [Color("#a8322a"), Color("#5e1713")],
	&"classes-magicien": [Color("#2f5597"), Color("#162b52")],
	&"classes-roublard": [Color("#3b7044"), Color("#193a20")],
	&"classes-clerc": [Color("#b98524"), Color("#5f410c")],
	&"classes-rodeur": [Color("#93521f"), Color("#482408")],
	&"classes-occultiste-warlock": [Color("#63398a"), Color("#2d1545")],
}
const COULEURS_NEUTRES := [Color("#4a5f74"), Color("#1f2b38")]

# --- Polices --------------------------------------------------------------------------------

const POLICE_TITRE := "res://polices/Almendra-700.ttf"
## Le 1 d'Almendra ressemble à un I : les chiffres mis en avant s'écrivent en Bree Serif.
const POLICE_CHIFFRES := "res://polices/BreeSerif.ttf"
const POLICE_TEXTE := "res://polices/AlegreyaSans-500.ttf"
const POLICE_GRAS := "res://polices/AlegreyaSans-700.ttf"
const POLICE_TRES_GRAS := "res://polices/AlegreyaSans-800.ttf"
const POLICE_ITALIQUE := "res://polices/AlegreyaSans-Italic.ttf"
## Paroles de l'aubergiste, nom du héros, valeurs des caractéristiques.
const POLICE_MANUSCRITE := "res://polices/CaveatBrush.ttf"

# --- Images ---------------------------------------------------------------------------------

const DOSSIER_ICONES := "res://images/interface/icones/"
const DOSSIER_CADRES := "res://images/interface/taverne/cadres/"
const DOSSIER_BUSTES := "res://images/interface/taverne/bustes/"
const IMAGE_TABLE := "res://images/interface/taverne/matieres/bois.jpg"
const IMAGE_ACCUEIL := "res://images/interface/taverne/decors/accueil.jpg"
## Images d'Alexandre (22 déc.), découpées par le fil de l'interface.
const DOSSIER_AUBERGISTE := "res://images/interface/taverne/aubergiste/"
const DOSSIER_CLASSES := "res://images/interface/taverne/classes/"
const DOSSIER_OBJETS := "res://images/interface/taverne/objets/"
## Voile sombre posé sur la table, pour que les titres clairs se lisent : [hauteur, opacité].
const VOILE_DE_LA_TABLE := [[0.0, 0.78], [0.15, 0.30], [1.0, 0.60]]

## Découpe en neuf zones de chaque cadre : [gauche, haut, droite, bas], en pixels de l'image.
## Chaque image a un bord transparent (« deborde » : 10 px, 50 pour carte_choisie avec sa
## lueur) qui dépasse de la boîte, pour que le bord peint tombe sur le bord de la boîte.
## « dedans » : la marge du contenu, mesurée depuis le bord peint.
const CADRES := {
	"panneau_papier": {"marges": [26, 26, 26, 26], "dedans": [22, 18, 22, 18], "deborde": 10},
	"plateau_bois": {"marges": [32, 32, 32, 32], "dedans": [38, 26, 38, 26], "deborde": 10},
	"carte": {"marges": [28, 28, 28, 28], "dedans": [10, 8, 10, 8], "deborde": 10},
	"carte_choisie": {"marges": [68, 68, 68, 68], "dedans": [10, 8, 10, 8], "deborde": 50},
	"bouton_rouge": {"marges": [22, 22, 22, 22], "dedans": [24, 6, 24, 8], "deborde": 10},
	"bouton_bois": {"marges": [22, 22, 22, 22], "dedans": [16, 4, 16, 6], "deborde": 10},
	"bandeau_bois": {"marges": [16, 18, 16, 16], "dedans": [16, 8, 16, 8], "deborde": 0},
	"etiquette": {"marges": [20, 20, 20, 20], "dedans": [16, 8, 16, 8], "deborde": 10},
}

# --- Mouvements -----------------------------------------------------------------------------

const ROTATIONS_CARTES := [-4.0, 2.0, -1.5, 3.0, -2.5, 4.0]
const ROTATIONS_FEUILLES := [-1.4, -1.0, -1.2]
## Option « animations réduites » : plus de survol qui monte ni de lueur qui bouge.
static var animations_reduites := false

static var _theme: Theme
static var _ressources := {}


## Pose le thème partout. Un thème posé sur la fenêtre s'arrête au premier parent qui n'est
## pas un Control (Jeu, EcranPartie, les CanvasLayer) : les textes sans police à eux
## prenaient celle de Godot, plus large, et les écrans débordaient. Le thème par défaut de
## Godot, lui, sert à tout ce qui n'en a pas d'autre.
static func poser_partout() -> void:
	ThemeDB.get_default_theme().merge_with(theme())


## Le thème du jeu (posé une fois par Jeu, voir poser_partout).
## Par défaut on est sur le bois : textes clairs, boutons en bois.
static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = police()
	t.default_font_size = 19
	t.set_color("font_color", "Label", SUR_BOIS)
	t.set_color("default_color", "RichTextLabel", SUR_BOIS)
	t.set_font("bold_font", "RichTextLabel", police_grasse())
	t.set_font("italics_font", "RichTextLabel", police_italique())
	for genre in ["Button", "OptionButton", "CheckBox", "CheckButton", "MenuButton"]:
		t.set_color("font_color", genre, SUR_BOIS)
		t.set_color("font_hover_color", genre, TITRE_SUR_BOIS)
		t.set_color("font_pressed_color", genre, CHOISI)
		t.set_color("font_focus_color", genre, SUR_BOIS)
		t.set_color("font_disabled_color", genre, Color(SUR_BOIS, 0.6))
	t.set_stylebox("normal", "Button", cadre_image("bouton_bois"))
	t.set_stylebox("hover", "Button", cadre_image("bouton_bois", Color(1.15, 1.1, 1.05)))
	t.set_stylebox("pressed", "Button", cadre_image("bouton_bois", Color(0.85, 0.85, 0.85)))
	t.set_stylebox("disabled", "Button", cadre_image("bouton_bois", Color(0.75, 0.72, 0.7, 0.8)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for etat in ["normal", "hover", "pressed", "disabled", "focus"]:
		t.set_stylebox(etat, "OptionButton", t.get_stylebox(etat, "Button"))
	for etat in ["normal", "focus", "read_only"]:
		t.set_stylebox(etat, "LineEdit", cadre(Color(BOIS, 0.85), BOIS_CLAIR, 6, 1))
	t.set_color("font_color", "LineEdit", SUR_BOIS)
	t.set_color("font_placeholder_color", "LineEdit", Color(SUR_BOIS_DOUX, 0.7))
	t.set_color("caret_color", "LineEdit", CHOISI)
	t.set_stylebox("panel", "PanelContainer", cadre(Color(BOIS, 0.92), BOIS_CLAIR, 8, 2))
	t.set_stylebox("panel", "TooltipPanel", cadre(PAPIER, CONTOUR, 6, 2))
	t.set_color("font_color", "TooltipLabel", TEXTE)
	t.set_stylebox("background", "ProgressBar", cadre(JAUGE_FOND, CONTOUR, 4, 1, 0.0))
	t.set_stylebox("fill", "ProgressBar", cadre(JAUGE_VIE, Color.TRANSPARENT, 4, 0, 0.0))
	# Une barre de défilement qui se voit, sur le bois comme sur le papier.
	t.set_stylebox("scroll", "VScrollBar", cadre(Color(BOIS, 0.35), Color.TRANSPARENT, 5, 0, 5.0))
	t.set_stylebox("grabber", "VScrollBar", cadre(BOIS_CLAIR, CONTOUR, 5, 1, 5.0))
	t.set_stylebox("grabber_highlight", "VScrollBar", cadre(CHOISI, CONTOUR, 5, 1, 5.0))
	t.set_stylebox("grabber_pressed", "VScrollBar", cadre(CHOISI, CONTOUR, 5, 1, 5.0))
	_theme = t
	return t


# --- Polices --------------------------------------------------------------------------------

static func police() -> Font:
	return _charger(POLICE_TEXTE, ThemeDB.fallback_font)


static func police_grasse() -> Font:
	return _charger(POLICE_GRAS, ThemeDB.fallback_font)


static func police_tres_grasse() -> Font:
	return _charger(POLICE_TRES_GRAS, ThemeDB.fallback_font)


static func police_italique() -> Font:
	return _charger(POLICE_ITALIQUE, ThemeDB.fallback_font)


static func police_titre() -> Font:
	return _charger(POLICE_TITRE, ThemeDB.fallback_font)


static func police_chiffres() -> Font:
	return _charger(POLICE_CHIFFRES, ThemeDB.fallback_font)


static func police_manuscrite() -> Font:
	return _charger(POLICE_MANUSCRITE, ThemeDB.fallback_font)


static func _charger(chemin: String, defaut: Variant = null) -> Variant:
	if not _ressources.has(chemin):
		_ressources[chemin] = load(chemin) if ResourceLoader.exists(chemin) else defaut
	return _ressources[chemin]


# --- Cadres ---------------------------------------------------------------------------------

## Un cadre plat arrondi : fond, bord, rayon, épaisseur du bord.
static func cadre(fond: Color, bord: Color, rayon: int = 10, epaisseur: int = 1, marge: float = 10.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(epaisseur)
	s.set_corner_radius_all(rayon)
	s.set_content_margin_all(marge)
	s.anti_aliasing = true
	return s


## Un cadre peint découpé en neuf zones (images/interface/taverne/cadres/<nom>.png).
## « teinte » éclaire ou assombrit (survol, appui).
static func cadre_image(nom: String, teinte: Color = Color.WHITE) -> StyleBox:
	var texture: Texture2D = _charger(DOSSIER_CADRES + nom + ".png")
	if texture == null:
		return cadre(PAPIER, CONTOUR, 8, 2)
	var reglage: Dictionary = CADRES.get(nom, {"marges": [16, 16, 16, 16], "dedans": [16, 16, 16, 16]})
	var s := StyleBoxTexture.new()
	s.texture = texture
	s.modulate_color = teinte
	var cotes := [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]
	var deborde: int = reglage.get("deborde", 0)
	for i in 4:
		s.set_texture_margin(cotes[i], reglage["marges"][i])
		s.set_content_margin(cotes[i], reglage["dedans"][i])
		s.set_expand_margin(cotes[i], deborde)
	return s


## Une feuille de papier (panneau, fiche du héros, bulle du guide).
static func panneau(_en_avant: bool = false) -> StyleBox:
	return cadre_image("panneau_papier")


## Un PanelContainer en papier.
static func boite(_en_avant: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panneau())
	return p


## Une bande de papier simple (étiquette, ligne d'information).
static func etiquette() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", cadre_image("etiquette"))
	return p


## Le plateau en bois (panneau de détail) : son centre est peint du dégradé donné
## (couleur de la classe, tapis de jeu, sac). Rend [le plateau, la boîte où mettre le contenu].
static func plateau(couleurs: Array = TAPIS) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var sous := marges(6, 6, 6, 6)
	sous.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dedans := Panel.new()
	dedans.add_theme_stylebox_override("panel", cadre(couleurs[1], Color.TRANSPARENT, 6, 0, 0.0))
	dedans.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	dedans.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var degrade := degrade_rond(couleurs[0], couleurs[1])
	degrade.set_anchors_preset(Control.PRESET_FULL_RECT)
	dedans.add_child(degrade)
	sous.add_child(dedans)
	p.add_child(sous)
	var contenu := marges(30, 20, 30, 20)
	p.add_child(contenu)
	var bord := Panel.new()
	bord.add_theme_stylebox_override("panel", cadre_image("plateau_bois"))
	bord.set_anchors_preset(Control.PRESET_FULL_RECT)
	bord.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(bord)
	return [p, contenu]


## Un dégradé rond, clair au centre (fond des bustes, plateau de la classe).
static func degrade_rond(centre: Color, bord: Color, foyer: Vector2 = Vector2(0.5, 0.4)) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, centre)
	g.set_color(1, bord)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = foyer
	t.fill_to = foyer + Vector2(0.75, 0.0)
	t.width = 128
	t.height = 128
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Les deux couleurs d'une classe (neutres si la classe n'en a pas).
static func couleurs_classe(classe: StringName) -> Array:
	return COULEURS_CLASSES.get(classe, COULEURS_NEUTRES)


# --- Textes ---------------------------------------------------------------------------------

## Un titre (Almendra). Sur le bois par défaut ; « TITRE » pour le papier.
static func titre(contenu: String, taille: int = 30, couleur: Color = TITRE_SUR_BOIS) -> Label:
	var l := Label.new()
	l.text = contenu
	l.add_theme_font_override("font", police_titre())
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	if couleur.get_luminance() > 0.5:
		# Une ombre portée sur le bois, comme une lettre gravée.
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 3)
	return l


## Un texte courant (sur papier par défaut).
static func texte(contenu: String, taille: int = 18, couleur: Color = TEXTE, gras: bool = false) -> Label:
	var l := Label.new()
	l.text = contenu
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	if gras:
		l.add_theme_font_override("font", police_grasse())
	return l


## Un texte qui passe à la ligne dans la largeur qu'on lui donne.
static func paragraphe(contenu: String, taille: int = 18, couleur: Color = TEXTE) -> Label:
	var l := texte(contenu, taille, couleur)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Un chiffre mis en avant (Bree Serif : le 1 d'Almendra ressemble à un I).
static func chiffre(contenu: String, taille: int = 28, couleur: Color = TEXTE) -> Label:
	var l := texte(contenu, taille, couleur)
	l.add_theme_font_override("font", police_chiffres())
	return l


## Une écriture à la main (paroles de l'aubergiste, nom du héros, valeurs).
static func manuscrit(contenu: String, taille: int = 24, couleur: Color = TEXTE) -> Label:
	var l := texte(contenu, taille, couleur)
	l.add_theme_font_override("font", police_manuscrite())
	return l


# --- Boutons --------------------------------------------------------------------------------

## Le bouton de l'action principale d'un écran (rouge, comme un sceau de cire).
static func bouton_principal(contenu: String, taille: int = 26) -> Button:
	var b := Button.new()
	b.text = contenu
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", police_titre())
	b.add_theme_font_size_override("font_size", taille)
	for etat in ["font_color", "font_focus_color"]:
		b.add_theme_color_override(etat, Color("#fff0d6"))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", TITRE_SUR_BOIS)
	b.add_theme_color_override("font_disabled_color", Color("#fff0d6", 0.55))
	b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	b.add_theme_constant_override("shadow_offset_y", 2)
	b.add_theme_stylebox_override("normal", cadre_image("bouton_rouge"))
	b.add_theme_stylebox_override("hover", cadre_image("bouton_rouge", Color(1.15, 1.08, 1.05)))
	b.add_theme_stylebox_override("pressed", cadre_image("bouton_rouge", Color(0.85, 0.85, 0.85)))
	b.add_theme_stylebox_override("disabled", cadre_image("bouton_rouge", Color(0.75, 0.7, 0.7, 0.6)))
	b.custom_minimum_size.y = 60
	return b


## Un bouton secondaire en bois (Retour, Copier…).
static func bouton(contenu: String, taille: int = 18) -> Button:
	var b := Button.new()
	b.text = contenu
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", police_grasse())
	b.add_theme_font_size_override("font_size", taille)
	b.add_theme_stylebox_override("normal", cadre_image("bouton_bois"))
	b.add_theme_stylebox_override("hover", cadre_image("bouton_bois", Color(1.15, 1.1, 1.05)))
	b.add_theme_stylebox_override("pressed", cadre_image("bouton_bois", Color(0.85, 0.85, 0.85)))
	b.add_theme_stylebox_override("disabled", cadre_image("bouton_bois", Color(0.75, 0.72, 0.7, 0.8)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for etat in ["font_color", "font_focus_color"]:
		b.add_theme_color_override(etat, SUR_BOIS)
	b.add_theme_color_override("font_hover_color", TITRE_SUR_BOIS)
	# Grisé mais lisible : on doit pouvoir lire ce qu'on ne peut pas encore faire.
	b.add_theme_color_override("font_disabled_color", Color(SUR_BOIS, 0.6))
	b.custom_minimum_size.y = 44
	return b


## Une carte qu'on peut choisir : carte à jouer en papier, entourée d'or quand elle l'est.
static func styler_carte(b: Button, choisie: bool) -> void:
	var nom := "carte_choisie" if choisie else "carte"
	b.add_theme_stylebox_override("normal", cadre_image(nom))
	b.add_theme_stylebox_override("hover", cadre_image(nom, Color(1.04, 1.03, 1.0)))
	b.add_theme_stylebox_override("pressed", cadre_image(nom, Color(0.95, 0.93, 0.9)))
	b.add_theme_stylebox_override("disabled", cadre_image(nom, Color(1, 1, 1, 0.75)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


## Une carte posée de travers sur la table : penchée de « degres », droite et un peu plus
## grande quand elle est choisie, et qui se soulève au survol. Les conteneurs redressent
## leurs enfants : la carte est donc mise dans un support, qu'on rend.
static func poser_de_travers(carte_posee: Control, degres: float, choisie: bool, taille: Vector2) -> Control:
	var support := Control.new()
	support.custom_minimum_size = taille
	support.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	support.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carte_posee.set_anchors_preset(Control.PRESET_FULL_RECT)
	support.add_child(carte_posee)
	carte_posee.resized.connect(func() -> void: carte_posee.pivot_offset = carte_posee.size / 2.0)
	carte_posee.rotation_degrees = 0.0 if choisie else degres
	carte_posee.scale = Vector2.ONE * (1.07 if choisie else 1.0)
	var haut := -16.0 if choisie else 0.0
	carte_posee.offset_top = haut
	carte_posee.offset_bottom = haut
	carte_posee.z_index = 1 if choisie else 0
	if not choisie:
		carte_posee.mouse_entered.connect(func() -> void: _soulever(carte_posee, -16.0))
		carte_posee.mouse_exited.connect(func() -> void: _soulever(carte_posee, 0.0))
	return support


## Un écran simple : la table, un titre, et une feuille de papier dont le contenu défile.
## Rend {"fond", "tete" (la ligne du titre), "corps" (la colonne à remplir), "pied"}.
static func feuille_pleine(nom_de_l_ecran: String) -> Dictionary:
	var racine := Control.new()
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.add_child(fond())
	var cadre_marges := marges(48, 24, 48, 28)
	cadre_marges.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.add_child(cadre_marges)
	var page := colonne(14)
	cadre_marges.add_child(page)
	var tete := ligne(16)
	tete.custom_minimum_size.y = 64
	var nom := titre(nom_de_l_ecran, 52)
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(nom)
	page.add_child(tete)
	var papier := boite()
	papier.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(papier)
	var defilement := ScrollContainer.new()
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	papier.add_child(defilement)
	var corps := colonne(12)
	corps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defilement.add_child(corps)
	var pied := ligne(16)
	pied.alignment = BoxContainer.ALIGNMENT_END
	page.add_child(pied)
	return {"fond": racine, "tete": tete, "corps": corps, "pied": pied}


## Le texte d'une carte cliquable : il défile (molette ou barre) quand il est plus long que la
## carte, au lieu d'être coupé en bas. Les clics passent à la carte.
static func defilement_de_carte(contenu: Control) -> ScrollContainer:
	var d := ScrollContainer.new()
	d.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.mouse_filter = Control.MOUSE_FILTER_PASS
	contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contenu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for enfant in contenu.get_children():
		(enfant as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.add_child(contenu)
	return d


static func _soulever(c: Control, haut: float) -> void:
	if animations_reduites or not c.is_inside_tree():
		c.offset_top = haut
		c.offset_bottom = haut
		return
	var t := c.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "offset_top", haut, 0.25)
	t.tween_property(c, "offset_bottom", haut, 0.25)


static func texture_jeton(choisi: bool = false) -> Texture2D:
	return _charger(DOSSIER_CADRES + ("jeton_choisi" if choisi else "jeton") + ".png")


## Une jauge de vie (vert sur brun).
static func jauge(valeur: int, maximum: int, taille: Vector2 = Vector2(130, 12)) -> ProgressBar:
	var j := ProgressBar.new()
	j.show_percentage = false
	j.custom_minimum_size = taille
	j.max_value = maxi(1, maximum)
	j.value = clampi(valeur, 0, maxi(1, maximum))
	j.add_theme_stylebox_override("background", cadre(JAUGE_FOND, CONTOUR, 4, 1, 0.0))
	j.add_theme_stylebox_override("fill", cadre(JAUGE_VIE, Color.TRANSPARENT, 4, 0, 0.0))
	j.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return j


## Un jeton rond en bois (icône d'atout, d'objet, numéro d'étape) ; doré s'il est choisi.
static func jeton(taille: float, choisi: bool = false) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture_jeton(choisi)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(taille, taille)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Un jeton avec une icône dessus.
static func jeton_icone(nom_icone: String, taille: float = 54.0, choisi: bool = false) -> Control:
	var j := jeton(taille, choisi)
	var ic := icone(nom_icone, taille * 0.52, Color("#3a1f0e"))
	if ic:
		var centre := CenterContainer.new()
		centre.set_anchors_preset(Control.PRESET_FULL_RECT)
		centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		centre.add_child(ic)
		j.add_child(centre)
	return j


## La punaise rouge d'une feuille.
static func punaise() -> TextureRect:
	var r := TextureRect.new()
	r.texture = _charger(DOSSIER_CADRES + "punaise.png")
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# --- Icônes, bustes, portraits ----------------------------------------------------------------

## Une icône (images/interface/icones/<nom>.svg), teinte de la couleur donnée ; null si absente.
static func icone(nom: String, taille: float = 24.0, couleur: Color = TITRE_SUR_BOIS) -> TextureRect:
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
	return _charger(DOSSIER_ICONES + nom + ".svg")


## Le buste détouré d'un personnage (images/interface/taverne/bustes/<nom>.png), ou null.
static func texture_buste(nom: String) -> Texture2D:
	return _charger(DOSSIER_BUSTES + nom + ".png")


## Le buste de l'aubergiste selon son humeur (moqueur, hilare, inquiet, accueillant) ;
## sans cette image, celui du marchand.
static func texture_aubergiste(humeur: String = "moqueur") -> Texture2D:
	var t: Texture2D = _charger(DOSSIER_AUBERGISTE + humeur + ".png")
	if t == null:
		t = _charger(DOSSIER_AUBERGISTE + "moqueur.png")
	return t if t else texture_buste("marchand")


## Le héros en pied de sa classe (« classes-guerrier » ou « guerrier »), ou null.
static func texture_classe(classe: String) -> Texture2D:
	var nom := classe.trim_prefix("classes-").get_slice("-", 0)
	return _charger(DOSSIER_CLASSES + nom + ".png")


## L'image peinte d'un objet du sac (« epee_longue »…), ou null.
static func texture_objet(nom: String) -> Texture2D:
	return _charger(DOSSIER_OBJETS + nom + ".png")


## Un buste sur le dégradé de sa classe, dans un cadre arrondi. Sans buste, le portrait
## rond des pions de combat (« portrait_secours ») le remplace.
static func buste(nom: String, couleurs: Array, taille: Vector2, portrait_secours: String = "") -> Control:
	var fond_buste := Panel.new()
	fond_buste.custom_minimum_size = taille
	fond_buste.add_theme_stylebox_override("panel", cadre(couleurs[1], CONTOUR, 8, 3, 0.0))
	fond_buste.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	fond_buste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var degrade := degrade_rond(couleurs[0], couleurs[1])
	degrade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond_buste.add_child(degrade)
	var texture := texture_buste(nom)
	if texture:
		var image := TextureRect.new()
		image.texture = texture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.set_anchors_preset(Control.PRESET_FULL_RECT)
		image.offset_top = 6
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Dans un cadre plus large que le buste, on le montre en entier plutôt que de couper la tête.
		var ajuster := func() -> void:
			var large := image.size.x / maxf(image.size.y, 1.0) > float(texture.get_width()) / texture.get_height()
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if large else TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.resized.connect(ajuster)
		fond_buste.add_child(image)
	elif not portrait_secours.is_empty():
		var p := portrait(portrait_secours, minf(taille.x, taille.y) * 0.85, CHOISI)
		var centre := CenterContainer.new()
		centre.set_anchors_preset(Control.PRESET_FULL_RECT)
		centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		centre.add_child(p)
		fond_buste.add_child(centre)
	# Le bord par-dessus l'image.
	var bord := Panel.new()
	bord.add_theme_stylebox_override("panel", cadre(Color.TRANSPARENT, CONTOUR, 8, 3, 0.0))
	bord.set_anchors_preset(Control.PRESET_FULL_RECT)
	bord.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fond_buste.add_child(bord)
	return fond_buste


## Un portrait rond (images/combat/pions/<nom>.png), avec un anneau.
static func portrait(nom_image: String, diametre: float, anneau: Color = CHOISI) -> Control:
	return medaillon(_charger("res://images/combat/pions/%s.png" % nom_image), diametre, anneau)


## Un médaillon : une image dans un rond, avec un anneau (portrait d'un héros).
static func medaillon(texture: Texture2D, diametre: float, anneau: Color = CHOISI) -> Control:
	var boite_portrait := Control.new()
	boite_portrait.custom_minimum_size = Vector2(diametre, diametre)
	boite_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var epaisseur := maxi(2, int(diametre / 40.0))
	var rond := Panel.new()
	rond.add_theme_stylebox_override("panel", cadre(BOIS, anneau, int(diametre / 2.0), epaisseur, 0.0))
	rond.set_anchors_preset(Control.PRESET_FULL_RECT)
	rond.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	rond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boite_portrait.add_child(rond)
	if texture:
		var image := TextureRect.new()
		image.texture = texture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.set_anchors_preset(Control.PRESET_FULL_RECT)
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rond.add_child(image)
	var bord := Panel.new()
	bord.add_theme_stylebox_override("panel", cadre(Color.TRANSPARENT, anneau, int(diametre / 2.0), epaisseur, 0.0))
	bord.set_anchors_preset(Control.PRESET_FULL_RECT)
	bord.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boite_portrait.add_child(bord)
	return boite_portrait


# --- Mise en page -----------------------------------------------------------------------------

## La table en bois, plein écran.
static func fond(image: String = IMAGE_TABLE, voile: bool = true) -> Control:
	var texture: Texture2D = _charger(image)
	if texture == null:
		var f := ColorRect.new()
		f.color = BOIS
		f.set_anchors_preset(Control.PRESET_FULL_RECT)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return f
	var r := TextureRect.new()
	r.texture = texture
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not voile:
		return r
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(VOILE_DE_LA_TABLE.map(func(v: Array) -> float: return v[0]))
	g.colors = PackedColorArray(VOILE_DE_LA_TABLE.map(func(v: Array) -> Color: return Color("1d0d06", v[1])))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	t.width = 4
	t.height = 256
	var voile_rect := TextureRect.new()
	voile_rect.texture = t
	voile_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	voile_rect.stretch_mode = TextureRect.STRETCH_SCALE
	voile_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(voile_rect)
	return r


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


## Un trait pointillé (séparateur sur papier).
static func pointilles(couleur: Color = TEXTE_DOUX) -> Control:
	var support := Control.new()
	support.custom_minimum_size.y = 4
	support.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	support.mouse_filter = Control.MOUSE_FILTER_IGNORE
	support.draw.connect(func() -> void:
		var x := 0.0
		while x < support.size.x:
			support.draw_line(Vector2(x, 2), Vector2(minf(x + 6.0, support.size.x), 2), Color(couleur, 0.7), 2.0)
			x += 10.0)
	return support
