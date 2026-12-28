class_name EcranParametres
extends Control
## Les paramètres et l'aide, ouverts depuis le menu, la pause ou le combat : trois onglets,
## Paramètres (affichage, son, carte, partie, conseils), Touches (à choisir) et Aide (le livret
## de l'aubergiste). Il ne touche qu'à ReglagesJoueur, jamais à la partie.

signal ferme

const ONGLETS := [["parametres", "Paramètres"], ["touches", "Touches"], ["aide", "Aide"]]
## Chaque paramètre : clé de ReglagesJoueur, nom, explication, choix [texte, valeur].
const PARAMETRES := [
	["Affichage", [
		["plein_ecran", "Affichage", "La touche F11 change aussi à tout moment.", [["Fenêtre", false], ["Plein écran", true]]],
		["images_par_seconde", "Images par seconde", "Moins d'images : l'ordinateur chauffe moins. Plus d'images : la carte glisse mieux.",
			[["30", 30], ["60", 60], ["120", 120], ["Sans limite", 0]]],
		["synchro_verticale", "Synchronisation verticale", "Évite que l'image se coupe en deux quand la carte bouge.", [["Oui", true], ["Non", false]]],
		["animations_reduites", "Animations", "Réduites : les cartes ne se soulèvent plus au passage de la souris.", [["Normales", false], ["Réduites", true]]],
	]],
	["Son", [
		["volume_musique", "Musique", "", [["Coupée", 0.0], ["Douce", 0.25], ["Moyenne", 0.5], ["Forte", 1.0]]],
		["volume_bruitages", "Bruitages", "Les clics, les dés, les coups et les sorts.", [["Coupés", 0.0], ["Doux", 0.35], ["Moyens", 0.7], ["Forts", 1.0]]],
	]],
	["Carte du monde", [
		["vitesse_carte", "Vitesse au clavier", "La vitesse de la carte avec les flèches ou les touches.", [["Lente", 0.6], ["Normale", 1.0], ["Rapide", 1.7]]],
		["defilement_au_bord", "Souris au bord de l'écran", "La carte défile quand la souris touche un bord, comme dans Civilization.", [["Défiler", true], ["Rien", false]]],
		["molette", "Molette ou deux doigts", "Automatique : la molette zoome ; sur un pavé tactile, deux doigts déplacent et pincer zoome.",
			[["Automatique", "auto"], ["Zoomer", "zoom"], ["Déplacer", "deplace"]]],
		["zoom_molette", "Zoom à la molette", "Ce que fait un cran de molette.", [["Doux", 1.06], ["Normal", 1.12], ["Fort", 1.25]]],
	]],
	["Combat", [
		["vitesse_combat", "Rythme des combats", "Le temps laissé pour voir chaque coup. Un clic passe toujours les animations.", [["Posé", 0.7], ["Normal", 1.0], ["Rapide", 1.7]]],
	]],
	["Partie", [
		["confirmer_fin_journee", "Finir la journée", "Demander avant de finir une journée où il reste des actions.", [["Demander", true], ["Ne pas demander", false]]],
		["conseils", "Conseils de l'aubergiste", "Les visites guidées et les bulles d'aide pendant la partie.", [["Montrer", true], ["Cacher", false]]],
	]],
]

var _onglet: String = "parametres"
var _page: int = 0
var _corps: VBoxContainer
var _defilement: ScrollContainer
var _onglets: HBoxContainer
var _pied: HBoxContainer
## L'action dont on attend la nouvelle touche, ou "".
var _attend: String = ""
var _message: String = ""


## « page » : le titre d'une page du livret (onglet Aide), ou "".
func ouvrir(onglet: String = "parametres", page: String = "") -> void:
	_onglet = onglet
	var pages := TextesPriseEnMain.livret()
	for i in pages.size():
		if str((pages[i] as Dictionary).get("titre", "")) == page:
			_page = i
	if _corps == null:
		_construire()
	_rafraichir()


func _ready() -> void:
	if _corps == null:
		ouvrir()


func _construire() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var f := ThemeJeu.feuille_pleine("Paramètres et aide")
	add_child(f["fond"])
	_corps = f["corps"]
	_defilement = _corps.get_parent()
	_pied = f["pied"]
	_onglets = ThemeJeu.ligne(10)
	(f["tete"] as Control).add_child(_onglets)


func _rafraichir() -> void:
	for boite: Container in [_onglets, _corps, _pied]:
		for enfant in boite.get_children():
			boite.remove_child(enfant)
			enfant.queue_free()
	for o: Array in ONGLETS:
		_choix(_onglets, str(o[1]), _onglet == o[0], func() -> void:
			_attend = ""
			_message = ""
			_defilement.scroll_vertical = 0
			_onglet = o[0]
			_rafraichir())
	match _onglet:
		"touches": _onglet_touches()
		"aide": _onglet_aide()
		_: _onglet_parametres()
	var fermer := ThemeJeu.bouton_principal("Fermer", 24)
	fermer.custom_minimum_size.x = 180
	fermer.pressed.connect(func() -> void: ferme.emit())
	_pied.add_child(fermer)


## Un choix parmi plusieurs : rouge s'il est pris, en bois sinon.
func _choix(parent: Control, texte: String, pris: bool, action: Callable) -> Button:
	var b := ThemeJeu.bouton_principal(texte, 20) if pris else ThemeJeu.bouton(texte, 19)
	b.custom_minimum_size = Vector2(120, 48)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## Une ligne de la feuille : le nom et l'explication à gauche, les boutons à droite.
func _ligne(nom: String, explication: String) -> HBoxContainer:
	var l := ThemeJeu.ligne(10)
	var c := ThemeJeu.colonne(0)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.add_child(ThemeJeu.texte(nom, 21, ThemeJeu.TEXTE, true))
	if not explication.is_empty():
		c.add_child(ThemeJeu.paragraphe(explication, 17, ThemeJeu.TEXTE_DOUX))
	l.add_child(c)
	_corps.add_child(l)
	return l


# --- Paramètres ---------------------------------------------------------------------------

func _onglet_parametres() -> void:
	for groupe: Array in PARAMETRES:
		_corps.add_child(ThemeJeu.titre(str(groupe[0]), 30, ThemeJeu.TITRE))
		for p: Array in groupe[1]:
			var cle: String = p[0]
			var l := _ligne(str(p[1]), str(p[2]))
			for c: Array in p[3]:
				_choix(l, str(c[0]), ReglagesJoueur.valeur(cle) == c[1], regler.bind(cle, c[1]))
	var revoir := _ligne("Tutoriel", _message if not _message.is_empty() else "Refaire toutes les visites guidées depuis le début.")
	_choix(revoir, "Revoir le tutoriel", false, func() -> void:
		ReglagesJoueur.revoir_les_conseils()
		_message = "C'est noté : les visites reviennent dès que tu retournes en partie."
		_rafraichir())
	_bouton_reinitialiser()


func regler(cle: String, valeur: Variant) -> void:
	ReglagesJoueur.regler(cle, valeur)
	_rafraichir()


func _bouton_reinitialiser() -> void:
	var b := ThemeJeu.bouton("Tout remettre comme au départ", 19)
	b.pressed.connect(func() -> void:
		ReglagesJoueur.reinitialiser()
		_attend = ""
		_message = ""
		_rafraichir())
	_pied.add_child(b)


# --- Touches ------------------------------------------------------------------------------

func _onglet_touches() -> void:
	_corps.add_child(ThemeJeu.titre("À la souris", 30, ThemeJeu.TITRE))
	for e: Array in TextesPriseEnMain.commandes_souris():
		var fixe := _ligne(str(e[0]), "")
		fixe.add_child(_valeur(str(e[1])))
	_corps.add_child(ThemeJeu.titre("Au clavier", 30, ThemeJeu.TITRE))
	_corps.add_child(ThemeJeu.paragraphe(_message if not _message.is_empty()
		else "Clique sur une touche, puis appuie sur celle que tu veux à la place.", 18,
		ThemeJeu.MAL if not _message.is_empty() else ThemeJeu.TEXTE_DOUX))
	for action: String in ReglagesJoueur.TOUCHES:
		var l := _ligne(str(ReglagesJoueur.TOUCHES[action][0]), "")
		var b := _choix(l, "Appuie sur une touche…" if _attend == action else ReglagesJoueur.nom_de_touche(ReglagesJoueur.touche(action)),
			_attend == action, func() -> void:
				_attend = "" if _attend == action else action
				_message = ""
				_rafraichir())
		b.custom_minimum_size.x = 240
	for e: Array in [["Bouger la carte (toujours)", "Flèches"], ["Fermer, ou menu de pause", "Échap"], ["Plein écran", "F11"]]:
		_ligne(str(e[0]), "").add_child(_valeur(str(e[1])))
	_bouton_reinitialiser()


func _valeur(texte: String) -> Label:
	var l := ThemeJeu.texte(texte, 20, ThemeJeu.TITRE, true)
	l.custom_minimum_size = Vector2(240, 34)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _unhandled_key_input(event: InputEvent) -> void:
	var touche := event as InputEventKey
	if not touche.pressed or touche.keycode == KEY_F11:
		return
	# Rien ne passe à l'écran de dessous.
	get_viewport().set_input_as_handled()
	if touche.echo:
		return
	if not _attend.is_empty():
		if touche.keycode != KEY_ESCAPE:
			_message = ReglagesJoueur.changer_touche(_attend, touche.physical_keycode)
		_attend = ""
		_rafraichir()
	elif touche.keycode == KEY_ESCAPE:
		ferme.emit()


# --- Aide -----------------------------------------------------------------------------------

func _onglet_aide() -> void:
	var pages := TextesPriseEnMain.livret()
	var choix := HFlowContainer.new()
	choix.add_theme_constant_override("h_separation", 10)
	choix.add_theme_constant_override("v_separation", 8)
	_corps.add_child(choix)
	for i in pages.size():
		_choix(choix, str((pages[i] as Dictionary)["titre"]), i == _page, func() -> void:
			_page = i
			_defilement.scroll_vertical = 0
			_rafraichir())
	if pages.is_empty():
		return
	var page: Dictionary = pages[clampi(_page, 0, pages.size() - 1)]
	if not str(page.get("intro", "")).is_empty():
		var intro := ThemeJeu.paragraphe(str(page["intro"]), 24, ThemeJeu.TEXTE)
		intro.add_theme_font_override("font", ThemeJeu.police_manuscrite())
		_corps.add_child(intro)
	for e: Array in page.get("entrees", []):
		var l := ThemeJeu.ligne(18)
		if e.size() > 2:
			var ic := ThemeJeu.jeton_icone(str(e[2]), 50)
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			l.add_child(ic)
		var mot := ThemeJeu.texte(str(e[0]), 21, ThemeJeu.TITRE, true)
		mot.custom_minimum_size.x = 260
		mot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(mot)
		var t := ThemeJeu.paragraphe(TextesPriseEnMain.avec_les_touches(str(e[1])), 20, ThemeJeu.TEXTE)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(t)
		_corps.add_child(l)
