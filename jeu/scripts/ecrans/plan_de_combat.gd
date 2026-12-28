class_name PlanDeCombat
extends Control
## Le plan d'un combat joué : grille carrée de 1,5 m (Validé), décor, combattants, cases
## où le héros actif peut aller. Il ne décide rien : il signale la case cliquée ou survolée.
##
## Habillage : un sol continu (SolDuPlan, en dessous), des décors posés avec leur ombre,
## des pions à portrait. Toute la lumière vient d'en haut à gauche, comme sur les images.
## La vue se cadre seule sur les combattants ; molette = zoom, clic droit glissé = bouger.

signal case_cliquee(case_plan: Vector2i)
signal case_survolee(case_plan: Vector2i)
signal animations_finies

## Sans image, une case de décor garde une couleur unie.
const COULEURS_DECOR := {
	&"mur": Color(0.22, 0.2, 0.2), &"rocher": Color(0.38, 0.35, 0.32), &"muret": Color(0.55, 0.45, 0.32),
	&"broussailles": Color(0.3, 0.45, 0.25), &"difficile": Color(0.5, 0.47, 0.42),
	&"arbre": Color(0.16, 0.32, 0.16), &"hautes_herbes": Color(0.62, 0.68, 0.42),
	&"eau": Color(0.45, 0.62, 0.8), &"eau_profonde": Color(0.22, 0.38, 0.62),
	&"fosse": Color(0.08, 0.06, 0.05),
}
## Décor → [images possibles, taille en cases, nombre par case] ; répéter une image la rend
## plus fréquente. Eau, murs, hautes herbes et broussailles sont peints dans le sol.
const IMAGES_DECOR := {
	&"arbre": [["arbre", "arbre", "arbre_2", "arbre_2", "arbre_3", "sapin"], 1.42, 1],
	&"rocher": [["rocher", "rocher_2"], 1.1, 1], &"muret": [["rocher", "rocher_2"], 0.54, 3],
	&"difficile": [["gravats"], 1.0, 1], &"fosse": [["fosse"], 1.0, 1],
}
## Dans un donjon, le même décor est une autre chose (colonne, caisse).
const IMAGES_DECOR_DONJON := {&"rocher": [["colonne"], 0.96, 1], &"muret": [["caisse", "caisse", "tonneau"], 0.86, 1]}
const PEINTS_DANS_LE_SOL: Array[StringName] = [GrilleCarree.MUR, GrilleCarree.EAU, GrilleCarree.EAU_PROFONDE,
	GrilleCarree.HAUTES_HERBES, GrilleCarree.BROUSSAILLES]
const TRAIT := Color(0, 0, 0, 0.13)
const ACCESSIBLE := Color(0.75, 0.88, 1.0, 0.14)
const BORD_ACCESSIBLE := Color(0.88, 0.95, 1.0, 0.75)
const ZONE := Color(1.0, 0.45, 0.1, 0.35)
const HEROS := Color(0.26, 0.44, 0.69)
const MONSTRES := Color(0.66, 0.23, 0.18)
const ACTIF := Color(1.0, 0.84, 0.35)
const OMBRE := Color(0.03, 0.04, 0.14, 0.4)
const NOIR := Color(0.01, 0.01, 0.05, 0.86)
## La couleur d'un mot au-dessus d'un combattant, selon qu'il lui fait du bien ou du mal.
const TONS := {"bien": Color(0.62, 0.95, 0.5), "mal": Color(1.0, 0.45, 0.32), "neutre": Color(0.93, 0.95, 1.0)}
const DECALAGE_OMBRE := Vector2(0.09, 0.12)
const ZOOM_MAX := 4.0
## Le cadrage automatique ne grossit pas plus que cela.
const ZOOM_AUTO_MAX := 2.5
## Cases gardées visibles autour des combattants.
const MARGE_CADRE := 3

## Le combat montré ; ses événements (coups, pas, chutes) sont rejoués à l'écran par la scène.
var combat: Combat:
	set(valeur):
		combat = valeur
		scene.suivre(valeur)
## Les cases où le héros actif peut aller ({case: …}, Combat.cases_accessibles).
var accessibles: Dictionary = {}
var survolee: Vector2i = Vector2i(-1, -1)
## id d'un ennemi → « 65 % », écrit au-dessus de lui.
var chances: Dictionary = {}
## Les cases que toucherait le sort choisi, lancé vers la case survolée.
var zone_apercu: Array[Vector2i] = []
var zoom: float = 1.0
## Position du coin du plan dans le contrôle, en pixels.
var origine: Vector2 = Vector2.ZERO

## Ce que montrent les pions pendant que les coups et les pas se rejouent.
var scene := SceneDeCombat.new()

var _sol: ColorRect
## Les pions, sur leur propre calque : les animer ne redessine ni la grille ni les décors.
var _pions: Control
## Les coups, sorts et disparitions en particules, au-dessus des pions. En cases, comme le plan.
var _effets: Node2D
var _voile: ImageTexture
var _grille_peinte: GrilleCarree
var _grille_posee: GrilleCarree
var _poses: Array[Dictionary] = []
var _vue_choisie: bool = false


func _init() -> void:
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sol = ColorRect.new()
	_sol.show_behind_parent = true
	_sol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sol.visible = false
	add_child(_sol)
	_pions = Control.new()
	_pions.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pions.draw.connect(_dessiner_les_pions)
	add_child(_pions)
	_effets = Node2D.new()
	_pions.add_child(_effets)
	scene.effet.connect(_montrer_un_effet)
	scene.effets_a_effacer.connect(_effacer_les_effets)
	set_process(false)
	resized.connect(cadrer)


# --- Vue -------------------------------------------------------------------------------

func _cote() -> Vector2i:
	var g := combat.grille as GrilleCarree if combat else null
	return Vector2i(g.largeur, g.hauteur) if g else Vector2i(30, 30)


func taille_de_case() -> float:
	var cote := _cote()
	return maxf(6.0, floorf(maxf(6.0, minf(size.x / cote.x, size.y / cote.y)) * zoom))


func case_sous(point: Vector2) -> Vector2i:
	return Vector2i(((point - origine) / taille_de_case()).floor())


## Le milieu d'une case, en pixels dans le contrôle.
func centre_de(case_plan: Vector2i) -> Vector2:
	return origine + (Vector2(case_plan) + Vector2(0.5, 0.5)) * taille_de_case()


func _visibles() -> Array[Combattant]:
	var liste: Array[Combattant] = []
	for c in combat.combattants:
		if not c.sorti and not c.mort and not c.rendu:
			liste.append(c)
	return liste


## Cadre la vue sur tous les combattants encore en jeu.
func cadrer() -> void:
	_vue_choisie = false
	if combat == null:
		return
	var cote := _cote()
	var boite := Rect2(Vector2.ZERO, Vector2(cote))
	var presents := _visibles()
	if not presents.is_empty():
		boite = Rect2(Vector2(presents[0].case), Vector2.ONE * presents[0].taille)
		for c in presents:
			boite = boite.merge(Rect2(Vector2(c.case), Vector2.ONE * c.taille))
		boite = boite.grow(MARGE_CADRE)
	zoom = 1.0
	var base := taille_de_case()
	zoom = clampf(minf(size.x / boite.size.x, size.y / boite.size.y) / base, 1.0, ZOOM_AUTO_MAX)
	origine = size / 2.0 - boite.get_center() * taille_de_case()
	_borner()


## Grossit ou réduit en gardant la même case sous le point donné.
func zoomer(facteur: float, point: Vector2) -> void:
	var avant := (point - origine) / taille_de_case()
	zoom = clampf(zoom * facteur, 1.0, ZOOM_MAX)
	origine = point - avant * taille_de_case()
	_vue_choisie = true
	_borner()


func _borner() -> void:
	var plan := Vector2(_cote()) * taille_de_case()
	for axe in 2:
		if plan[axe] <= size[axe]:
			origine[axe] = (size[axe] - plan[axe]) / 2.0
		else:
			origine[axe] = clampf(origine[axe], size[axe] - plan[axe], 0.0)
	origine = origine.round()
	_sol.position = origine
	_sol.size = plan
	queue_redraw()


## À appeler quand le combat a avancé : lumière, sol et cadrage à jour.
func rafraichir() -> void:
	if combat == null:
		return
	_peindre_le_sol()
	_peindre_le_voile()
	var t := taille_de_case()
	var dehors := _visibles().any(func(c: Combattant) -> bool:
		return not Rect2(Vector2.ZERO, size).encloses(Rect2(origine + Vector2(c.case) * t, Vector2.ONE * c.taille * t)))
	if _sol.size == Vector2.ZERO or (dehors and not _vue_choisie):
		cadrer()
	scene.commencer()
	set_process(scene.est_animee() or _des_vivants_respirent())
	queue_redraw()


## Les personnages 3D debout respirent, sauf si le joueur a réduit les animations.
func _des_vivants_respirent() -> bool:
	return combat != null and not ThemeJeu.animations_reduites \
		and combat.combattants.any(func(c: Combattant) -> bool: return c.pv > 0 and Personnage3D.planche_de(c.personnage) != null)


func _process(delta: float) -> void:
	if not scene.est_animee():
		if scene.respirer(delta):
			_pions.queue_redraw()
		return
	scene.avancer(delta * float(ReglagesJoueur.valeur("vitesse_combat")))
	_pions.queue_redraw()
	if not scene.est_animee():
		set_process(_des_vivants_respirent())
		animations_finies.emit()


## Passe les animations en cours : les pions prennent tout de suite leur vraie place.
func passer_les_animations() -> void:
	if scene.est_animee():
		scene.passer()
		_pions.queue_redraw()
		set_process(_des_vivants_respirent())
		animations_finies.emit()


func _gui_input(event: InputEvent) -> void:
	if combat == null:
		return
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			origine += event.relative
			_vue_choisie = true
			_borner()
		var c := case_sous(event.position)
		if c != survolee:
			survolee = c
			case_survolee.emit(c)
			queue_redraw()
	else:
		var geste := GestesSouris.lire(event, 1.15)
		if not geste.is_empty():
			if geste["deplacement"] != Vector2.ZERO:
				origine -= geste["deplacement"]
				_vue_choisie = true
				_borner()
			elif geste["zoom"] != 1.0:
				zoomer(geste["zoom"], get_local_mouse_position() if event is InputEventMagnifyGesture else event.position)
			accept_event()
			return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				var c := case_sous(event.position)
				if combat.grille.contient(c):
					case_cliquee.emit(c)


# --- Sol et lumière --------------------------------------------------------------------

## Prépare le sol une fois par plan : le masque dit où sont l'eau, les hautes herbes,
## la terre nue et les murs.
func _peindre_le_sol() -> void:
	var g := combat.grille as GrilleCarree
	if g == null or g == _grille_peinte:
		return
	_grille_peinte = g
	var texture_sol := ImagesCombat.sol(g.type_case)
	_sol.visible = texture_sol != null
	if texture_sol == null:
		return
	var masque_ronces := Image.create_empty(g.largeur, g.hauteur, false, Image.FORMAT_L8)
	var masque := Image.create_empty(g.largeur, g.hauteur, false, Image.FORMAT_RGBA8)
	for c: Vector2i in g.decor:
		if not g.contient(c):
			continue
		var couleur := Color(0, 0, 0, 0)
		match g.decor[c]:
			GrilleCarree.EAU: couleur.r = 1.0
			GrilleCarree.EAU_PROFONDE:
				couleur.r = 1.0
				couleur.g = 1.0
			GrilleCarree.HAUTES_HERBES: couleur.g = 1.0
			GrilleCarree.MUR: couleur.a = 1.0
			GrilleCarree.ARBRE, GrilleCarree.DIFFICILE: couleur.b = 0.9
			GrilleCarree.ROCHER, GrilleCarree.MURET: couleur.b = 0.6
			GrilleCarree.BROUSSAILLES: masque_ronces.set_pixelv(c, Color.WHITE)
		masque.set_pixelv(c, couleur)
	var donjon := g.type_case == GrilleCarree.SALLE_DE_DONJON
	var matiere := ShaderMaterial.new()
	matiere.shader = preload("res://scripts/ecrans/sol_du_plan.gdshader")
	matiere.set_shader_parameter("sol", texture_sol)
	for nom in ["terre", "eau", "eau_profonde", "roche", "hautes_herbes", "ronces", "bruit"]:
		matiere.set_shader_parameter(nom, ImagesCombat.image("sols/" + nom))
	matiere.set_shader_parameter("masque", ImageTexture.create_from_image(masque))
	matiere.set_shader_parameter("masque_ronces", ImageTexture.create_from_image(masque_ronces))
	matiere.set_shader_parameter("cases", Vector2(g.largeur, g.hauteur))
	matiere.set_shader_parameter("cases_par_motif", 4.0 if donjon else 14.0)
	matiere.set_shader_parameter("nature", 0.0 if donjon else 1.0)
	_sol.material = matiere


## Ce que voit le camp du joueur ([02] 2.3) : l'obscurité en noir, la lumière faible en ombre.
func _peindre_le_voile() -> void:
	_voile = null
	if combat.tout_en_vive():
		return
	var cote := _cote()
	var voile := Image.create_empty(cote.x, cote.y, false, Image.FORMAT_RGBA8)
	var yeux := combat.combattants.filter(func(x: Combattant) -> bool: return x.camp == Combattant.JOUEUR and x.est_debout())
	for x in cote.x:
		for y in cote.y:
			var vue := Combat.OBSCURITE
			for o: Combattant in yeux:
				vue = maxi(vue, combat.lumiere_vue(o, Vector2i(x, y)))
				if vue == Combat.VIVE:
					break
			voile.set_pixel(x, y, Color(OMBRE, 0.0) if vue == Combat.VIVE else OMBRE if vue == Combat.FAIBLE else NOIR)
	_voile = ImageTexture.create_from_image(voile)


# --- Dessin ----------------------------------------------------------------------------

func _draw() -> void:
	if combat == null:
		return
	# Le sol est un enfant dessiné derrière ; sans texture, un fond uni.
	if not _sol.visible:
		draw_rect(Rect2(origine, Vector2(_cote()) * taille_de_case()), Color(0.78, 0.74, 0.62))
	var t := taille_de_case()
	draw_set_transform(origine)
	_dessiner_la_grille(t)
	_dessiner_les_decors(t)
	if _voile:
		draw_texture_rect(_voile, Rect2(Vector2.ZERO, Vector2(_cote()) * t), false)
	_dessiner_les_cases(t)
	draw_set_transform(Vector2.ZERO)
	_pions.queue_redraw()


func _dessiner_la_grille(t: float) -> void:
	var cote := _cote()
	for x in cote.x + 1:
		draw_line(Vector2(x * t, 0), Vector2(x * t, cote.y * t), TRAIT)
	for y in cote.y + 1:
		draw_line(Vector2(0, y * t), Vector2(cote.x * t, y * t), TRAIT)


## Une petite variation d'aspect propre à chaque case, entre 0 et 1 (toujours la même).
static func _variation(c: Vector2i, cle: int) -> float:
	return float(absi(hash(Vector3i(c.x, c.y, cle))) % 1000) / 1000.0


## Les décors posés, du fond vers l'avant : [{type, case, texture, centre, taille, clarte…}].
func _poser_les_decors(g: GrilleCarree) -> Array[Dictionary]:
	var donjon := g.type_case == GrilleCarree.SALLE_DE_DONJON
	var poses: Array[Dictionary] = []
	for c: Vector2i in g.decor:
		var type_decor: StringName = g.decor[c]
		if type_decor in PEINTS_DANS_LE_SOL and _sol.visible:
			continue
		var recette: Array = IMAGES_DECOR.get(type_decor, [])
		if donjon and IMAGES_DECOR_DONJON.has(type_decor):
			recette = IMAGES_DECOR_DONJON[type_decor]
		if recette.is_empty() or ImagesCombat.image("decors/" + str(recette[0][0])) == null:
			poses.append({"texture": null, "case": c, "centre": Vector2(c), "haut": false,
				"couleur": COULEURS_DECOR.get(type_decor, Color.GRAY)})
			continue
		var nombre: int = recette[2]
		var choix: Array = recette[0]
		for i in nombre:
			var texture := ImagesCombat.image("decors/" + str(choix[int(_variation(c, 100 + i) * choix.size())]))
			if texture == null:
				continue
			var v := _variation(c, i * 4)
			var centre := Vector2(c) + Vector2(0.5, 0.5)
			if nombre > 1:
				centre += Vector2.from_angle(TAU * (i + v * 0.6) / nombre) * 0.26
			elif type_decor != GrilleCarree.FOSSE and not donjon:
				centre += Vector2(v - 0.5, _variation(c, i * 4 + 1) - 0.5) * 0.2
			var fixe := type_decor == GrilleCarree.FOSSE or donjon
			var echelle := 1.0 if fixe else 0.86 + 0.28 * _variation(c, i * 4 + 2)
			var clarte := 1.0 if fixe else 0.86 + 0.18 * _variation(c, i * 4 + 3)
			poses.append({"texture": texture, "centre": centre, "taille": float(recette[1]) * echelle,
				"clarte": clarte, "haut": type_decor == GrilleCarree.ARBRE, "creux": type_decor == GrilleCarree.FOSSE})
	poses.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["haut"] != b["haut"]:
			return b["haut"]
		return a["centre"].y < b["centre"].y)
	return poses


func _dessiner_les_decors(t: float) -> void:
	var g := combat.grille as GrilleCarree
	if g == null:
		return
	if g != _grille_posee:
		_grille_posee = g
		_poses = _poser_les_decors(g)
	for p in _poses:
		if p["texture"] == null:
			draw_rect(Rect2(Vector2(p["case"]) * t, Vector2(t, t)), p["couleur"])
	for p in _poses:
		if p["texture"] == null or p["creux"]:
			continue
		var cadre := _cadre(p, t)
		cadre.position += DECALAGE_OMBRE * t * (1.7 if p["haut"] else 0.8) * p["taille"]
		draw_texture_rect(p["texture"], cadre, false, Color(0, 0, 0, 0.32))
	for p in _poses:
		if p["texture"]:
			var k: float = p["clarte"]
			draw_texture_rect(p["texture"], _cadre(p, t), false, Color(k, k, k))


static func _cadre(pose: Dictionary, t: float) -> Rect2:
	var cote: float = pose["taille"] * t
	return Rect2(pose["centre"] * t - Vector2(cote, cote) / 2.0, Vector2(cote, cote))


func _dessiner_les_cases(t: float) -> void:
	for c: Vector2i in accessibles:
		var coin := Vector2(c) * t
		draw_rect(Rect2(coin, Vector2(t, t)), ACCESSIBLE)
		# Un trait seulement au bord de la zone.
		var cotes := {Vector2i.UP: [Vector2.ZERO, Vector2(t, 0)], Vector2i.DOWN: [Vector2(0, t), Vector2(t, t)],
			Vector2i.LEFT: [Vector2.ZERO, Vector2(0, t)], Vector2i.RIGHT: [Vector2(t, 0), Vector2(t, t)]}
		for sens: Vector2i in cotes:
			if not accessibles.has(c + sens):
				draw_line(coin + cotes[sens][0], coin + cotes[sens][1], BORD_ACCESSIBLE, maxf(1.0, t * 0.035))
	for c in zone_apercu:
		draw_rect(Rect2(Vector2(c) * t, Vector2(t, t)), ZONE)
	if combat.grille.contient(survolee):
		draw_rect(Rect2(Vector2(survolee) * t, Vector2(t, t)), Color(1, 1, 1, 0.6), false, 2.0)


func _montrer_un_effet(donnees: Dictionary) -> void:
	if donnees["geste"] == &"disparition":
		for c in combat.combattants:
			if c.id == donnees["id"]:
				donnees["portrait"] = ImagesCombat.portrait(c)
	_effets.add_child(EffetDeCombat.creer(donnees))


func _effacer_les_effets() -> void:
	for e in _effets.get_children():
		e.queue_free()


func _dessiner_les_pions() -> void:
	if combat == null:
		return
	var t := taille_de_case()
	_effets.position = origine
	_effets.scale = Vector2.ONE * t
	var presents := combat.combattants.filter(func(c: Combattant) -> bool: return not c.sorti and not scene.a_disparu(c))
	# Du fond vers l'avant : un personnage debout cache un peu la case derrière lui.
	presents.sort_custom(func(a: Combattant, b: Combattant) -> bool: return scene.place(a).y < scene.place(b).y)
	for c: Combattant in presents:
		_dessiner_le_pion(c, t)
	if not scene.est_animee():
		_dessiner_les_chances(t)
	_dessiner_le_tir(t)
	for texte in scene.textes:
		var police := get_theme_default_font()
		var ton := str(texte.get("ton", ""))
		var taille_police := int(maxf(18.0, t * (0.5 if ton.is_empty() else 0.42)))
		var teinte: Color = TONS.get(ton, Color(1.0, 0.86, 0.62))
		var point: Vector2 = origine + (texte["place"] + Vector2(0.62, -0.55 - 0.7 * texte["part"])) * t
		var opacite := 1.0 - clampf((texte["part"] - 0.6) / 0.4, 0.0, 1.0)
		_pions.draw_string_outline(police, point, texte["texte"], HORIZONTAL_ALIGNMENT_LEFT, -1, taille_police, 6, Color(0.1, 0.05, 0.04, opacite))
		_pions.draw_string(police, point, texte["texte"], HORIZONTAL_ALIGNMENT_LEFT, -1, taille_police, Color(teinte, opacite))


## La chance de toucher au-dessus de chaque ennemi qu'on peut attaquer maintenant.
func _dessiner_les_chances(t: float) -> void:
	var police := ThemeJeu.police_grasse()
	var taille_police := int(maxf(15.0, t * 0.3))
	for id: String in chances:
		for c in combat.combattants:
			if c.id != id or c.mort:
				continue
			var texte: String = chances[id]
			var large := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille_police).x
			var point := origine + (Vector2(c.case) + Vector2(c.taille * 0.5, -0.04)) * t - Vector2(large / 2.0, 0)
			_pions.draw_rect(Rect2(point + Vector2(-5, -taille_police), Vector2(large + 10, taille_police + 6)), Color(0.1, 0.06, 0.05, 0.75))
			_pions.draw_string(police, point, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille_police, Color(1.0, 0.92, 0.75))


## Une flèche. Les sorts sont des particules (EffetDeCombat).
func _dessiner_le_tir(t: float) -> void:
	if scene.tir.is_empty() or scene.tir["part"] <= 0.0:
		return
	var de: Vector2 = scene.tir["de"] + Vector2(0, -0.35)
	var vers: Vector2 = scene.tir["vers"]
	var tete := origine + de.lerp(vers, scene.tir["part"]) * t
	var sens := (vers - de).normalized() * t
	_pions.draw_line(tete - sens * 0.7, tete, Color(0.16, 0.1, 0.06), maxf(2.0, t * 0.07), true)
	_pions.draw_line(tete - sens * 0.12, tete, Color(0.85, 0.87, 0.9), maxf(2.5, t * 0.1), true)


func _dessiner_le_pion(c: Combattant, t: float) -> void:
	var rect := Rect2(origine + (scene.place(c) + scene.secousse(c)) * t, Vector2(c.taille, c.taille) * t)
	var centre := rect.get_center()
	var cote := rect.size.x * 0.98
	var disque := Rect2(centre - Vector2(cote, cote) / 2.0, Vector2(cote, cote))
	var pv := scene.pv(c)
	var a_terre := scene.est_mort(c) or c.rendu
	var teinte := Color.WHITE
	if a_terre:
		teinte = Color(0.4, 0.4, 0.42, 0.7)
	elif pv <= 0:
		teinte = Color(0.5, 0.5, 0.55) if Personnage3D.planche_de(c.personnage) == null else Color(0.8, 0.78, 0.8)
	# Un ennemi que personne ne voit : on l'entend, il reste un jeton estompé.
	elif c.camp != Combattant.JOUEUR and not combat.camp_voit(Combattant.JOUEUR, c):
		teinte.a = 0.4
	elif c.cache > 0:
		teinte.a = 0.65
	teinte = teinte.lerp(Color(1.0, 0.35, 0.28, teinte.a), 0.75 * scene.eclair(c))
	var planche := Personnage3D.planche_de(c.personnage)
	if planche:
		_dessiner_le_personnage(c, planche, rect, teinte, a_terre)
		if a_terre:
			return
		_dessiner_la_vie(c, rect, t, pv)
		return
	var camp := "heros" if c.camp == Combattant.JOUEUR else "monstres"
	var fond := ImagesCombat.image("pions/fond_" + camp)
	var anneau := ImagesCombat.image("pions/anneau_" + camp)
	var ombre := ImagesCombat.image("pions/ombre")
	if ombre and not a_terre:
		var sous := disque.grow(cote * 0.1)
		sous.position += DECALAGE_OMBRE * cote * 0.8
		_pions.draw_texture_rect(ombre, sous, false, Color(1, 1, 1, 0.6 * teinte.a))
	if c == combat.acteur() and not a_terre and not scene.est_animee():
		_pions.draw_circle(centre, cote * 0.55, Color(ACTIF, 0.35), true, -1.0, true)
		_pions.draw_arc(centre, cote * 0.52, 0, TAU, 64, ACTIF, maxf(2.0, t * 0.05), true)
	if fond:
		_pions.draw_texture_rect(fond, disque, false, teinte)
	else:
		_pions.draw_circle(centre, cote * 0.45, (HEROS if camp == "heros" else MONSTRES) * teinte, true, -1.0, true)
	var portrait := ImagesCombat.portrait(c)
	if portrait:
		_pions.draw_texture_rect(portrait, disque, false, teinte)
	else:
		var police := get_theme_default_font()
		var taille_police := int(maxf(8.0, rect.size.x * 0.5))
		var initiale := c.nom.substr(0, 1).to_upper()
		var largeur := police.get_string_size(initiale, HORIZONTAL_ALIGNMENT_LEFT, -1, taille_police).x
		_pions.draw_string(police, centre + Vector2(-largeur / 2.0, taille_police * 0.36), initiale,
			HORIZONTAL_ALIGNMENT_LEFT, -1, taille_police, teinte)
	if anneau:
		_pions.draw_texture_rect(anneau, disque, false, teinte)
	if a_terre:
		var bras := rect.size * 0.28
		for sens in [Vector2(1, 1), Vector2(1, -1)]:
			_pions.draw_line(centre - bras * sens, centre + bras * sens, Color(0.1, 0.08, 0.08, 0.85), maxf(2.0, t * 0.07), true)
		return
	_dessiner_la_vie(c, rect, t, pv)


func _dessiner_le_personnage(c: Combattant, planche: Texture2D, rect: Rect2, teinte: Color, a_terre: bool) -> void:
	var cote := rect.size.x
	var pieds := rect.position + rect.size * Vector2(0.5, 0.66)
	if not a_terre:
		var actif := c == combat.acteur() and not scene.est_animee()
		if actif:
			Personnage3D.dessiner_socle(_pions, pieds, cote * 0.5, ACTIF, teinte.a)
		else:
			Personnage3D.dessiner_socle(_pions, pieds, cote * 0.42, Color(0.45, 0.68, 0.95) if c.camp == Combattant.JOUEUR else Color(0.85, 0.3, 0.22), teinte.a)
	Personnage3D.dessiner(_pions, planche, pieds, cote * SceneDeCombat.HAUTEUR_3D, scene.image(c), scene.ligne(c), teinte)


## La torche s'il en porte une, et la barre de PV au bas du pion.
func _dessiner_la_vie(c: Combattant, rect: Rect2, t: float, pv: int) -> void:
	if c.torche:
		_pions.draw_circle(rect.position + rect.size * Vector2(0.85, 0.15), maxf(2.0, t * 0.09), Color(1.0, 0.6, 0.1), true, -1.0, true)
	var part := clampf(float(pv) / maxf(1.0, c.pv_max), 0.0, 1.0)
	var epaisseur := maxf(3.0, t * 0.09)
	var barre := Rect2(rect.position + Vector2(rect.size.x * 0.14, rect.size.y - epaisseur - 1.0), Vector2(rect.size.x * 0.72, epaisseur))
	_pions.draw_rect(barre.grow(1.0), Color(0.08, 0.06, 0.06, 0.9))
	var couleur_pv := Color(0.42, 0.72, 0.3) if part > 0.5 else Color(0.87, 0.65, 0.22) if part > 0.25 else Color(0.8, 0.26, 0.2)
	_pions.draw_rect(Rect2(barre.position, Vector2(barre.size.x * part, barre.size.y)), couleur_pv)
