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

const PERSONNAGES := {
	"guerrier": {"modele": "Knight.glb", "cache": ["1H_Sword_Offhand", "2H_Sword",
		"Badge_Shield", "Rectangle_Shield", "Spike_Shield"],
		"clips": {"repos": "Idle", "marche": "Walking_A", "attaque": "1H_Melee_Attack_Slice_Diagonal", "touche": "Hit_A", "chute": "Death_A"}},
	"magicien": {"modele": "Mage.glb", "cache": ["Spellbook", "Spellbook_open", "1H_Wand"],
		"clips": {"repos": "Idle", "marche": "Walking_A", "attaque": "Spellcast_Raise", "touche": "Hit_A", "chute": "Death_A"}},
}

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
	var document := GLTFDocument.new()
	var etat := GLTFState.new()
	var chemin := ProjectSettings.globalize_path(MODELES + str(recette["modele"]))
	if document.append_from_file(chemin, etat) != OK:
		push_error("Modèle illisible : " + chemin)
		return
	var modele := document.generate_scene(etat)
	_scene.add_child(modele)
	for maille: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		if essai:
			print(nom, " : ", maille.name, " (", maille.get_parent().name, ")")
		maille.visible = not recette["cache"].has(str(maille.name))
		_habiller(maille)
	var os: Skeleton3D = modele.find_children("*", "Skeleton3D", true, false)[0]
	var joueur: AnimationPlayer = modele.find_children("*", "AnimationPlayer", true, false)[0]
	joueur.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	var cote := Personnage3D.COTE
	var planche := Image.create_empty(cote * Personnage3D.colonnes(), cote * Personnage3D.DIRECTIONS.size(), false, Image.FORMAT_RGBA8)
	for d in Personnage3D.DIRECTIONS.size():
		# Le modèle regarde vers la caméra (sud) à 0° ; à l'écran, l'angle tourne dans l'autre sens.
		modele.rotation.y = PI / 2.0 - Personnage3D.DIRECTIONS[d]
		for animation: String in Personnage3D.ANIMATIONS:
			if essai and not animation in ["repos", "attaque"]:
				continue
			var colonne: int = Personnage3D.ANIMATIONS[animation][0]
			var nombre: int = Personnage3D.ANIMATIONS[animation][1]
			var boucle := animation == "marche"
			var clip: String = recette["clips"][animation]
			joueur.play(clip)
			var duree := joueur.get_animation(clip).length
			for i in nombre:
				# Une marche boucle : sa dernière image n'est pas la première. Les autres vont au bout.
				var part := float(i) / nombre if boucle or nombre == 1 else float(i) / (nombre - 1)
				joueur.seek(part * duree, true)
				_proportionner(os, modele)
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


func _habiller(maille: MeshInstance3D) -> void:
	for i in maille.mesh.get_surface_count():
		var origine := maille.mesh.surface_get_material(i) as BaseMaterial3D
		var peinture := ShaderMaterial.new()
		peinture.shader = load("res://outils/personnage_encre.gdshader")
		peinture.set_shader_parameter("couleurs", origine.albedo_texture)
		peinture.set_shader_parameter("bruit", load("res://images/combat/sols/bruit.png") if ResourceLoader.exists("res://images/combat/sols/bruit.png") else load("res://images/combat/sols/bruit.webp"))
		var trait_encre := ShaderMaterial.new()
		trait_encre.shader = load("res://outils/personnage_trait.gdshader")
		peinture.next_pass = trait_encre
		maille.set_surface_override_material(i, peinture)


## Tête plus petite, jambes et bras plus longs ; le corps remonte pour garder les pieds au sol.
func _proportionner(os: Skeleton3D, modele: Node3D) -> void:
	for i in os.get_bone_count():
		os.set_bone_pose_scale(i, Vector3.ONE)
	os.force_update_all_bone_transforms()
	var avant := _pied_le_plus_bas(os)
	for nom in ["upperleg.l", "upperleg.r"]:
		_etirer(os, nom, JAMBES)
	for nom in ["upperarm.l", "upperarm.r"]:
		_etirer(os, nom, BRAS)
	var tete := os.find_bone("head")
	os.set_bone_pose_scale(tete, Vector3.ONE * TETE)
	os.force_update_all_bone_transforms()
	modele.position.y = avant - _pied_le_plus_bas(os)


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
