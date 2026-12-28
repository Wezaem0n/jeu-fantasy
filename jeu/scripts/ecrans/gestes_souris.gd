class_name GestesSouris
extends RefCounted
## Molette, pavé tactile et pincement, pour la carte du monde et le champ de bataille.
##
## Une molette zoome. Sur un pavé tactile, deux doigts déplacent la vue et pincer zoome.
## Windows envoie les deux gestes comme des tours de molette : un pavé se reconnaît à ses
## fractions de cran et à ses mouvements de côté. Le joueur peut aussi choisir lui-même
## (ReglagesJoueur, « molette » : auto, zoom ou deplace).

## Pixels d'écran pour un cran de molette.
const PIXELS_PAR_CRAN := 100.0
## Un pavé reconnu le reste ce temps-là (ms) : la fin d'un geste peut tomber sur un cran entier.
const MEMOIRE_DU_PAVE := 4000
const MOLETTES := {MOUSE_BUTTON_WHEEL_UP: Vector2.UP, MOUSE_BUTTON_WHEEL_DOWN: Vector2.DOWN,
	MOUSE_BUTTON_WHEEL_LEFT: Vector2.LEFT, MOUSE_BUTTON_WHEEL_RIGHT: Vector2.RIGHT}

static var _pave_vu: int = -MEMOIRE_DU_PAVE


## Ce que veut ce geste : {deplacement: Vector2 (pixels d'écran), zoom: facteur}, ou {} si ce
## n'en est pas un. « cran » : le zoom d'un cran de molette.
static func lire(event: InputEvent, cran: float) -> Dictionary:
	if event is InputEventMagnifyGesture:
		return {"deplacement": Vector2.ZERO, "zoom": (event as InputEventMagnifyGesture).factor}
	if event is InputEventPanGesture:
		return {"deplacement": (event as InputEventPanGesture).delta * PIXELS_PAR_CRAN * 0.3, "zoom": 1.0}
	var bouton := event as InputEventMouseButton
	if bouton == null or not bouton.pressed or not MOLETTES.has(bouton.button_index):
		return {}
	var sens: Vector2 = MOLETTES[bouton.button_index]
	var force := bouton.factor if bouton.factor > 0.0 else 1.0
	if sens.x != 0.0 or absf(force - roundf(force)) > 0.01:
		_pave_vu = Time.get_ticks_msec()
	var mode := str(ReglagesJoueur.valeur("molette"))
	var deplace := sens.x != 0.0 or mode == "deplace" or (mode == "auto" and Time.get_ticks_msec() - _pave_vu < MEMOIRE_DU_PAVE)
	# Pincer arrive comme « Ctrl + molette ».
	if bouton.ctrl_pressed and sens.x == 0.0:
		deplace = false
	if deplace:
		return {"deplacement": sens * force * PIXELS_PAR_CRAN, "zoom": 1.0}
	return {"deplacement": Vector2.ZERO, "zoom": pow(cran, -sens.y * force)}


## Oublie le pavé reconnu (tests).
static func oublier() -> void:
	_pave_vu = -MEMOIRE_DU_PAVE
