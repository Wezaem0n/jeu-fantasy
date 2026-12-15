class_name TasMin
extends RefCounted
## Un petit tas binaire de cases (le plus bas d'abord, puis l'ordre d'entrée) : les
## tracés de la carte (rivières, routes) ne dépendent que de la seed.

var cles: Array[Vector2] = []
var valeurs: Array[Vector2i] = []

func vide() -> bool:
	return cles.is_empty()

func _avant(a: int, b: int) -> bool:
	return cles[a].x < cles[b].x or (cles[a].x == cles[b].x and cles[a].y < cles[b].y)

func _echanger(a: int, b: int) -> void:
	var k := cles[a]
	cles[a] = cles[b]
	cles[b] = k
	var v := valeurs[a]
	valeurs[a] = valeurs[b]
	valeurs[b] = v

func pousser(priorite: float, ordre: int, valeur: Vector2i) -> void:
	cles.append(Vector2(priorite, ordre))
	valeurs.append(valeur)
	var i := cles.size() - 1
	while i > 0:
		var parent := (i - 1) / 2
		if not _avant(i, parent):
			break
		_echanger(i, parent)
		i = parent

func retirer() -> Vector2i:
	var resultat := valeurs[0]
	var dernier := cles.size() - 1
	_echanger(0, dernier)
	cles.resize(dernier)
	valeurs.resize(dernier)
	var i := 0
	while true:
		var g := 2 * i + 1
		var d := g + 1
		var plus_petit := i
		if g < cles.size() and _avant(g, plus_petit):
			plus_petit = g
		if d < cles.size() and _avant(d, plus_petit):
			plus_petit = d
		if plus_petit == i:
			break
		_echanger(i, plus_petit)
		i = plus_petit
	return resultat
