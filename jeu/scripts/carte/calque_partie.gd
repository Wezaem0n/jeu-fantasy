class_name CalquePartie
extends Node2D
## Par-dessus la carte d'une partie : le brouillard (cases jamais vues en noir, cases
## connues mais hors de vue assombries), la ville du joueur, les sites trouvés et les
## groupes de monstres visibles. Redessiné seulement quand la partie change.

var modele: ModelePartie


func rafraichir() -> void:
	queue_redraw()


func _draw() -> void:
	if modele == null:
		return
	var partie := modele.partie
	var visibles := {}
	for c in Vision.cases_visibles(partie):
		visibles[c] = true
	for c: Vector2i in partie.monde().cases:
		if visibles.has(c):
			continue
		var centre := GrilleHex.case_vers_pixel(GrilleHex.axial_vers_case(c))
		var couleur := Color(0.04, 0.04, 0.06, 1.0) if not partie.cases_connues.has(c) else Color(0, 0, 0, 0.35)
		draw_colored_polygon(GrilleHex.coins(centre), couleur)
	var t := GrilleHex.TAILLE
	if partie.ville:
		var centre := GrilleHex.case_vers_pixel(GrilleHex.axial_vers_case(partie.ville.case_ville))
		draw_rect(Rect2(centre - Vector2(t, t) * 0.45, Vector2(t, t) * 0.9), Color(0.35, 0.55, 1.0), false, 3.0)
	for c in modele.sites_trouves():
		var centre := GrilleHex.case_vers_pixel(GrilleHex.axial_vers_case(c))
		draw_colored_polygon(PackedVector2Array([centre + Vector2(0, -t * 0.5), centre + Vector2(t * 0.45, t * 0.35),
			centre + Vector2(-t * 0.45, t * 0.35)]), Color(0.55, 0.35, 0.15))
	for g in modele.groupes_visibles():
		var centre := GrilleHex.case_vers_pixel(GrilleHex.axial_vers_case(g["case"]))
		draw_circle(centre + Vector2(t * 0.3, -t * 0.3), t * 0.22, Color(0.85, 0.1, 0.1))
		draw_arc(centre + Vector2(t * 0.3, -t * 0.3), t * 0.22, 0, TAU, 16, Color.BLACK, 1.5)
