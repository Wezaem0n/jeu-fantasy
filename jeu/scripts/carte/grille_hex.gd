class_name GrilleHex
extends RefCounted
## Les calculs de la grille hexagonale (« hex » = hexagone), rangés à un seul endroit.
##
## Les hexagones ont une pointe en haut. Chaque case a une adresse Vector2i(colonne, ligne).
## Une ligne sur deux est décalée d'un demi-hexagone vers la droite : c'est ce
## qui permet aux hexagones de s'emboîter.
##
## Pour les calculs de voisins et de distance, on passe par des coordonnées
## « axiales » (q, r), plus pratiques. Référence très claire (en anglais) :
## https://www.redblobgames.com/grids/hexagons/

## Distance entre le centre d'un hexagone et l'une de ses pointes, en pixels.
const TAILLE := 36.0
const RACINE_3 := 1.7320508

## Les 6 directions autour d'une case, en coordonnées axiales.
const DIRECTIONS_AXIALES: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]


## Largeur d'un hexagone en pixels.
static func largeur_case() -> float:
	return RACINE_3 * TAILLE


## Écart vertical entre deux lignes d'hexagones.
static func ecart_vertical() -> float:
	return 1.5 * TAILLE


## Centre de la case, en pixels.
static func case_vers_pixel(case_carte: Vector2i) -> Vector2:
	var decalage := 0.5 if (case_carte.y & 1) == 1 else 0.0
	return Vector2(
		largeur_case() * (case_carte.x + decalage),
		ecart_vertical() * case_carte.y
	)


## Case qui contient un point en pixels (par exemple la position de la souris).
static func pixel_vers_case(point: Vector2) -> Vector2i:
	var q := (RACINE_3 / 3.0 * point.x - point.y / 3.0) / TAILLE
	var r := (2.0 / 3.0 * point.y) / TAILLE
	return axial_vers_case(arrondir_axial(q, r))


static func case_vers_axial(case_carte: Vector2i) -> Vector2i:
	var q := case_carte.x - (case_carte.y - (case_carte.y & 1)) / 2
	return Vector2i(q, case_carte.y)


static func axial_vers_case(axial: Vector2i) -> Vector2i:
	var colonne := axial.x + (axial.y - (axial.y & 1)) / 2
	return Vector2i(colonne, axial.y)


## Arrondit des coordonnées axiales à virgule vers l'hexagone le plus proche.
static func arrondir_axial(q: float, r: float) -> Vector2i:
	var s := -q - r
	var rq := roundf(q)
	var rr := roundf(r)
	var rs := roundf(s)
	var dq := absf(rq - q)
	var dr := absf(rr - r)
	var ds := absf(rs - s)
	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs
	return Vector2i(int(rq), int(rr))


## Les 6 cases qui touchent celle-ci (certaines peuvent être hors de la carte).
static func voisins(case_carte: Vector2i) -> Array[Vector2i]:
	var axial := case_vers_axial(case_carte)
	var resultat: Array[Vector2i] = []
	for direction in DIRECTIONS_AXIALES:
		resultat.append(axial_vers_case(axial + direction))
	return resultat


## Nombre de pas entre deux cases, sans tenir compte du terrain.
static func distance(a: Vector2i, b: Vector2i) -> int:
	var aa := case_vers_axial(a)
	var bb := case_vers_axial(b)
	var dq := aa.x - bb.x
	var dr := aa.y - bb.y
	return (absi(dq) + absi(dr) + absi(dq + dr)) / 2


## Les 6 pointes d'un hexagone centré sur « centre ».
static func coins(centre: Vector2, taille: float = TAILLE) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 6:
		var angle := deg_to_rad(60.0 * i - 30.0)
		points.append(centre + Vector2(cos(angle), sin(angle)) * taille)
	return points
