class_name CameraCarte
extends Camera2D
## Caméra de la carte.
##   - Déplacement : flèches, ou les touches choisies par le joueur (ReglagesJoueur ; ZQSD au départ).
##   - Glisser avec le clic droit ou le clic molette pour déplacer la carte.
##   - Molette : zoomer vers la souris.

@export var vitesse: float = 900.0
@export var zoom_min: float = 0.35
@export var zoom_max: float = 2.0

var _limites: Rect2 = Rect2()
var _en_glissement: bool = false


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
		# On divise par le zoom pour garder la même vitesse à l'écran.
		position += direction.normalized() * vitesse * float(ReglagesJoueur.valeur("vitesse_carte")) * delta / zoom.x
		_garder_dans_limites()


func _enfoncee(action: String) -> bool:
	return Input.is_physical_key_pressed(ReglagesJoueur.touche(action) as Key)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var bouton := event as InputEventMouseButton
		if bouton.button_index == MOUSE_BUTTON_WHEEL_UP and bouton.pressed:
			_zoomer_vers(float(ReglagesJoueur.valeur("zoom_molette")), bouton.position)
		elif bouton.button_index == MOUSE_BUTTON_WHEEL_DOWN and bouton.pressed:
			_zoomer_vers(1.0 / float(ReglagesJoueur.valeur("zoom_molette")), bouton.position)
		elif bouton.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			_en_glissement = bouton.pressed
	elif event is InputEventMouseMotion and _en_glissement:
		position -= (event as InputEventMouseMotion).relative / zoom.x
		_garder_dans_limites()


## Zoome en gardant le point sous la souris au même endroit de l'écran.
func _zoomer_vers(facteur: float, position_ecran: Vector2) -> void:
	var avant := get_global_mouse_position()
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
