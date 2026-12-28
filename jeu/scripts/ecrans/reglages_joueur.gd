class_name ReglagesJoueur
extends RefCounted
## Les paramètres du joueur (affichage, son, carte, touches, conseils) et les conseils déjà lus.
## Ils suivent le joueur, pas la partie : ils sont dans user://reglages.cfg, jamais dans une
## sauvegarde, et ne changent aucune règle. À ne pas confondre avec Reglages (les chiffres
## des règles, donnees/reglages/).
##
## Tant que charger() n'a pas été appelé (tests, scènes d'essai), rien n'est écrit sur le disque.

const FICHIER := "user://reglages.cfg"
const DEFAUTS := {
	"plein_ecran": false,
	"synchro_verticale": true,
	"images_par_seconde": 0,
	"animations_reduites": false,
	"volume_musique": 0.5,
	"volume_bruitages": 0.7,
	"vitesse_carte": 1.0,
	"zoom_molette": 1.12,
	"molette": "auto",
	"defilement_au_bord": true,
	"vitesse_combat": 1.0,
	"confirmer_fin_journee": true,
	"conseils": true,
}
## Les touches qu'on peut changer : nom montré et touche de départ. Ce sont des places sur le
## clavier (touches « physiques ») : W est la touche Z d'un clavier français.
const TOUCHES := {
	"haut": ["Carte vers le haut", KEY_W],
	"bas": ["Carte vers le bas", KEY_S],
	"gauche": ["Carte vers la gauche", KEY_A],
	"droite": ["Carte vers la droite", KEY_D],
	"recentrer": ["Revenir sur le groupe", KEY_SPACE],
	"ville": ["Ouvrir la ville", KEY_V],
	"carte": ["Ouvrir la carte", KEY_C],
	"groupe": ["Ouvrir le groupe", KEY_G],
	"sac": ["Ouvrir le sac", KEY_I],
	"journal": ["Ouvrir le journal", KEY_J],
}
## Ces touches ont déjà un rôle fixe : on ne peut pas les donner à une action.
const TOUCHES_FIXES := [KEY_ESCAPE, KEY_F11, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]

static var _valeurs: Dictionary = {}
static var _touches: Dictionary = {}
## Conseils et visites déjà lus : id -> true.
static var _lus: Dictionary = {}
static var _fichier := ""


## Lit le fichier du joueur (absent : valeurs de départ) et applique les paramètres.
static func charger(chemin: String = FICHIER) -> void:
	oublier()
	_fichier = chemin
	var f := ConfigFile.new()
	if f.load(chemin) == OK:
		for cle: String in DEFAUTS:
			var lu: Variant = f.get_value("parametres", cle, DEFAUTS[cle])
			if typeof(lu) == typeof(DEFAUTS[cle]):
				_valeurs[cle] = lu
		for action: String in TOUCHES:
			var touche: Variant = f.get_value("touches", action, TOUCHES[action][1])
			if touche is int and int(touche) > 0:
				_touches[action] = int(touche)
		var lus: Variant = f.get_value("conseils", "lus", [])
		if lus is Array:
			for id: Variant in lus:
				_lus[str(id)] = true
	appliquer()


## Tout revient aux valeurs de départ, en mémoire seulement (aussi pour les tests).
static func oublier() -> void:
	_valeurs = {}
	_touches = {}
	_lus = {}
	_fichier = ""


static func valeur(cle: String) -> Variant:
	return _valeurs.get(cle, DEFAUTS[cle])


static func regler(cle: String, nouvelle: Variant) -> void:
	_valeurs[cle] = nouvelle
	appliquer()
	_enregistrer()


## Les valeurs et les touches de départ ; les conseils lus restent lus.
static func reinitialiser() -> void:
	_valeurs = {}
	_touches = {}
	appliquer()
	_enregistrer()


## Applique ce qui touche la fenêtre, le thème et le son. Le reste est lu au moment de servir.
static func appliquer() -> void:
	ThemeJeu.animations_reduites = bool(valeur("animations_reduites"))
	Sons.regler_volumes(float(valeur("volume_musique")), float(valeur("volume_bruitages")))
	# Sans fichier (tests) ou sans écran, on ne touche pas à la fenêtre.
	if _fichier.is_empty() or DisplayServer.get_name() == "headless":
		return
	Engine.max_fps = int(valeur("images_par_seconde"))
	var synchro := DisplayServer.VSYNC_ENABLED if bool(valeur("synchro_verticale")) else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != synchro:
		DisplayServer.window_set_vsync_mode(synchro)
	var plein := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if plein != bool(valeur("plein_ecran")):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if plein else DisplayServer.WINDOW_MODE_FULLSCREEN)


# --- Touches ------------------------------------------------------------------------------

static func touche(action: String) -> int:
	return int(_touches.get(action, TOUCHES[action][1]))


## Donne une touche à une action. Si une autre action l'avait, les deux échangent leurs
## touches. Renvoie la raison d'un refus, ou "".
static func changer_touche(action: String, nouvelle: int) -> String:
	if nouvelle <= 0:
		return "Cette touche n'est pas reconnue."
	if nouvelle in TOUCHES_FIXES:
		return "Cette touche a déjà un rôle fixe dans le jeu."
	for autre: String in TOUCHES:
		if autre != action and touche(autre) == nouvelle:
			_touches[autre] = touche(action)
	_touches[action] = nouvelle
	_enregistrer()
	return ""


## L'action de cet appui de touche, ou "".
static func action_de(e: InputEventKey) -> String:
	if e.ctrl_pressed or e.alt_pressed or e.meta_pressed:
		return ""
	for action: String in TOUCHES:
		if e.physical_keycode == touche(action):
			return action
	return ""


## Ce qui est écrit sur la touche, pour le clavier du joueur (« Z » en France pour W).
static func nom_de_touche(code: int) -> String:
	if code == KEY_SPACE:
		return "Espace"
	var lettre := code
	if DisplayServer.get_name() != "headless":
		var lue := DisplayServer.keyboard_get_label_from_physical(code as Key)
		lettre = int(lue) if lue != KEY_NONE else code
	return OS.get_keycode_string(lettre as Key)


# --- Conseils et visites ------------------------------------------------------------------

## Vrai si ce conseil doit encore être montré.
static func a_lire(id: String) -> bool:
	return bool(valeur("conseils")) and not _lus.has(id)


static func marquer_lu(id: String) -> void:
	if not _lus.has(id):
		_lus[id] = true
		_enregistrer()


## Le tutoriel recommence depuis le début (et les conseils se montrent à nouveau).
static func revoir_les_conseils() -> void:
	_lus = {}
	_valeurs["conseils"] = true
	_enregistrer()


static func _enregistrer() -> void:
	if _fichier.is_empty():
		return
	var f := ConfigFile.new()
	for cle: String in DEFAUTS:
		f.set_value("parametres", cle, valeur(cle))
	for action: String in TOUCHES:
		f.set_value("touches", action, touche(action))
	f.set_value("conseils", "lus", _lus.keys())
	var erreur := f.save(_fichier)
	if erreur != OK:
		push_warning("Paramètres non enregistrés (%s) : %s" % [_fichier, error_string(erreur)])
