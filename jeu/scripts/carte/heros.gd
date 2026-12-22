class_name Heros
extends Node2D
## Le héros : un pion qu'on sélectionne puis qu'on déplace case par case.
##
## Il dispose de points de mouvement à chaque tour. Entrer sur une case coûte
## le « coût de déplacement » de son terrain (voir la fiche du biome).

signal deplacement_termine

@export var nom_affiche: String = "Héros"
@export var points_mouvement_max: int = 6
## Façon de se déplacer : "marche", "vol", "nage" ou "creusement".
@export var mode_deplacement: String = "marche"
@export var couleur: Color = Color(0.85, 0.15, 0.2)
## Temps pour passer d'une case à la suivante, en secondes.
@export var duree_par_case: float = 0.15

## Le portrait du pion ; sans image, un rond avec l'initiale.
var portrait: Texture2D:
	set(valeur):
		portrait = valeur
		queue_redraw()

## Dans une ville ou un repaire, le pion se range à côté du dessin au lieu de le cacher.
var dans_un_lieu: bool = false:
	set(valeur):
		dans_un_lieu = valeur
		queue_redraw()

var case_actuelle: Vector2i = Vector2i.ZERO
var points_mouvement: int = 0
var en_mouvement: bool = false
var selectionne: bool = false:
	set(valeur):
		selectionne = valeur
		queue_redraw()


func _ready() -> void:
	points_mouvement = points_mouvement_max


func placer(case_carte: Vector2i) -> void:
	case_actuelle = case_carte
	position = GrilleHex.case_vers_pixel(case_carte)


func nouveau_tour() -> void:
	points_mouvement = points_mouvement_max


## Avance le long du chemin, une case après l'autre, en payant chaque case.
func suivre_chemin(chemin: Array[Vector2i], carte: Carte) -> void:
	if chemin.is_empty() or en_mouvement:
		return
	en_mouvement = true
	var animation := create_tween()
	for case_carte in chemin:
		animation.tween_property(self, "position", GrilleHex.case_vers_pixel(case_carte), duree_par_case)
		animation.tween_callback(_arriver_sur.bind(case_carte, carte.cout_pour_entrer(case_carte, mode_deplacement)))
	await animation.finished
	en_mouvement = false
	deplacement_termine.emit()


func _arriver_sur(case_carte: Vector2i, cout: int) -> void:
	case_actuelle = case_carte
	points_mouvement -= cout


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	var t := GrilleHex.TAILLE
	if selectionne:
		draw_arc(Vector2.ZERO, t * 0.62, 0, TAU, 32, Color(1, 0.9, 0.3), 3.0)
	if portrait:
		CalquePartie.dessiner_pion(self, Vector2(-t * 0.5, t * 0.55) if dans_un_lieu else Vector2.ZERO, t * (0.95 if dans_un_lieu else 1.25), "heros", portrait, nom_affiche)
		return
	draw_circle(Vector2(0, t * 0.12), t * 0.42, Color(0, 0, 0, 0.3)) # ombre
	draw_circle(Vector2.ZERO, t * 0.42, couleur)
	draw_arc(Vector2.ZERO, t * 0.42, 0, TAU, 32, Color.WHITE, 2.0)
	var police := ThemeDB.fallback_font
	var lettre := nom_affiche.substr(0, 1)
	draw_string(police, Vector2(-t * 0.42, t * 0.15), lettre, HORIZONTAL_ALIGNMENT_CENTER, t * 0.84, 20, Color.WHITE)
