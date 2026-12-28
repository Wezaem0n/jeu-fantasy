class_name Heros
extends Node2D
## Le héros : un pion qu'on sélectionne puis qu'on déplace case par case.
##
## Il dispose de points de mouvement à chaque tour. Entrer sur une case coûte
## le « coût de déplacement » de son terrain (voir la fiche du biome).

signal deplacement_termine
## Le personnage 3D vient d'avancer pendant sa marche (la caméra le suit).
signal a_avance
## Le personnage 3D a fini sa marche : il est sur sa dernière case.
signal est_arrive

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

## La planche du personnage 3D ; sans elle, le pion rond.
var planche: Texture2D:
	set(valeur):
		planche = valeur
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


## Marche du personnage 3D : les points qui restent à atteindre, le temps écoulé, la direction.
## La vitesse est celle du mouvement filmé : une case prend à peu près deux pas.
const VITESSE_DE_MARCHE := 94.0
const HAUTEUR_EN_CASES := 1.6
var _points: PackedVector2Array = []
var _temps: float = 0.0
var _ligne: int = Personnage3D.SUD


func _ready() -> void:
	set_process(false)
	points_mouvement = points_mouvement_max


func placer(case_carte: Vector2i) -> void:
	# Rafraîchir l'écran pendant la marche ne la coupe pas.
	if est_en_marche() and case_carte == case_actuelle:
		return
	_arreter()
	case_actuelle = case_carte
	position = GrilleHex.case_vers_pixel(case_carte)


func nouveau_tour() -> void:
	points_mouvement = points_mouvement_max


func est_en_marche() -> bool:
	return not _points.is_empty()


## Montre le trajet déjà fait dans la partie : du point de départ (sauf s'il marche encore)
## jusqu'à la dernière case. Seulement de l'affichage.
func montrer_la_marche(depart: Vector2, cases: Array[Vector2i]) -> void:
	if planche == null or cases.is_empty() or ThemeJeu.animations_reduites:
		return
	if not est_en_marche():
		position = depart
		_temps = 0.0
	for c in cases:
		_points.append(GrilleHex.case_vers_pixel(c))
	case_actuelle = cases[-1]
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if not est_en_marche():
		_respirer(delta)
		return
	var reste := VITESSE_DE_MARCHE * delta
	_temps += Personnage3D.temps_de_marche(planche, reste, GrilleHex.TAILLE * HAUTEUR_EN_CASES)
	while reste > 0.0 and est_en_marche():
		var vers := _points[0] - position
		if not vers.is_zero_approx():
			_ligne = Personnage3D.direction(vers)
		if vers.length() > reste:
			position += vers.normalized() * reste
			break
		reste -= vers.length()
		position = _points[0]
		_points.remove_at(0)
	var arrive := not est_en_marche()
	if arrive:
		_arreter()
	queue_redraw()
	a_avance.emit()
	if arrive:
		est_arrive.emit()


func _arreter() -> void:
	_points.clear()
	_temps = 0.0
	set_process(planche != null and not ThemeJeu.animations_reduites)
	queue_redraw()


## Au repos, il respire : on ne redessine que lorsque l'image change (5 fois par seconde).
func _respirer(delta: float) -> void:
	var avant := Personnage3D.image_a("repos", _temps)
	_temps += delta
	if Personnage3D.image_a("repos", _temps) != avant:
		queue_redraw()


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
	if planche:
		var pieds := Vector2(-t * 0.55, t * 0.75) if dans_un_lieu and not est_en_marche() else Vector2(0, t * 0.3)
		Personnage3D.dessiner_socle(self, pieds, t * 0.36, Color(0.45, 0.68, 0.95))
		Personnage3D.dessiner(self, planche, pieds, t * HAUTEUR_EN_CASES, Personnage3D.image_a("marche" if est_en_marche() else "repos", _temps), _ligne)
		return
	if portrait:
		CalquePartie.dessiner_pion(self, Vector2(-t * 0.5, t * 0.55) if dans_un_lieu else Vector2.ZERO, t * (0.95 if dans_un_lieu else 1.25), "heros", portrait, nom_affiche)
		return
	draw_circle(Vector2(0, t * 0.12), t * 0.42, Color(0, 0, 0, 0.3)) # ombre
	draw_circle(Vector2.ZERO, t * 0.42, couleur)
	draw_arc(Vector2.ZERO, t * 0.42, 0, TAU, 32, Color.WHITE, 2.0)
	var police := ThemeDB.fallback_font
	var lettre := nom_affiche.substr(0, 1)
	draw_string(police, Vector2(-t * 0.42, t * 0.15), lettre, HORIZONTAL_ALIGNMENT_CENTER, t * 0.84, 20, Color.WHITE)
