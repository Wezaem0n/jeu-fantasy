class_name EffetDeCombat
extends MultiMeshInstance2D
## Un effet en particules du combat (coup, sort, impact, disparition), en cases. Tout le
## mouvement est dans effet_de_combat.gdshader : ici, on ne fait qu'avancer le temps.
## L'effet s'efface tout seul ; il ne retient jamais la partie.

## Geste → [numéro dans le shader, nombre de grains, durée en secondes].
const GESTES := {
	&"taillade": [0, 900, 0.5], &"griffes": [1, 600, 0.45], &"vol": [2, 480, 0.34], &"impact": [3, 300, 0.55],
	&"charge": [4, 200, 0.38], &"aura": [5, 320, 0.95], &"disparition": [6, 1156, 1.0],
}
## Type de dégâts → [couleur claire, couleur vive, poids, allongement, ligne brisée].
const MAGIES := {
	"arme": [Color(1.0, 0.98, 0.9), Color(0.98, 0.7, 0.32), 0.7, 1.6, 0.0],
	"griffes": [Color(1.0, 0.86, 0.78), Color(0.85, 0.12, 0.1), 0.5, 1.6, 0.0],
	"feu": [Color(1.0, 0.93, 0.55), Color(1.0, 0.33, 0.06), -0.8, 1.0, 0.0],
	"froid": [Color(0.95, 1.0, 1.0), Color(0.35, 0.72, 1.0), 0.9, 2.6, 0.0],
	"foudre": [Color(1.0, 1.0, 0.92), Color(0.5, 0.6, 1.0), 0.0, 2.2, 1.0],
	"tonnerre": [Color(0.96, 0.96, 1.0), Color(0.55, 0.58, 0.8), 0.0, 1.8, 0.0],
	"acide": [Color(0.94, 1.0, 0.5), Color(0.5, 0.8, 0.08), 1.2, 1.0, 0.0],
	"poison": [Color(0.8, 1.0, 0.55), Color(0.25, 0.62, 0.2), -0.3, 1.0, 0.0],
	"necrotique": [Color(0.72, 0.95, 0.62), Color(0.28, 0.08, 0.36), -0.5, 1.0, 0.0],
	"radiant": [Color(1.0, 1.0, 0.88), Color(1.0, 0.78, 0.2), -1.1, 2.2, 0.0],
	"force": [Color(1.0, 0.9, 1.0), Color(0.68, 0.28, 1.0), 0.0, 1.8, 0.0],
	"psychique": [Color(1.0, 0.86, 0.96), Color(0.95, 0.25, 0.65), -0.3, 1.0, 0.0],
	"soin": [Color(1.0, 1.0, 0.75), Color(0.35, 0.85, 0.4), -0.6, 1.0, 0.0],
}
const PHYSIQUES := ["tranchant", "perforant", "contondant"]
## Loin autour de l'effet, en cases : au-delà, rien n'est dessiné.
const PORTEE_DU_DESSIN := 40.0

## Une nuée par nombre de grains, partagée entre les effets.
static var _nuees: Dictionary = {}

var _attente := 0.0
var _duree := 1.0
var _temps := 0.0


## donnees : {geste, place, vers, magie, taille, attente, teinte, portrait}, voir SceneDeCombat.effet.
static func creer(donnees: Dictionary) -> EffetDeCombat:
	var e := EffetDeCombat.new()
	var geste: Array = GESTES[donnees["geste"]]
	var magie: Array = MAGIES[famille(str(donnees.get("magie", "arme")))]
	# Une lame prend la lumière du héros qui la tient.
	var teinte: Variant = donnees.get("teinte") if famille(str(donnees.get("magie", "arme"))) == "arme" else null
	e.position = donnees["place"]
	e._attente = float(donnees.get("attente", 0.0))
	e._duree = float(geste[2])
	e.multimesh = _nuee(int(geste[1]))
	var matiere := ShaderMaterial.new()
	matiere.shader = preload("res://scripts/ecrans/effet_de_combat.gdshader")
	var reglages := {"geste": geste[0], "nombre": float(geste[1]), "part": 0.0, "vers": donnees.get("vers", Vector2.RIGHT),
		"taille": donnees.get("taille", 1.0), "clair": magie[0], "vif": teinte if teinte is Color else magie[1], "poids": magie[2], "allonge": magie[3],
		"brise": magie[4], "portrait": donnees.get("portrait")}
	for nom: String in reglages:
		matiere.set_shader_parameter(nom, reglages[nom])
	e.material = matiere
	e.visible = e._attente <= 0.0
	RenderingServer.canvas_item_set_custom_rect(e.get_canvas_item(), true,
		Rect2(-Vector2.ONE * PORTEE_DU_DESSIN, Vector2.ONE * 2.0 * PORTEE_DU_DESSIN))
	return e


## Les trois types physiques ont les mêmes étincelles d'acier.
static func famille(type_degats: String) -> String:
	if type_degats in PHYSIQUES:
		return "arme"
	return type_degats if MAGIES.has(type_degats) else "force"


static func _nuee(nombre: int) -> MultiMesh:
	if not _nuees.has(nombre):
		var nuee := MultiMesh.new()
		nuee.mesh = QuadMesh.new()
		nuee.instance_count = nombre
		for i in nombre:
			nuee.set_instance_transform_2d(i, Transform2D.IDENTITY)
		_nuees[nombre] = nuee
	return _nuees[nombre]


func _process(delta: float) -> void:
	if _attente > 0.0:
		_attente -= delta
		if _attente > 0.0:
			return
		visible = true
	_temps += delta
	if _temps >= _duree:
		queue_free()
		return
	(material as ShaderMaterial).set_shader_parameter("part", _temps / _duree)
