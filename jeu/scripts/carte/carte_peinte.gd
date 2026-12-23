class_name CartePeinte
extends Node2D
## L'habillage de la carte d'une partie : sol, rivières, routes, arbres, rochers et
## montagnes, lieux, brouillard. Il ne décide rien : il lit la carte et le brouillard.
##
## Vitesse : une carte a 11 000 cases. Rien n'est dessiné case par case ; le sol et le
## brouillard sont un rectangle chacun (le shader lit un pixel par case), et tous les
## décors tiennent dans un seul MultiMesh, posé seulement sur les cases connues.

const DOSSIER := "res://images/carte/"
## Les sols (images du combat), dans l'ordre des couches.
const SOLS: Array[String] = ["prairie", "foret", "colline", "roche", "terre", "hautes_herbes"]
## La place de chaque dessin dans atlas.png (4 × 4), voir outils/preparer_images_carte.py.
const DESSINS: Array[String] = ["chene", "sapin", "arbre_clair", "rocher_mousse", "rocher", "colonne",
	"tertre", "montagne", "montagne_double", "pic", "village", "bourg", "ville", "capitale", "repaire", "mine"]
const COTE_ATLAS := 4
const NOMBRES_PAR_DECOR := 12

## Type de case de la fiche Biome → [couche de sol, teinte, décors, nombre, taille en rayons
## d'hexagone]. Répéter un décor le rend plus fréquent.
const TERRAINS := {
	"Prairie": ["prairie", Color(1, 1, 1), ["chene"], 1, 0.4],
	"Bosquet": ["prairie", Color(0.92, 0.96, 0.9), ["chene", "arbre_clair", "chene"], 4, 1.0],
	"Colline basse": ["prairie", Color(1.06, 1.0, 0.86), ["chene", "rocher_mousse"], 2, 0.42],
	"Forêt dense": ["foret", Color(1.25, 1.3, 1.15), ["chene", "chene", "sapin", "chene", "arbre_clair"], 7, 1.12],
	"Clairière": ["prairie", Color(0.86, 0.94, 0.82), ["chene", "sapin", "chene"], 3, 0.85],
	"Ruisseau": ["prairie", Color(0.9, 0.98, 0.94), ["arbre_clair", "chene"], 3, 0.7],
	"Colline": ["colline", Color(1, 1, 1), ["rocher_mousse", "rocher_mousse", "chene"], 2, 0.6],
	"Vallon": ["colline", Color(0.92, 1.05, 0.88), ["chene", "arbre_clair"], 2, 0.62],
	"Affleurement rocheux": ["roche", Color(1.08, 1.05, 0.96), ["rocher", "rocher_mousse"], 3, 0.85],
	"Forêt ancienne": ["foret", Color(0.95, 1.35, 1.35), ["sapin", "sapin", "chene"], 7, 1.25],
	"Clairière féerique": ["prairie", Color(0.72, 0.98, 0.98), ["arbre_clair", "chene"], 3, 0.8],
	"Cercle de champignons": ["prairie", Color(0.86, 0.84, 1.05), ["rocher_mousse"], 4, 0.4],
	"Pente rocheuse": ["roche", Color(1, 1, 1), ["montagne", "montagne_double"], 2, 1.65],
	"Col": ["roche", Color(1.1, 1.08, 1.02), ["rocher", "rocher_mousse"], 2, 0.7],
	"Pic infranchissable": ["roche", Color(1.12, 1.15, 1.22), ["pic"], 1, 2.4],
	"Ruines": ["terre", Color(1.1, 1.08, 1.05), ["colonne", "colonne", "rocher"], 4, 0.85],
	"Cimetière": ["terre", Color(0.85, 0.95, 0.85), ["rocher", "arbre_clair", "rocher"], 4, 0.55],
	"Tertre funéraire": ["hautes_herbes", Color(0.95, 0.95, 0.9), ["rocher_mousse"], 1, 1.1],
}
const PAR_DEFAUT := "Prairie"
## Genre de lieu → [dessin, taille en rayons d'hexagone].
const LIEUX := {"capitale": ["capitale", 3.1], "ville": ["ville", 2.8], "plaque_tournante": ["bourg", 2.7],
	"village": ["village", 2.3], "repaire": ["repaire", 2.0], "mine": ["mine", 2.0],
	"tertre": ["tertre", 2.0], "cercle_de_pierres": ["tertre", 2.0], "ma_ville": ["village", 2.6]}
## La teinte d'un lieu connu mais hors de vue.
const HORS_DE_VUE := Color(0.66, 0.66, 0.72)
## Les genres de repaire : sans drapeau.
const REPAIRES: Array[String] = ["repaire", "mine", "tertre", "cercle_de_pierres"]
const DRAPEAU_ALLIE := Color(0.93, 0.87, 0.7)
const DRAPEAU_HOSTILE := Color(0.72, 0.16, 0.13)
const DRAPEAU_JOUEUR := Color(0.26, 0.48, 0.86)

var _monde: CarteMonde
var _premiere := Vector2i.ZERO
var _nombre := Vector2i.ONE
var _sol: Polygon2D
var _traces: Node2D
var _decors: MultiMeshInstance2D
var _brume: Polygon2D
var _image_etats: Image
var _etats: ImageTexture
## Les cases connues déjà garnies, et les cases visibles au dernier passage.
var _garnies: Dictionary = {}
var _visibles: Dictionary = {}
## Les cases d'un lieu ou d'un site : pas d'arbre devant.
var _lieux_occupes: Dictionary = {}
## Les décors posés, triés du fond vers l'avant : le pied de chacun (sa hauteur), et ses 12
## nombres dans le MultiMesh (transformation puis données), dans le même ordre.
var _pieds := PackedFloat32Array()
var _tampon := PackedFloat32Array()
## Case → points des rivières et des routes qui la traversent : rien n'y pousse.
var _passages: Dictionary = {}


static func disponible() -> bool:
	return ResourceLoader.exists(DOSSIER + "atlas.png") and ResourceLoader.exists(DOSSIER + "sols.webp") and ImagesCombat.image("sols/prairie") != null


static func atlas() -> Texture2D:
	return load(DOSSIER + "atlas.png")


static func region(dessin: String) -> Rect2:
	var i := DESSINS.find(dessin)
	var cote := atlas().get_width() / float(COTE_ATLAS)
	return Rect2(Vector2(i % COTE_ATLAS, i / COTE_ATLAS) * cote, Vector2(cote, cote))


## Le centre d'une case axiale, en pixels.
static func centre(c: Vector2i) -> Vector2:
	return GrilleHex.case_vers_pixel(GrilleHex.axial_vers_case(c))


func afficher(monde: CarteMonde) -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.queue_free()
	_monde = monde
	_garnies.clear()
	_visibles.clear()
	_pieds.clear()
	_tampon.clear()
	_lieux_occupes.clear()
	_passages.clear()
	var mini_case := Vector2i(1 << 20, 1 << 20)
	var maxi_case := -mini_case
	for c: Vector2i in monde.cases:
		var o := GrilleHex.axial_vers_case(c)
		mini_case = mini_case.min(o)
		maxi_case = maxi_case.max(o)
	_premiere = mini_case
	_nombre = maxi_case - mini_case + Vector2i.ONE
	_peindre_le_sol()
	_tracer_rivieres_et_routes()
	if monde.etablissements:
		for lieu: Dictionary in monde.etablissements.lieux:
			_lieux_occupes[lieu["case"]] = true
	_decors = MultiMeshInstance2D.new()
	_decors.texture = atlas()
	_decors.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var matiere := ShaderMaterial.new()
	matiere.shader = preload("res://scripts/carte/dessins_de_la_carte.gdshader")
	matiere.set_shader_parameter("cote", float(COTE_ATLAS))
	_decors.material = matiere
	add_child(_decors)
	_preparer_le_brouillard()


func _rectangle() -> Rect2:
	var t := GrilleHex.TAILLE
	var debut := Vector2(GrilleHex.largeur_case() * _premiere.x, GrilleHex.ecart_vertical() * _premiere.y) - Vector2(t, t)
	return Rect2(debut, Vector2(GrilleHex.largeur_case() * (_nombre.x + 0.5), GrilleHex.ecart_vertical() * _nombre.y) + Vector2(t, t) * 2.0)


## Un rectangle couvrant la carte (ou plus, avec une marge), peint par un shader.
func _toile(shader: Shader, marge: float) -> Polygon2D:
	var r := _rectangle().grow(marge)
	var toile := Polygon2D.new()
	toile.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	toile.uv = PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)])
	# Les UV d'un Polygon2D sont en pixels de sa texture : une image de 1 pixel les laisse entre 0 et 1.
	toile.texture = ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
	var matiere := ShaderMaterial.new()
	matiere.shader = shader
	matiere.set_shader_parameter("bruit", ImagesCombat.image("sols/bruit"))
	matiere.set_shader_parameter("origine", r.position)
	matiere.set_shader_parameter("etendue", r.size)
	matiere.set_shader_parameter("premiere_case", _premiere)
	matiere.set_shader_parameter("nombre_de_cases", _nombre)
	matiere.set_shader_parameter("taille", GrilleHex.TAILLE)
	toile.material = matiere
	add_child(toile)
	return toile


func _peindre_le_sol() -> void:
	# Le numéro 0 veut dire « hors de la carte » : les terrains commencent à 1.
	var aspects: Array = []
	var numeros := {}
	for nom: String in TERRAINS:
		var aspect := [SOLS.find(TERRAINS[nom][0]), TERRAINS[nom][1]]
		aspects.append(aspect)
		numeros[nom] = aspects.size()
	var octets := PackedByteArray()
	octets.resize(_nombre.x * _nombre.y)
	for c: Vector2i in _monde.cases:
		var i := GrilleHex.axial_vers_case(c) - _premiere
		octets[i.y * _nombre.x + i.x] = numeros.get(str(_monde.cases[c]["type"]), numeros[PAR_DEFAUT])
	var teintes := PackedVector3Array([Vector3.ONE])
	var couches := PackedInt32Array([0])
	for aspect: Array in aspects:
		var couleur: Color = aspect[1]
		teintes.append(Vector3(couleur.r, couleur.g, couleur.b))
		couches.append(aspect[0])
	_sol = _toile(preload("res://scripts/carte/sol_de_la_carte.gdshader"), 0.0)
	var matiere: ShaderMaterial = _sol.material
	matiere.set_shader_parameter("sols", load(DOSSIER + "sols.webp"))
	matiere.set_shader_parameter("terrains",
		ImageTexture.create_from_image(Image.create_from_data(_nombre.x, _nombre.y, false, Image.FORMAT_R8, octets)))
	matiere.set_shader_parameter("teintes", teintes)
	matiere.set_shader_parameter("couches", couches)


## Un tracé souple qui passe par le milieu des cases données.
static func _courbe(cases: Array, ondulation: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for c: Vector2i in cases:
		points.append(centre(c) + Vector2(_variation(c, 1) - 0.5, _variation(c, 2) - 0.5) * GrilleHex.TAILLE * ondulation)
	if points.size() < 3:
		return points
	var souple := PackedVector2Array()
	for i in points.size() - 1:
		var avant := points[maxi(0, i - 1)]
		var apres := points[mini(points.size() - 1, i + 2)]
		for k in 5:
			souple.append(points[i].cubic_interpolate(points[i + 1], avant, apres, k / 5.0))
	souple.append(points[points.size() - 1])
	return souple


func _ruban(points: PackedVector2Array, largeur: float, couleur: Color, texture: Texture2D = null) -> void:
	var ruban := Line2D.new()
	ruban.points = points
	ruban.width = largeur
	ruban.default_color = couleur
	ruban.joint_mode = Line2D.LINE_JOINT_ROUND
	ruban.begin_cap_mode = Line2D.LINE_CAP_ROUND
	ruban.end_cap_mode = Line2D.LINE_CAP_ROUND
	ruban.antialiased = texture == null
	if texture:
		ruban.texture = texture
		ruban.texture_mode = Line2D.LINE_TEXTURE_TILE
		ruban.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		ruban.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_traces.add_child(ruban)


func _tracer_rivieres_et_routes() -> void:
	_traces = Node2D.new()
	add_child(_traces)
	var t := GrilleHex.TAILLE
	var rives: Array[PackedVector2Array] = []
	for trace: Array in _monde.rivieres:
		rives.append(_courbe(trace, 0.5))
	# Toutes les berges d'abord : les affluents se rejoignent sans couture.
	_noter_les_passages(rives)
	for points in rives:
		_ruban(points, t * 0.5, Color(0.27, 0.2, 0.12, 0.75))
	for points in rives:
		_ruban(points, t * 0.36, Color(0.24, 0.45, 0.58))
	for points in rives:
		_ruban(points, t * 0.16, Color(0.42, 0.64, 0.72, 0.8))
	if _monde.etablissements:
		var routes: Array[PackedVector2Array] = []
		for trace: Array in _monde.etablissements.routes:
			routes.append(_courbe(trace, 0.3))
		_noter_les_passages(routes)
		for points in routes:
			_ruban(points, t * 0.24, Color(0.25, 0.17, 0.1, 0.7))
		for points in routes:
			_ruban(points, t * 0.15, Color(0.72, 0.57, 0.38))


func _noter_les_passages(traces: Array[PackedVector2Array]) -> void:
	for points in traces:
		for p in points:
			var c := GrilleHex.case_vers_axial(GrilleHex.pixel_vers_case(p))
			if not _passages.has(c):
				_passages[c] = PackedVector2Array()
			_passages[c].append(p)


## Vrai si un dessin posé là couvrirait une rivière ou une route.
func _sur_un_passage(c: Vector2i, pied: Vector2) -> bool:
	for p: Vector2 in _passages.get(c, PackedVector2Array()):
		if p.distance_squared_to(pied) < pow(GrilleHex.TAILLE * 0.42, 2):
			return true
	return false


# --- Brouillard et décors ----------------------------------------------------------------

func _preparer_le_brouillard() -> void:
	_image_etats = Image.create_empty(_nombre.x, _nombre.y, false, Image.FORMAT_R8)
	_etats = ImageTexture.create_from_image(_image_etats)
	# Large marge : au-delà du bord du monde, la brume continue.
	_brume = _toile(preload("res://scripts/carte/brouillard.gdshader"), 3000.0)
	(_brume.material as ShaderMaterial).set_shader_parameter("etats", _etats)
	# Le sol ne se peint pas sous une brume opaque.
	(_sol.material as ShaderMaterial).set_shader_parameter("etats", _etats)


## Met à jour le brouillard et garnit les cases nouvellement connues.
func mettre_a_jour(connues: Dictionary, visibles: Array[Vector2i]) -> void:
	if _monde == null:
		return
	var change := false
	var nouvelles_visibles := {}
	for c in visibles:
		nouvelles_visibles[c] = true
	for c: Vector2i in _visibles:
		if not nouvelles_visibles.has(c):
			_noter(c, 0.5 if connues.has(c) else 0.0)
			change = true
	var a_garnir: Array[Vector2i] = []
	for c in visibles:
		if not _visibles.has(c):
			_noter(c, 1.0)
			change = true
		if not _garnies.has(c):
			a_garnir.append(c)
	for c: Vector2i in connues:
		if not _garnies.has(c) and not nouvelles_visibles.has(c) and _monde.contient(c):
			_noter(c, 0.5)
			a_garnir.append(c)
			change = true
	_visibles = nouvelles_visibles
	if change:
		_etats.update(_image_etats)
	if not a_garnir.is_empty():
		_garnir(a_garnir)


func _noter(c: Vector2i, etat: float) -> void:
	_image_etats.set_pixelv(GrilleHex.axial_vers_case(c) - _premiere, Color(etat, 0, 0))


## Une petite variation propre à chaque case, entre 0 et 1 (toujours la même).
static func _variation(c: Vector2i, cle: int) -> float:
	return float(absi(hash(Vector3i(c.x, c.y, cle))) % 1000) / 1000.0


## Pose les décors des cases données. Les nouveaux se glissent à leur place parmi ceux déjà
## posés : un pas ne recalcule pas les décors de toute la carte connue.
func _garnir(cases: Array[Vector2i]) -> void:
	var t := GrilleHex.TAILLE
	var nouveaux: Array[Dictionary] = []
	for c in cases:
		_garnies[c] = true
		if _lieux_occupes.has(c):
			continue
		var aspect: Array = TERRAINS.get(str(_monde.cases[c]["type"]), TERRAINS[PAR_DEFAUT])
		var choix: Array = aspect[2]
		var nombre: int = aspect[3]
		for i in nombre:
			var angle := TAU * (i + _variation(c, i * 5) * 0.7) / nombre + _variation(c, 99) * TAU
			var rayon := 0.0 if nombre == 1 else t * lerpf(0.35, 0.8, _variation(c, i * 5 + 1))
			var pied := centre(c) + Vector2(cos(angle) * rayon, sin(angle) * rayon + t * 0.3)
			if _sur_un_passage(c, pied):
				continue
			var dessin: String = choix[int(_variation(c, i * 5 + 2) * choix.size())]
			nouveaux.append({"pied": pied, "dessin": DESSINS.find(dessin),
				"cote": float(aspect[4]) * t * lerpf(0.85, 1.15, _variation(c, i * 5 + 3)),
				"clarte": lerpf(0.86, 1.06, _variation(c, i * 5 + 4))})
	if nouveaux.is_empty():
		return
	nouveaux.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["pied"].y < b["pied"].y)
	var pieds := PackedFloat32Array()
	var tampon := PackedFloat32Array()
	var copies := 0
	for p in nouveaux:
		var pied: Vector2 = p["pied"]
		var place := _pieds.bsearch(pied.y, false)
		if place > copies:
			pieds.append_array(_pieds.slice(copies, place))
			tampon.append_array(_tampon.slice(copies * NOMBRES_PAR_DECOR, place * NOMBRES_PAR_DECOR))
			copies = place
		pieds.append(pied.y)
		tampon.append_array(_nombres_du_decor(p))
	pieds.append_array(_pieds.slice(copies))
	tampon.append_array(_tampon.slice(copies * NOMBRES_PAR_DECOR))
	_pieds = pieds
	_tampon = tampon
	var multi := _decors.multimesh
	if multi == null:
		var maille := QuadMesh.new()
		maille.size = Vector2(1, -1)
		multi = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_2D
		multi.use_custom_data = true
		multi.mesh = maille
		_decors.multimesh = multi
	multi.instance_count = _pieds.size()
	multi.buffer = _tampon


## Un décor tel que MultiMesh.buffer l'attend : 8 nombres de transformation (deux lignes
## x, y, 0, origine), puis 4 de données (place dans l'atlas, clarté).
static func _nombres_du_decor(p: Dictionary) -> PackedFloat32Array:
	var cote: float = p["cote"]
	var pied: Vector2 = p["pied"]
	var d: int = p["dessin"]
	return PackedFloat32Array([cote, 0, 0, pied.x, 0, cote, 0, pied.y - cote * 0.46,
		d % COTE_ATLAS, d / COTE_ATLAS, p["clarte"], 0])


## Le genre de dessin d'un repaire, d'après le nom du site (« la vieille mine »…).
static func genre_du_repaire(nom: String) -> String:
	for genre in REPAIRES:
		if nom.to_lower().contains(genre):
			return genre
	return "repaire"


## Dessine un lieu (ville, village, repaire) sur un calque, avec son drapeau ; assombri comme
## le reste de la carte quand la case n'est pas en vue.
static func dessiner_lieu(calque: CanvasItem, genre: String, c: Vector2i, drapeau: Color, en_vue := true) -> void:
	var t := GrilleHex.TAILLE
	var aspect: Array = LIEUX.get(genre, LIEUX["village"])
	var cote: float = aspect[1] * t
	var pied := centre(c) + Vector2(0, t * 0.75)
	calque.draw_set_transform(pied - Vector2(0, t * 0.12), 0.0, Vector2(1.0, 0.36))
	calque.draw_circle(Vector2.ZERO, cote * 0.46, Color(0.05, 0.04, 0.02, 0.3), true, -1.0, true)
	calque.draw_set_transform(Vector2.ZERO)
	calque.draw_texture_rect_region(atlas(), Rect2(pied - Vector2(cote / 2.0, cote * 0.96), Vector2(cote, cote)), region(str(aspect[0])),
		Color.WHITE if en_vue else HORS_DE_VUE)
	if REPAIRES.has(genre):
		return
	var mat := pied + Vector2(cote * 0.36, -cote * 0.3)
	calque.draw_line(mat, mat - Vector2(0, t * 0.62), Color(0.2, 0.13, 0.08), 2.0, true)
	var haut := mat - Vector2(0, t * 0.62)
	var toile := PackedVector2Array([haut, haut + Vector2(t * 0.36, t * 0.1), haut + Vector2(0, t * 0.24)])
	calque.draw_colored_polygon(toile, drapeau)
	toile.append(toile[0])
	calque.draw_polyline(toile, Color(0.12, 0.08, 0.06), 1.2, true)
