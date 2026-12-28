class_name CameraCarte
extends Camera2D
## Caméra de la carte.
##   - Glisser avec le clic gauche (ou droit, ou molette) pour déplacer la carte.
##   - Deux doigts sur un pavé tactile : déplacer ; pincer ou molette : zoomer (GestesSouris).
##   - La souris au bord de l'écran fait défiler la carte (paramètre du joueur).
##   - Au clavier : flèches, ou les touches choisies par le joueur (ReglagesJoueur ; ZQSD au départ).

## Le joueur vient de déplacer la vue lui-même.
signal deplacee_par_le_joueur

@export var vitesse: float = 900.0
@export var zoom_min: float = 0.35
@export var zoom_max: float = 2.0

var _limites: Rect2 = Rect2()
var _en_glissement: bool = false
## En dessous, un clic gauche qui tremble reste un clic (pixels).
const SEUIL_DE_GLISSEMENT := 10.0
## Largeur de la bande qui fait défiler au bord de l'écran (pixels), et sa vitesse.
const BORD := 6.0
const VITESSE_AU_BORD := 0.8
## Vrai si le clic gauche en cours, ou qui vient de finir, a déplacé la carte : ce n'était pas
## un clic sur une case.
var a_glisse: bool = false
## Faux quand un dialogue est ouvert : le bord de l'écran ne fait plus défiler.
var defile_au_bord: bool = true
var _appui_gauche: bool = false
var _chemin_du_glissement: Vector2 = Vector2.ZERO
## Vrai quand la souris a bougé dans la fenêtre et n'en est pas sortie.
var _souris_dans_la_fenetre: bool = false


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_souris_dans_la_fenetre = true


func _notification(quoi: int) -> void:
	if quoi in [NOTIFICATION_WM_MOUSE_EXIT, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_souris_dans_la_fenetre = false


## Empêche la caméra de partir loin de la carte.
func definir_limites(rect: Rect2) -> void:
	_limites = rect
	_garder_dans_limites()


func centrer_sur(point: Vector2) -> void:
	position = point
	_garder_dans_limites()


func _process(delta: float) -> void:
	# Une Camera2D recale la vue à chaque image, même immobile : Godot croit alors que
	# l'image a changé et redessine toute la carte sans arrêt. Sans lissage, ce travail ne
	# sert à rien : la vue se recale déjà quand la position ou le zoom change. Fait ici et
	# pas dans _ready, car make_current() le remet en marche.
	set_process_internal(false)
	var direction := Vector2.ZERO
	# « physical » = la position de la touche sur le clavier : la touche W d'un
	# clavier anglais est la touche Z d'un clavier français. Ça marche donc pour les deux.
	if _enfoncee("haut") or Input.is_key_pressed(KEY_UP):
		direction.y -= 1
	if _enfoncee("bas") or Input.is_key_pressed(KEY_DOWN):
		direction.y += 1
	if _enfoncee("gauche") or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1
	if _enfoncee("droite") or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1
	if direction != Vector2.ZERO:
		_bouger(direction.normalized() * vitesse * float(ReglagesJoueur.valeur("vitesse_carte")) * delta)
		return
	var bord := _sens_du_bord()
	if bord != Vector2.ZERO:
		_bouger(bord.normalized() * vitesse * VITESSE_AU_BORD * float(ReglagesJoueur.valeur("vitesse_carte")) * delta)


## Le sens du défilement quand la souris touche un bord de l'écran, sinon zéro.
func _sens_du_bord() -> Vector2:
	if not defile_au_bord or not _souris_dans_la_fenetre or _appui_gauche or _en_glissement \
			or not bool(ReglagesJoueur.valeur("defilement_au_bord")):
		return Vector2.ZERO
	return sens_du_bord(get_viewport().get_mouse_position(), get_viewport_rect().size)


static func sens_du_bord(souris: Vector2, ecran: Vector2) -> Vector2:
	if not Rect2(Vector2.ZERO, ecran).grow(1.0).has_point(souris):
		return Vector2.ZERO
	return Vector2(float(souris.x >= ecran.x - BORD) - float(souris.x <= BORD),
		float(souris.y >= ecran.y - BORD) - float(souris.y <= BORD))


## Déplace la vue de « pixels » d'écran, à la demande du joueur.
func _bouger(pixels: Vector2) -> void:
	# On divise par le zoom pour garder la même vitesse à l'écran.
	position += pixels / zoom.x
	_garder_dans_limites()
	deplacee_par_le_joueur.emit()


func _enfoncee(action: String) -> bool:
	return Input.is_physical_key_pressed(ReglagesJoueur.touche(action) as Key)


func _unhandled_input(event: InputEvent) -> void:
	var geste := GestesSouris.lire(event, float(ReglagesJoueur.valeur("zoom_molette")))
	if not geste.is_empty():
		if geste["deplacement"] != Vector2.ZERO:
			_bouger(geste["deplacement"])
		elif geste["zoom"] != 1.0:
			_zoomer_vers(geste["zoom"], get_viewport().get_mouse_position())
		return
	if event is InputEventMouseButton:
		var bouton := event as InputEventMouseButton
		if bouton.button_index == MOUSE_BUTTON_LEFT:
			_appui_gauche = bouton.pressed
			if bouton.pressed:
				a_glisse = false
				_chemin_du_glissement = Vector2.ZERO
		elif bouton.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			_en_glissement = bouton.pressed
	elif event is InputEventMouseMotion:
		var souris := event as InputEventMouseMotion
		if _appui_gauche and not (souris.button_mask & MOUSE_BUTTON_MASK_LEFT):
			# Relâché au-dessus d'un bouton : la carte ne l'a pas su.
			_appui_gauche = false
		if _appui_gauche and not a_glisse:
			_chemin_du_glissement += souris.relative
			if _chemin_du_glissement.length() >= SEUIL_DE_GLISSEMENT:
				a_glisse = true
				_bouger(-_chemin_du_glissement)
		elif _en_glissement or _appui_gauche:
			_bouger(-souris.relative)


## Zoome depuis un bouton : le milieu de l'écran ne bouge pas.
func zoomer(facteur: float) -> void:
	_zoomer_vers(facteur, get_viewport_rect().size / 2.0)


## Zoome en gardant le point sous la souris au même endroit de l'écran.
func _zoomer_vers(facteur: float, position_ecran: Vector2) -> void:
	var avant := position + (position_ecran - get_viewport_rect().size / 2.0) / zoom.x
	var nouveau := clampf(zoom.x * facteur, zoom_min, zoom_max)
	zoom = Vector2(nouveau, nouveau)
	# Le point sous la souris a bougé avec le zoom : on recale la caméra.
	var taille_ecran := get_viewport_rect().size
	var apres := position + (position_ecran - taille_ecran / 2.0) / zoom.x
	position += avant - apres
	_garder_dans_limites()


func _garder_dans_limites() -> void:
	if _limites.size == Vector2.ZERO:
		return
	position = position.clamp(_limites.position, _limites.end)
