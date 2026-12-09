class_name PlanDeCombat
extends Control
## Le plan d'un combat joué : grille carrée de 1,5 m (Validé), décor, combattants, cases
## où le héros actif peut aller. Il ne décide rien : il signale la case cliquée ou survolée.

signal case_cliquee(case_plan: Vector2i)
signal case_survolee(case_plan: Vector2i)

const COULEURS_DECOR := {
	&"mur": Color(0.22, 0.2, 0.2), &"rocher": Color(0.38, 0.35, 0.32), &"muret": Color(0.55, 0.45, 0.32),
	&"broussailles": Color(0.3, 0.45, 0.25), &"difficile": Color(0.5, 0.47, 0.42),
	&"arbre": Color(0.16, 0.32, 0.16), &"hautes_herbes": Color(0.62, 0.68, 0.42),
	&"eau": Color(0.45, 0.62, 0.8), &"eau_profonde": Color(0.22, 0.38, 0.62),
	&"fosse": Color(0.08, 0.06, 0.05),
}
const FOND := Color(0.78, 0.74, 0.62)
const TRAIT := Color(0, 0, 0, 0.12)
const ACCESSIBLE := Color(0.25, 0.55, 0.95, 0.28)
const HEROS := Color(0.2, 0.42, 0.85)
const MONSTRES := Color(0.78, 0.22, 0.2)
const ACTIF := Color(1.0, 0.82, 0.1)
const OMBRE := Color(0.05, 0.05, 0.15, 0.35)
const NOIR := Color(0.02, 0.02, 0.06, 0.82)

var combat: Combat
## Les cases où le héros actif peut aller ({case: …}, Combat.cases_accessibles).
var accessibles: Dictionary = {}
var survolee: Vector2i = Vector2i(-1, -1)
## Les cases que toucherait le sort choisi, lancé vers la case survolée.
var zone_apercu: Array[Vector2i] = []


func taille_de_case() -> float:
	if combat == null:
		return 16.0
	var g := combat.grille as GrilleCarree
	var largeur := g.largeur if g else 30
	var hauteur := g.hauteur if g else 30
	return maxf(6.0, floorf(minf(size.x / largeur, size.y / hauteur)))


func case_sous(point: Vector2) -> Vector2i:
	var t := taille_de_case()
	return Vector2i(floori(point.x / t), floori(point.y / t))


func _gui_input(event: InputEvent) -> void:
	if combat == null:
		return
	if event is InputEventMouseMotion:
		var c := case_sous(event.position)
		if c != survolee:
			survolee = c
			case_survolee.emit(c)
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var c := case_sous(event.position)
		if combat.grille.contient(c):
			case_cliquee.emit(c)


func _draw() -> void:
	if combat == null:
		return
	var t := taille_de_case()
	var g := combat.grille as GrilleCarree
	var largeur := g.largeur if g else 30
	var hauteur := g.hauteur if g else 30
	draw_rect(Rect2(Vector2.ZERO, Vector2(largeur, hauteur) * t), FOND)
	if g:
		for case_decor: Vector2i in g.decor:
			draw_rect(Rect2(Vector2(case_decor) * t, Vector2(t, t)), COULEURS_DECOR.get(g.decor[case_decor], Color.GRAY))
	# Ce que voit le camp du joueur ([02] 2.3) : l'obscurité en noir, la lumière faible en ombre.
	if not combat.tout_en_vive():
		var yeux := combat.combattants.filter(func(x: Combattant) -> bool: return x.camp == Combattant.JOUEUR and x.est_debout())
		for x in largeur:
			for y in hauteur:
				var vue := Combat.OBSCURITE
				for o: Combattant in yeux:
					vue = maxi(vue, combat.lumiere_vue(o, Vector2i(x, y)))
					if vue == Combat.VIVE:
						break
				if vue < Combat.VIVE:
					draw_rect(Rect2(Vector2(x, y) * t, Vector2(t, t)), OMBRE if vue == Combat.FAIBLE else NOIR)
	for case_ok: Vector2i in accessibles:
		draw_rect(Rect2(Vector2(case_ok) * t, Vector2(t, t)), ACCESSIBLE)
	for case_zone in zone_apercu:
		draw_rect(Rect2(Vector2(case_zone) * t, Vector2(t, t)), Color(1.0, 0.45, 0.1, 0.35))
	for x in largeur + 1:
		draw_line(Vector2(x * t, 0), Vector2(x * t, hauteur * t), TRAIT)
	for y in hauteur + 1:
		draw_line(Vector2(0, y * t), Vector2(largeur * t, y * t), TRAIT)
	if combat.grille.contient(survolee):
		draw_rect(Rect2(Vector2(survolee) * t, Vector2(t, t)), Color(1, 1, 1, 0.5), false, 2.0)
	var police := get_theme_default_font()
	for c in combat.combattants:
		if c.sorti:
			continue
		var rect := Rect2(Vector2(c.case) * t, Vector2(c.taille, c.taille) * t)
		var centre := rect.get_center()
		var rayon := rect.size.x * 0.42
		var couleur := HEROS if c.camp == Combattant.JOUEUR else MONSTRES
		if c.mort or c.rendu:
			draw_line(rect.position + Vector2(4, 4), rect.end - Vector2(4, 4), Color(0.2, 0.2, 0.2), 2.0)
			draw_line(Vector2(rect.end.x - 4, rect.position.y + 4), Vector2(rect.position.x + 4, rect.end.y - 4), Color(0.2, 0.2, 0.2), 2.0)
			continue
		if c.pv <= 0:
			couleur = couleur.darkened(0.55)
		# Un ennemi que personne ne voit : on l'entend, il reste un jeton estompé.
		if c.camp != Combattant.JOUEUR and not combat.camp_voit(Combattant.JOUEUR, c):
			couleur.a = 0.35
		elif c.cache > 0:
			couleur.a = 0.6
		draw_circle(centre, rayon, couleur)
		if c.torche:
			draw_circle(rect.position + Vector2(rect.size.x * 0.85, rect.size.y * 0.15), maxf(2.0, t * 0.12), Color(1.0, 0.6, 0.1))
		if c == combat.acteur():
			draw_arc(centre, rayon + 2.0, 0, TAU, 32, ACTIF, 3.0)
		var initiale := c.nom.substr(0, 1).to_upper()
		var taille_police := int(maxf(8.0, t * 0.5))
		draw_string(police, centre + Vector2(-t * 0.18, t * 0.18), initiale, HORIZONTAL_ALIGNMENT_LEFT, -1, taille_police, Color.WHITE)
		# Barre de PV sous le jeton.
		var part := clampf(float(c.pv) / maxf(1.0, c.pv_max), 0.0, 1.0)
		var barre := Rect2(rect.position + Vector2(2, rect.size.y - 4), Vector2(rect.size.x - 4, 3))
		draw_rect(barre, Color(0, 0, 0, 0.5))
		draw_rect(Rect2(barre.position, Vector2(barre.size.x * part, barre.size.y)), Color(0.3, 0.85, 0.35))
