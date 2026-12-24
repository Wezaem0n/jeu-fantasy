extends SceneTree
## Photographie les modèles 3D de modeles_3d/ sous 8 angles et en tire les planches de
## images/personnages/ : le jeu affiche ces planches, il ne calcule aucune 3D.
##
## Depuis jeu/, avec un écran (pas --headless) :
##   godot --path . -s res://outils/rendre_personnages_cli.gd -- [guerrier magicien] [--essai]
## --essai : une seule image par personnage, dans user://essai_<nom>.png, sans toucher au jeu.
##
## Une planche : une ligne par direction (Personnage3D.DIRECTIONS), une colonne par image,
## les animations à la suite (Personnage3D.ANIMATIONS).

const MODELES := "res://../modeles_3d/kaykit_aventuriers/"
const SORTIE := "res://images/personnages/"
## Rendu quatre fois trop grand puis réduit : des bords et un trait propres.
const SURTAILLE := 4
## Vue plongeante, entre les bâtiments de la carte (de face) et les décors de combat (de dessus).
const PLONGEE := 38.0
## Mètres visibles dans la hauteur d'une image, et place des pieds (part de la hauteur).
const CADRE := 4.3
## Les modèles ont une tête de jouet ; ces proportions les rapprochent des portraits.
const TETE := 0.62
const JAMBES := 1.6
const BRAS := 1.12

## Un personnage : le modèle ; la tête prise sur un autre ; les mailles cachées ; celles qui
## ne se montrent que (« seulement ») ou jamais (« sauf ») pendant certaines animations ; les
## objets fabriqués ici (« ajoute » : objet → main) ; les couleurs changées ; l'échelle.
## Couleurs : la texture est une palette de 8 × 4 cases ; maille (« * » : toutes) → {case: couleur}.
const PERSONNAGES := {
	"guerrier": {"modele": "Knight.glb", "cache": ["1H_Sword_Offhand", "2H_Sword",
		"Badge_Shield", "Rectangle_Shield", "Spike_Shield"],
		"clips": {"attaque": "1H_Melee_Attack_Slice_Diagonal", "tir": "Throw"}},
	"guerrier_nain": {"modele": "Barbarian.glb", "cache": ["1H_Axe_Offhand", "2H_Axe", "Mug", "Barbarian_Hat"],
		"ajoute": {"cheveux_bruns": "head"},
		"couleurs": {"*": {Vector2i(1, 0): Color(0.27, 0.2, 0.16)}},
		"echelle": Vector3(0.92, 0.8, 0.92), "jambes": 1.0, "tete_taille": 0.8,
		"clips": {"attaque": "1H_Melee_Attack_Chop", "tir": "Throw"}},
	"magicien": {"modele": "Mage.glb", "cache": ["Spellbook", "Spellbook_open", "1H_Wand"],
		"clips": {"attaque": "2H_Melee_Attack_Slice", "tir": "Spellcast_Raise"}},
	"roublard": {"modele": "Rogue_Hooded.glb", "cache": ["1H_Crossbow", "2H_Crossbow", "Throwable"],
		"couleurs": {"*": {Vector2i(0, 1): Color(0.23, 0.22, 0.25), Vector2i(1, 1): Color(0.27, 0.42, 0.25), Vector2i(1, 2): Color(0.24, 0.38, 0.23)}},
		"ajoute": {"arc": "handslot.r"}, "seulement": {"arc": ["tir"]}, "sauf": {"Knife": ["tir"], "Knife_Offhand": ["tir"]},
		"clips": {"attaque": "Dualwield_Melee_Attack_Stab", "tir": "1H_Ranged_Shoot"}},
	"clerc": {"modele": "Knight.glb", "tete": ["Rogue.glb", "Rogue_Head"],
		"cache": ["Knight_Helmet", "1H_Sword", "1H_Sword_Offhand", "2H_Sword", "Round_Shield", "Rectangle_Shield", "Spike_Shield"],
		"ajoute": {"masse": "handslot.r"},
		"couleurs": {"*": {Vector2i(3, 0): Color(0.84, 0.84, 0.82), Vector2i(7, 0): Color(0.8, 0.8, 0.79), Vector2i(2, 1): Color(0.93, 0.9, 0.82),
			Vector2i(4, 0): Color(0.82, 0.64, 0.27), Vector2i(7, 1): Color(0.82, 0.64, 0.27), Vector2i(6, 0): Color(0.76, 0.58, 0.25),
			Vector2i(0, 1): Color(0.92, 0.88, 0.78), Vector2i(5, 1): Color(0.9, 0.86, 0.76), Vector2i(3, 1): Color(0.8, 0.63, 0.28)},
			"Rogue_Head": {Vector2i(1, 0): Color(0.84, 0.66, 0.33)}},
		"clips": {"attaque": "1H_Melee_Attack_Chop", "tir": "Spellcast_Raise"}},
	"rodeur": {"modele": "Rogue.glb", "tete": ["Barbarian.glb", "Barbarian_Head"],
		"cache": ["Knife_Offhand", "1H_Crossbow", "2H_Crossbow", "Throwable"],
		"ajoute": {"arc": "handslot.r", "cheveux_roux": "head"},
		"couleurs": {"*": {Vector2i(0, 1): Color(0.33, 0.36, 0.2), Vector2i(1, 1): Color(0.36, 0.4, 0.21), Vector2i(3, 2): Color(0.42, 0.3, 0.2)},
			"Barbarian_Head": {Vector2i(1, 0): Color(0.66, 0.32, 0.15)}}, "seulement": {"Knife": ["attaque"]}, "sauf": {"arc": ["attaque"]},
		"clips": {"attaque": "1H_Melee_Attack_Slice_Diagonal", "tir": "1H_Ranged_Shoot"}},
	"occultiste": {"modele": "Mage.glb", "cache": ["Spellbook", "2H_Staff", "Mage_Hat"], "seulement": {"Spellbook_open": ["tir"]},
		"couleurs": {"*": {Vector2i(0, 1): Color(0.24, 0.17, 0.31), Vector2i(7, 1): Color(0.14, 0.11, 0.18), Vector2i(2, 1): Color(0.4, 0.16, 0.55),
			Vector2i(5, 0): Color(0.2, 0.15, 0.2), Vector2i(3, 2): Color(0.2, 0.16, 0.2), Vector2i(2, 2): Color(0.55, 0.25, 0.75),
			Vector2i(0, 0): Color(0.86, 0.79, 0.82), Vector2i(7, 2): Color(0.86, 0.79, 0.82)}},
		"clips": {"attaque": "1H_Melee_Attack_Stab", "tir": "Spellcast_Shoot"}},
}
const CLIPS_COMMUNS := {"repos": "Idle", "marche": "Walking_A", "touche": "Hit_A", "chute": "Death_A"}

var _vue: SubViewport
var _scene: Node3D


func _initialize() -> void:
	_travailler.call_deferred()


func _travailler() -> void:
	var args := OS.get_cmdline_user_args()
	var essai := args.has("--essai")
	_preparer_la_vue()
	for nom: String in PERSONNAGES:
		if args.is_empty() or args.has(nom) or (essai and args.size() == 1):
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
	var recul := Vector3(0, sin(deg_to_rad(PLONGEE)), cos(deg_to_rad(PLONGEE)))
	# Le sol sous les pieds tombe à Personnage3D.PIEDS de la hauteur de l'image.
	var haut := Vector3(0, cos(deg_to_rad(PLONGEE)), -sin(deg_to_rad(PLONGEE)))
	camera.position = recul * 10.0 + haut * CADRE * (Personnage3D.PIEDS - 0.5)
	camera.rotation.x = -deg_to_rad(PLONGEE)
	_vue.add_child(camera)
	_scene = Node3D.new()
	_vue.add_child(_scene)


func _rendre(nom: String, essai: bool) -> void:
	var recette: Dictionary = PERSONNAGES[nom]
	var modele := _ouvrir_le_modele(str(recette["modele"]))
	if modele == null:
		return
	_scene.add_child(modele)
	var os: Skeleton3D = modele.find_children("*", "Skeleton3D", true, false)[0]
	if recette.has("tete"):
		_changer_la_tete(os, recette["tete"])
	for objet: String in recette.get("ajoute", {}):
		var attache := BoneAttachment3D.new()
		attache.bone_name = str(recette["ajoute"][objet])
		os.add_child(attache)
		attache.add_child(_fabriquer(objet))
	for maille: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		maille.visible = not recette["cache"].has(str(maille.name))
		_habiller(maille, recette.get("couleurs", {}))
	var joueur: AnimationPlayer = modele.find_children("*", "AnimationPlayer", true, false)[0]
	joueur.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	modele.scale = recette.get("echelle", Vector3.ONE)

	var cote := Personnage3D.COTE
	var planche := Image.create_empty(cote * Personnage3D.colonnes(), cote * Personnage3D.DIRECTIONS.size(), false, Image.FORMAT_RGBA8)
	for d in Personnage3D.DIRECTIONS.size():
		# Le modèle regarde vers la caméra (sud) à 0° ; à l'écran, l'angle tourne dans l'autre sens.
		modele.rotation.y = PI / 2.0 - Personnage3D.DIRECTIONS[d]
		for animation: String in Personnage3D.ANIMATIONS:
			if essai and not animation in ["repos", "attaque", "tir"]:
				continue
			var colonne: int = Personnage3D.ANIMATIONS[animation][0]
			var nombre: int = Personnage3D.ANIMATIONS[animation][1]
			var boucle := animation == "marche"
			var clip: String = recette["clips"].get(animation, CLIPS_COMMUNS.get(animation, ""))
			_montrer_les_objets(modele, recette, animation)
			joueur.play(clip)
			var duree := joueur.get_animation(clip).length
			for i in nombre:
				# Une marche boucle : sa dernière image n'est pas la première. Les autres vont au bout.
				var part := float(i) / nombre if boucle or nombre == 1 else float(i) / (nombre - 1)
				joueur.seek(part * duree, true)
				_proportionner(os, modele, recette)
				_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
				await process_frame
				RenderingServer.force_draw(false)
				var image := _vue.get_texture().get_image()
				image.convert(Image.FORMAT_RGBA8)
				image.premultiply_alpha()
				image.resize(cote, cote, Image.INTERPOLATE_LANCZOS)
				_defaire_alpha(image)
				planche.blit_rect(image, Rect2i(0, 0, cote, cote), Vector2i(colonne + i, d) * cote)
	var sortie := "user://essai_%s.png" % nom if essai else SORTIE + nom + ".png"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SORTIE))
	planche.save_png(sortie)
	print(ProjectSettings.globalize_path(sortie))
	modele.free()


func _ouvrir_le_modele(fichier: String) -> Node3D:
	var document := GLTFDocument.new()
	var etat := GLTFState.new()
	var chemin := ProjectSettings.globalize_path(MODELES + fichier)
	if document.append_from_file(chemin, etat) != OK:
		push_error("Modèle illisible : " + chemin)
		return null
	return document.generate_scene(etat)


## Tous les modèles KayKit ont le même squelette : la tête d'un autre s'y pose telle quelle.
func _changer_la_tete(os: Skeleton3D, tete: Array) -> void:
	for maille in os.find_children("*_Head*", "MeshInstance3D", false, false):
		maille.free()
	var autre := _ouvrir_le_modele(str(tete[0]))
	var nouvelle: MeshInstance3D = autre.find_children(str(tete[1]), "MeshInstance3D", true, false)[0]
	nouvelle.owner = null
	nouvelle.get_parent().remove_child(nouvelle)
	os.add_child(nouvelle)
	nouvelle.skeleton = NodePath("..")
	autre.free()


func _montrer_les_objets(modele: Node, recette: Dictionary, animation: String) -> void:
	for regle: String in ["seulement", "sauf"]:
		for nom: String in recette.get(regle, {}):
			var dedans: bool = recette[regle][nom].has(animation)
			for objet: Node3D in modele.find_children(nom, "", true, false):
				objet.visible = dedans == (regle == "seulement")


## Les armes que les modèles n'ont pas : une masse, un arc, et des cheveux pour les têtes chauves.
func _fabriquer(objet: String) -> Node3D:
	var tout := Node3D.new()
	tout.name = objet
	match objet:
		"masse":
			_piece(tout, _baton(0.035, 0.75), Vector3(0, 0.25, 0), Color(0.42, 0.27, 0.16))
			_piece(tout, _boule(Vector3(0.13, 0.15, 0.13)), Vector3(0, 0.68, 0), Color(0.82, 0.64, 0.27))
			for k in 3:
				var ailette := BoxMesh.new()
				ailette.size = Vector3(0.34, 0.2, 0.05)
				_piece(tout, ailette, Vector3(0, 0.68, 0), Color(0.45, 0.47, 0.5)).rotation.y = PI * k / 3.0
		"cheveux_roux", "cheveux_bruns":
			var couleur := Color(0.66, 0.32, 0.15) if objet == "cheveux_roux" else Color(0.27, 0.2, 0.16)
			_piece(tout, _boule(Vector3(0.57, 0.44, 0.52)), Vector3(0, 0.6, -0.05), couleur)
			_piece(tout, _boule(Vector3(0.5, 0.42, 0.3)), Vector3(0, 0.3, -0.3), couleur)
		"arc":
			var avant := Vector3.ZERO
			for k in 13:
				var a := lerpf(-1.15, 1.15, k / 12.0)
				var point := Vector3(cos(a) * 0.55 - 0.5, sin(a) * 0.8, 0)
				if k > 0:
					_trait(tout, avant, point, 0.035, Color(0.5, 0.3, 0.15))
				avant = point
			_trait(tout, Vector3(cos(1.15) * 0.55 - 0.5, -sin(1.15) * 0.8, 0), avant, 0.01, Color(0.9, 0.87, 0.78))
	return tout


func _boule(rayons: Vector3) -> Mesh:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 12
	sphere.rings = 7
	var outil := SurfaceTool.new()
	outil.append_from(sphere, 0, Transform3D(Basis.from_scale(rayons), Vector3.ZERO))
	return outil.commit()


func _baton(rayon: float, longueur: float) -> CylinderMesh:
	var baton := CylinderMesh.new()
	baton.top_radius = rayon
	baton.bottom_radius = rayon
	baton.height = longueur
	baton.radial_segments = 8
	return baton


func _piece(parent: Node3D, forme: Mesh, place: Vector3, couleur: Color) -> MeshInstance3D:
	var maille := MeshInstance3D.new()
	maille.mesh = forme
	maille.set_meta("fabrique", true)
	maille.position = place
	var image := Image.create_empty(1, 1, false, Image.FORMAT_RGB8)
	image.fill(couleur)
	var matiere := StandardMaterial3D.new()
	matiere.albedo_texture = ImageTexture.create_from_image(image)
	forme.surface_set_material(0, matiere)
	parent.add_child(maille)
	return maille


func _trait(parent: Node3D, de: Vector3, vers: Vector3, rayon: float, couleur: Color) -> void:
	var piece := _piece(parent, _baton(rayon, de.distance_to(vers) + rayon), (de + vers) / 2.0, couleur)
	piece.quaternion = Quaternion(Vector3.UP, (vers - de).normalized())


## La palette du modèle, avec les cases changées : la nouvelle couleur garde le dégradé.
func _recolorer(texture: Texture2D, cases: Dictionary) -> Texture2D:
	if cases.is_empty():
		return texture
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGB8)
	var taille := image.get_size() / Vector2i(8, 4)
	for c: Vector2i in cases:
		var zone := Rect2i(c * taille, taille)
		var moyenne := 0.0
		for x in range(zone.position.x, zone.end.x):
			for y in range(zone.position.y, zone.end.y):
				moyenne += image.get_pixel(x, y).get_luminance()
		moyenne = maxf(0.02, moyenne / zone.get_area())
		for x in range(zone.position.x, zone.end.x):
			for y in range(zone.position.y, zone.end.y):
				var k := clampf(image.get_pixel(x, y).get_luminance() / moyenne, 0.55, 1.35)
				var n: Color = cases[c] * k
				image.set_pixel(x, y, Color(minf(n.r, 1), minf(n.g, 1), minf(n.b, 1)))
	image.clear_mipmaps()
	return ImageTexture.create_from_image(image)


func _habiller(maille: MeshInstance3D, couleurs: Dictionary) -> void:
	var cases: Dictionary = couleurs.get("*", {}).duplicate()
	cases.merge(couleurs.get(str(maille.name), {}), true)
	var d_ici := maille.has_meta("fabrique")
	for i in maille.mesh.get_surface_count():
		var origine := maille.mesh.surface_get_material(i) as BaseMaterial3D
		var peinture := ShaderMaterial.new()
		peinture.shader = load("res://outils/personnage_encre.gdshader")
		peinture.set_shader_parameter("couleurs", origine.albedo_texture if d_ici else _recolorer(origine.albedo_texture, cases))
		peinture.set_shader_parameter("bruit", load("res://images/combat/sols/bruit.png") if ResourceLoader.exists("res://images/combat/sols/bruit.png") else load("res://images/combat/sols/bruit.webp"))
		var trait_encre := ShaderMaterial.new()
		trait_encre.shader = load("res://outils/personnage_trait.gdshader")
		peinture.next_pass = trait_encre
		maille.set_surface_override_material(i, peinture)


## Tête plus petite, jambes et bras plus longs ; le corps remonte pour garder les pieds au sol.
func _proportionner(os: Skeleton3D, modele: Node3D, recette: Dictionary) -> void:
	for i in os.get_bone_count():
		os.set_bone_pose_scale(i, Vector3.ONE)
	os.force_update_all_bone_transforms()
	var avant := _pied_le_plus_bas(os)
	for nom in ["upperleg.l", "upperleg.r"]:
		_etirer(os, nom, recette.get("jambes", JAMBES))
	for nom in ["upperarm.l", "upperarm.r"]:
		_etirer(os, nom, BRAS)
	var tete := os.find_bone("head")
	os.set_bone_pose_scale(tete, Vector3.ONE * float(recette.get("tete_taille", TETE)))
	os.force_update_all_bone_transforms()
	modele.position.y = (avant - _pied_le_plus_bas(os)) * modele.scale.y


## Allonge un os et le suivant en écartant les articulations, sans grossir pieds ni mains.
func _etirer(os: Skeleton3D, nom: String, facteur: float) -> void:
	var haut := os.find_bone(nom)
	os.set_bone_pose_scale(haut, Vector3(1, facteur, 1))
	for enfant in os.get_bone_children(haut):
		os.set_bone_pose_scale(enfant, Vector3.ONE)


func _pied_le_plus_bas(os: Skeleton3D) -> float:
	return minf(os.get_bone_global_pose(os.find_bone("foot.l")).origin.y, os.get_bone_global_pose(os.find_bone("foot.r")).origin.y)


## Le rendu réduit est prémultiplié : le jeu attend des couleurs pleines sous un bord transparent.
func _defaire_alpha(image: Image) -> void:
	var octets := image.get_data()
	for i in range(0, octets.size(), 4):
		var a := octets[i + 3]
		if a > 0 and a < 255:
			for k in 3:
				octets[i + k] = mini(255, octets[i + k] * 255 / a)
	image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, octets)
