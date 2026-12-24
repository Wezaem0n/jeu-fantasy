extends SceneTree
## Photographie sous 8 angles les héros sculptés par modeles_3d/braise/sculpter.py. Le jeu
## affiche ces photos, il ne calcule aucune 3D.
##
## Depuis jeu/, avec un écran (pas --headless), entre sculpter.py et finir.py :
##   godot --path . -s res://outils/rendre_personnages_cli.gd -- [guerrier magicien] [--essai]
## --essai : quelques images par personnage, pour juger vite.
##
## Une planche : une ligne par direction (Personnage3D.DIRECTIONS), une colonne par image,
## les animations à la suite (Personnage3D.ANIMATIONS). Seuls les mouvements viennent des
## modèles KayKit ; les os y ont d'autres longueurs, on n'en prend donc que les rotations.

const SCULPTURES := "res://../modeles_3d/braise/sorties/"
const SQUELETTE := "res://../modeles_3d/kaykit_aventuriers/Knight.glb"
## Rendu trois fois trop grand puis réduit : des bords et un trait propres.
const SURTAILLE := 3
## Vue plongeante, entre les bâtiments de la carte (de face) et les décors de combat (de dessus).
const PLONGEE := 38.0
## Mètres visibles dans la hauteur d'une image.
const CADRE := 4.3
const CLIPS := {"repos": "Idle", "marche": "Walking_A", "touche": "Hit_A", "chute": "Death_A"}
## Articulation → [os du squelette, place dans la pose en T, articulation parente].
const ARTICULATIONS := {
	"bassin": ["hips", Vector3(0, 0.92, 0), ""], "torse": ["chest", Vector3(0, 1.02, 0), "bassin"],
	"tete": ["head", Vector3(0, 1.63, 0), "torse"],
	"bras_g": ["upperarm.l", Vector3(0.29, 1.5, 0), "torse"], "bras_d": ["upperarm.r", Vector3(-0.29, 1.5, 0), "torse"],
	"avantbras_g": ["lowerarm.l", Vector3(0.56, 1.5, -0.01), "bras_g"], "avantbras_d": ["lowerarm.r", Vector3(-0.56, 1.5, -0.01), "bras_d"],
	"main_g": ["hand.l", Vector3(0.84, 1.5, 0), "avantbras_g"], "main_d": ["hand.r", Vector3(-0.86, 1.5, 0), "avantbras_d"],
	"cuisse_g": ["upperleg.l", Vector3(0.135, 0.9, 0), "bassin"], "cuisse_d": ["upperleg.r", Vector3(-0.135, 0.9, 0), "bassin"],
	"jambe_g": ["lowerleg.l", Vector3(0.15, 0.5, 0.01), "cuisse_g"], "jambe_d": ["lowerleg.r", Vector3(-0.15, 0.5, 0.01), "cuisse_d"],
	"pied_g": ["foot.l", Vector3(0.15, 0.1, -0.02), "jambe_g"], "pied_d": ["foot.r", Vector3(-0.15, 0.1, -0.02), "jambe_d"],
}
## Ce que tiennent les mains.
const TENUS := {"arme": "main_d", "arc": "main_d", "arme_gauche": "main_g", "bouclier": "main_g"}
## Le squelette a les jambes bien plus courtes que nos héros.
const HANCHES := Vector3(1.0, 2.2, 1.0)
## Part du mouvement des jambes gardée sous une robe.
const PAS_EN_ROBE := 0.55

var _vue: SubViewport
var _os: Skeleton3D
var _joueur: AnimationPlayer
var _corps: Node3D
var _recette: Dictionary
var _pieces: Dictionary = {}


func _initialize() -> void:
	_travailler.call_deferred()


func _travailler() -> void:
	var args := OS.get_cmdline_user_args()
	var essai := args.has("--essai")
	var noms := Array(args).filter(func(a: String) -> bool: return not a.begins_with("--"))
	if noms.is_empty():
		noms = Array(DirAccess.get_directories_at(ProjectSettings.globalize_path(SCULPTURES)))
	_preparer_la_vue()
	for nom: String in noms:
		await _rendre(nom, essai)
	quit()


func _preparer_la_vue() -> void:
	_vue = SubViewport.new()
	_vue.size = Vector2i.ONE * Personnage3D.COTE * SURTAILLE
	_vue.transparent_bg = true
	_vue.own_world_3d = true
	_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(_vue)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = CADRE
	var angle := deg_to_rad(PLONGEE)
	# Le sol sous les pieds tombe à Personnage3D.PIEDS de la hauteur de l'image.
	camera.position = Vector3(0, sin(angle), cos(angle)) * 10.0 + Vector3(0, cos(angle), -sin(angle)) * CADRE * (Personnage3D.PIEDS - 0.5)
	camera.rotation.x = -angle
	_vue.add_child(camera)
	var document := GLTFDocument.new()
	var etat := GLTFState.new()
	document.append_from_file(ProjectSettings.globalize_path(SQUELETTE), etat)
	var modele := document.generate_scene(etat)
	_vue.add_child(modele)
	for maille: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		maille.visible = false
	_os = modele.find_children("*", "Skeleton3D", true, false)[0]
	_joueur = modele.find_children("*", "AnimationPlayer", true, false)[0]
	_joueur.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL


func _rendre(nom: String, essai: bool) -> void:
	var dossier := ProjectSettings.globalize_path(SCULPTURES + nom + "/")
	_recette = JSON.parse_string(FileAccess.get_file_as_string(dossier + "recette.json"))
	_corps = Node3D.new()
	_vue.add_child(_corps)
	_pieces.clear()
	var matieres: Array[ShaderMaterial] = []
	for fichier in DirAccess.get_files_at(dossier):
		if fichier.ends_with(".bin"):
			var maille := MeshInstance3D.new()
			maille.mesh = _lire(dossier + fichier)
			maille.material_override = _matiere(fichier.get_basename())
			matieres.append(maille.material_override)
			_corps.add_child(maille)
			_pieces[fichier.get_basename()] = maille
	var cote := Personnage3D.COTE
	# Deux photos par image : le personnage, puis seulement ce qui éclaire (finir.py en tire le halo).
	for passe in 2:
		for matiere in matieres:
			matiere.set_shader_parameter("seul", float(passe))
		var planche := Image.create_empty(cote * Personnage3D.colonnes(), cote * Personnage3D.DIRECTIONS.size(), false, Image.FORMAT_RGBA8)
		for d in Personnage3D.DIRECTIONS.size():
			# Le modèle regarde vers la caméra (sud) à 0° ; à l'écran, l'angle tourne dans l'autre sens.
			_corps.rotation.y = PI / 2.0 - Personnage3D.DIRECTIONS[d]
			for animation: String in Personnage3D.ANIMATIONS:
				var nombre: int = Personnage3D.ANIMATIONS[animation][1]
				for i in nombre:
					if essai and (not d in [0, 1, 2, 6] or i != (0 if animation == "repos" else nombre / 2)):
						continue
					# Une marche boucle : sa dernière image n'est pas la première. Les autres vont au bout.
					var part := float(i) / nombre if animation == "marche" or nombre == 1 else float(i) / (nombre - 1)
					_poser(animation, part)
					_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
					await process_frame
					RenderingServer.force_draw(false)
					var image := _vue.get_texture().get_image()
					image.convert(Image.FORMAT_RGBA8)
					image.premultiply_alpha()
					image.resize(cote, cote, Image.INTERPOLATE_LANCZOS)
					planche.blit_rect(image, Rect2i(0, 0, cote, cote), Vector2i(int(Personnage3D.ANIMATIONS[animation][0]) + i, d) * cote)
		planche.save_png(dossier + ("lumiere.png" if passe == 1 else "photo.png"))
	print(dossier)
	_corps.free()


## Une pièce écrite par sculpter.py : points, normales, couleurs, creux, triangles.
func _lire(chemin: String) -> ArrayMesh:
	var fichier := FileAccess.open(chemin, FileAccess.READ)
	var n := fichier.get_32()
	var m := fichier.get_32()
	var v := fichier.get_buffer(n * 12).to_float32_array()
	var no := fichier.get_buffer(n * 12).to_float32_array()
	var co := fichier.get_buffer(n * 16).to_float32_array()
	var uv := fichier.get_buffer(n * 8).to_float32_array()
	var points := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	var creux := PackedVector2Array()
	for i in n:
		points.append(Vector3(v[3 * i], v[3 * i + 1], v[3 * i + 2]))
		normales.append(Vector3(no[3 * i], no[3 * i + 1], no[3 * i + 2]))
		couleurs.append(Color(co[4 * i], co[4 * i + 1], co[4 * i + 2], co[4 * i + 3]))
		creux.append(Vector2(uv[2 * i], uv[2 * i + 1]))
	var tables := []
	tables.resize(Mesh.ARRAY_MAX)
	tables[Mesh.ARRAY_VERTEX] = points
	tables[Mesh.ARRAY_NORMAL] = normales
	tables[Mesh.ARRAY_COLOR] = couleurs
	tables[Mesh.ARRAY_TEX_UV] = creux
	tables[Mesh.ARRAY_INDEX] = fichier.get_buffer(m * 4).to_int32_array()
	var maille := ArrayMesh.new()
	maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tables)
	return maille


func _matiere(piece: String) -> ShaderMaterial:
	var peinture := ShaderMaterial.new()
	peinture.shader = load("res://outils/personnage_braise.gdshader")
	peinture.set_shader_parameter("feu_sombre", _vecteur(_recette["feu"][0]))
	peinture.set_shader_parameter("feu_clair", _vecteur(_recette["feu"][1]))
	peinture.set_shader_parameter("ourlet_bas", float(_recette["ourlet_robe" if piece.begins_with("robe") else "ourlet"]))
	var encre := ShaderMaterial.new()
	encre.shader = load("res://outils/personnage_trait.gdshader")
	encre.set_shader_parameter("epaisseur", 0.014)
	encre.set_shader_parameter("encre", Color(0.03, 0.02, 0.04))
	peinture.next_pass = encre
	return peinture


static func _vecteur(liste: Array) -> Vector3:
	return Vector3(liste[0], liste[1], liste[2])


## De combien l'os a tourné depuis la pose en T.
func _rotation(nom: String) -> Basis:
	var i := _os.find_bone(nom)
	return _os.get_bone_global_pose(i).basis.orthonormalized() * _os.get_bone_global_rest(i).basis.orthonormalized().inverse()


## La carrure d'une articulation (le nain est plus court et plus large).
func _forme(articulation: String) -> Vector3:
	var formes: Dictionary = _recette.get("forme", {})
	var nom := articulation.trim_suffix("_g").trim_suffix("_d")
	return _vecteur(formes[nom]) if formes.has(nom) else Vector3.ONE


func _poser(animation: String, part: float) -> void:
	var clip: String = _recette["clips"].get(animation, CLIPS.get(animation, ""))
	_joueur.play(clip)
	_joueur.seek(part * _joueur.get_animation(clip).length, true)
	_os.force_update_all_bone_transforms()
	var en_robe := _pieces.has("robe0")
	var places := {}
	var tours := {}
	var bas := INF
	for a: String in ARTICULATIONS:
		tours[a] = _rotation(ARTICULATIONS[a][0])
		if en_robe and (a.begins_with("cuisse") or a.begins_with("jambe") or a.begins_with("pied")):
			# Des pas plus courts : les jambes restent sous le tissu.
			tours[a] = (tours["bassin"] as Basis).slerp(tours[a], PAS_EN_ROBE)
		var pere: String = ARTICULATIONS[a][2]
		if pere.is_empty():
			places[a] = _os.get_bone_global_pose(_os.find_bone("hips")).origin * HANCHES
		else:
			places[a] = places[pere] + tours[pere] * ((ARTICULATIONS[a][1] - ARTICULATIONS[pere][1]) * _forme(pere))
		bas = minf(bas, places[a].y - 0.11)
		if a.begins_with("pied"):
			bas = minf(bas, (places[a] + tours[a] * Vector3(0, -0.1, 0.2)).y)
	# Le point le plus bas touche le sol, debout comme couché ; couché, le corps se centre dans l'image.
	var decalage: Vector3 = (places["tete"] + places["pied_g"]) / 2.0 * (1.0 - clampf(tours["torse"].y.y, 0.0, 1.0))
	decalage.y = bas
	for a: String in ARTICULATIONS:
		places[a] -= decalage
		if _pieces.has(a):
			_placer(a, tours[a], places[a], ARTICULATIONS[a][1], _forme(a))
	for objet: String in TENUS:
		if _pieces.has(objet):
			var main: String = TENUS[objet]
			var tour: Basis = tours[main]
			if objet == "arme" and _recette.get("droit", false) and animation in ["repos", "marche", "touche"]:
				# Un bâton de marche reste debout ; il est modelé couché vers l'avant (+z).
				tour = Basis(Vector3.RIGHT, -PI / 2.0 + 0.12)
			_placer(objet, tour, places[main], ARTICULATIONS[main][1], _forme("arme"))
	_laisser_pendre("cape", tours["torse"], places["torse"] + tours["torse"] * ((Vector3(0, 1.56, -0.17) - ARTICULATIONS["torse"][1]) * _forme("torse")),
		Vector3(0, 1.56, -0.17), 0.55, 0.16 if animation == "marche" else 0.05, part)
	_laisser_pendre("robe", tours["bassin"], places["bassin"] + tours["bassin"] * Vector3(0, 0.12, 0), Vector3(0, 1.04, 0), 0.7, 0.0, part)
	for regle: String in ["seulement", "sauf"]:
		for objet: String in _recette.get(regle, {}):
			_pieces[objet].visible = _recette[regle][objet].has(animation) == (regle == "seulement")


func _placer(piece: String, tour: Basis, place: Vector3, pivot: Vector3, forme: Vector3) -> void:
	var base := tour * Basis.from_scale(forme)
	_pieces[piece].transform = Transform3D(base, place - base * pivot)


## Le tissu pend vers le sol plus qu'il ne suit le corps, chaque morceau un peu en retard.
func _laisser_pendre(tissu: String, tour: Basis, attache: Vector3, ancre: Vector3, chute: float, vent: float, part: float) -> void:
	var debout := clampf(tour.y.y, 0.0, 1.0)
	var haut := tour.y.slerp(Vector3.UP, chute * debout).normalized()
	var fond := tour.x.cross(haut).normalized()
	var base := Basis(haut.cross(fond), haut, fond)
	for k in 3:
		if not _pieces.has("%s%d" % [tissu, k]):
			return
		if vent > 0.0:
			base = base * Basis(Vector3.RIGHT, 0.07 * k + (vent * (1.0 + 0.6 * sin(part * TAU - k * 0.9)) if debout > 0.5 else 0.0))
		elif debout > 0.5:
			base = base * Basis(Vector3.FORWARD, 0.05 * sin(part * TAU - k * 0.9))
		var piece: MeshInstance3D = _pieces["%s%d" % [tissu, k]]
		var forme := base * Basis.from_scale(_forme(tissu))
		piece.transform = Transform3D(forme, attache - forme * ancre)
		ancre = Vector3(0, ancre.y - 0.28, ancre.z - (0.02 if tissu == "cape" else 0.0))
		attache = piece.transform * ancre
