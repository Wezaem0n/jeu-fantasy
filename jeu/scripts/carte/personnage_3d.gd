class_name Personnage3D
extends RefCounted
## Les planches des personnages 3D (res://images/personnages/) : quelle image montrer selon
## l'animation, le temps et la direction. Les planches sont photographiées d'avance à partir
## des modèles 3D (modeles_3d/vivant/) : à l'écran, un personnage ne coûte
## qu'une image, comme un pion.

const DOSSIER := "res://images/personnages/"
## Directions des lignes de la planche, en radians à l'écran (0 = droite, sens horaire).
const DIRECTIONS: Array[float] = [0.0, PI / 4, PI / 2, 3 * PI / 4, PI, 5 * PI / 4, 3 * PI / 2, 7 * PI / 4]
const SUD := 2
## Animation → [première colonne, nombre d'images, durée en secondes].
const ANIMATIONS := {
	"repos": [0, 12, 2.5], "marche": [12, 16, 0.7], "attaque": [28, 14, 0.85],
	"touche": [42, 5, 0.4], "chute": [47, 12, 1.0], "tir": [59, 12, 0.8],
}
## Ce qu'un personnage avance pendant un cycle de marche (deux pas), en parts de la hauteur de dessin :
## ses pieds ne glissent pas sur le sol. Chaque planche donne la sienne : un nain fait de plus petits pas.
const FOULEE := 1.14
## Côté du cadre de dessin pour un personnage haut d'une unité (il n'en remplit que la moitié).
const COTE_POUR_UN := 2.05
const PLANCHES_DES_CLASSES := {
	&"classes-guerrier": "guerrier", &"classes-magicien": "magicien", &"classes-roublard": "roublard",
	&"classes-clerc": "clerc", &"classes-rodeur": "rodeur", &"classes-occultiste-warlock": "occultiste",
}
## Planches propres à une espèce : « espèce/classe », prioritaires sur celle de la classe.
const PLANCHES_D_ESPECE := {"especes-nain/classes-guerrier": "guerrier_nain"}
## La lumière de chaque héros : elle teinte ses coups d'arme.
const LUMIERES := {
	"guerrier": Color(1.0, 0.84, 0.58), "guerrier_nain": Color(0.62, 0.82, 1.0), "magicien": Color(0.35, 0.65, 1.0),
	"roublard": Color(0.6, 0.95, 0.65), "clerc": Color(1.0, 0.8, 0.25), "rodeur": Color(0.75, 0.92, 0.4),
	"occultiste": Color(0.72, 0.42, 1.0),
}

static var _planches: Dictionary = {}
## Planche → sa découpe : le côté du cadre, et pour chaque image [x, y, largeur, hauteur, décalage x, y].
static var _decoupes: Dictionary = {}


## Le nom de la planche d'un héros, ou "".
static func nom_de_planche(p: Personnage) -> String:
	return PLANCHES_D_ESPECE.get("%s/%s" % [p.espece, p.classe], PLANCHES_DES_CLASSES.get(p.classe, "")) if p else ""


## La planche d'un héros, ou null s'il n'en a pas encore : le pion rond reste alors.
static func planche_de(p: Personnage) -> Texture2D:
	var nom := nom_de_planche(p)
	if nom.is_empty():
		return null
	if not _planches.has(nom):
		var chemin := DOSSIER + nom + ".webp"
		_planches[nom] = load(chemin) if ResourceLoader.exists(chemin) else null
	return _planches[nom]


## Où se trouve chaque image dans la planche (le fichier .json à côté de l'image).
static func decoupe(planche: Texture2D) -> Dictionary:
	if not _decoupes.has(planche):
		_decoupes[planche] = JSON.parse_string(FileAccess.get_file_as_string(planche.resource_path.get_basename() + ".json"))
	return _decoupes[planche]


## Dessine un personnage debout sur « pieds » (le milieu entre ses deux semelles), haut de « hauteur » pixels.
static func dessiner(calque: CanvasItem, planche: Texture2D, pieds: Vector2, hauteur: float, image: int, ligne: int, teinte := Color.WHITE) -> void:
	var d := decoupe(planche)
	var r: Array = d["images"][ligne * colonnes() + image]
	var echelle: float = hauteur * COTE_POUR_UN / d["cote"]
	calque.draw_texture_rect_region(planche, Rect2(pieds + Vector2(r[4], r[5]) * echelle, Vector2(r[2], r[3]) * echelle),
		Rect2(r[0], r[1], r[2], r[3]), teinte)


## L'ombre au sol et le cercle du camp sous les pieds.
static func dessiner_socle(calque: CanvasItem, pieds: Vector2, rayon: float, anneau: Color, force := 1.0) -> void:
	calque.draw_set_transform(pieds + Vector2(rayon * 0.12, rayon * 0.05), 0.0, Vector2(1.0, 0.58))
	calque.draw_circle(Vector2.ZERO, rayon, Color(0.04, 0.03, 0.06, 0.42 * force), true, -1.0, true)
	calque.draw_set_transform(pieds, 0.0, Vector2(1.0, 0.58))
	calque.draw_arc(Vector2.ZERO, rayon, 0, TAU, 40, Color(anneau, anneau.a * force), maxf(1.5, rayon * 0.12), true)
	calque.draw_set_transform(Vector2.ZERO)


static func colonnes() -> int:
	return 71


## La ligne de la planche la plus proche d'un déplacement à l'écran.
static func direction(vers: Vector2) -> int:
	if vers.is_zero_approx():
		return SUD
	return posmod(roundi(vers.angle() / (PI / 4)), 8)


## L'image à montrer « temps » secondes après le début. Le repos et la marche bouclent, le reste s'arrête à la fin.
static func image_a(animation: String, temps: float) -> int:
	var a: Array = ANIMATIONS[animation]
	var i := int(temps / a[2] * a[1])
	return a[0] + (posmod(i, a[1]) if animation in ["repos", "marche"] else clampi(i, 0, a[1] - 1))


## Le temps de marche qui correspond à un trajet, pour ce personnage dessiné à cette hauteur.
static func temps_de_marche(planche: Texture2D, distance: float, hauteur: float) -> float:
	var foulee: float = decoupe(planche).get("foulee", FOULEE) if planche else FOULEE
	return distance / (hauteur * foulee) * ANIMATIONS["marche"][2]
