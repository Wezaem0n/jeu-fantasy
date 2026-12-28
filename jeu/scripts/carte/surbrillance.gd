class_name Surbrillance
extends Node2D
## Dessine par-dessus la carte : la case sous la souris, les cases atteignables
## par le héros et le chemin prévu. On le sépare de la carte pour ne redessiner
## que ces quelques éléments quand la souris bouge.

var case_survolee: Vector2i = Vector2i(-1, -1)
## Résultat de Carte.cases_atteignables (vide si aucun héros sélectionné).
var atteignables: Dictionary = {}
var chemin: Array[Vector2i] = []
var points_restants: int = 0
## Un chemin plus long qu'une action : d'où il part et ce qu'on écrit à l'arrivée (« 3 actions »).
var depart_du_chemin: Variant = null
var texte_arrivee: String = ""


func _draw() -> void:
	var police := ThemeDB.fallback_font

	for case_carte: Vector2i in atteignables:
		var centre := GrilleHex.case_vers_pixel(case_carte)
		draw_colored_polygon(GrilleHex.coins(centre), Color(0.9, 0.96, 1.0, 0.1))
		# Un trait seulement au bord de la zone.
		var coins := GrilleHex.coins(centre)
		for i in 6:
			var a := coins[i]
			var b := coins[(i + 1) % 6]
			var voisine := GrilleHex.pixel_vers_case(centre + ((a + b) / 2.0 - centre) * 2.0)
			if not atteignables.has(voisine):
				draw_line(a, b, Color(0.95, 0.98, 1.0, 0.85), 2.0, true)

	if not chemin.is_empty():
		var precedent: Vector2 = GrilleHex.case_vers_pixel(chemin[0])
		var depart: Variant = atteignables.get(chemin[0], {}).get("depuis", depart_du_chemin)
		if depart != null:
			precedent = GrilleHex.case_vers_pixel(depart)
		for case_carte in chemin:
			var p := GrilleHex.case_vers_pixel(case_carte)
			draw_line(precedent, p, Color(1, 0.9, 0.3), 4.0)
			precedent = p
		for case_carte in chemin:
			draw_circle(GrilleHex.case_vers_pixel(case_carte), 5.0, Color(1, 0.9, 0.3))
		# Le coût total, écrit sur la case d'arrivée.
		var arrivee := chemin.back() as Vector2i
		var texte := texte_arrivee if not texte_arrivee.is_empty() else str(atteignables.get(arrivee, {}).get("cout", ""))
		var position_texte := GrilleHex.case_vers_pixel(arrivee) + Vector2(-8, -12)
		draw_string_outline(police, position_texte, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color.BLACK)
		draw_string(police, position_texte, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.9, 0.3))

	if case_survolee.x >= 0:
		var points := GrilleHex.coins(GrilleHex.case_vers_pixel(case_survolee))
		points.append(points[0])
		draw_polyline(points, Color.WHITE, 2.5)
