class_name Personnage3D
extends RefCounted
## Les planches des personnages 3D (res://images/personnages/) : quelle image montrer selon
## l'animation, le temps et la direction. Les planches sont photographiées d'avance à partir
## des modèles 3D (outils/rendre_personnages_cli.gd) : à l'écran, un personnage ne coûte
## qu'une image, comme un pion.

const DOSSIER := "res://images/personnages/"
## Côté d'une image de la planche, en pixels, et hauteur des pieds dans l'image (part).
const COTE := 256
const PIEDS := 0.74
## Directions des lignes de la planche, en radians à l'écran (0 = droite, sens horaire).
const DIRECTIONS: Array[float] = [0.0, PI / 4, PI / 2, 3 * PI / 4, PI, 5 * PI / 4, 3 * PI / 2, 7 * PI / 4]
const SUD := 2
## Animation → [première colonne, nombre d'images, durée en secondes].
const ANIMATIONS := {
	"repos": [0, 1, 0.0], "marche": [1, 16, 0.64], "attaque": [17, 10, 0.7],
	"touche": [27, 3, 0.3], "chute": [30, 6, 0.7], "tir": [36, 8, 0.7],
}

## Côté de l'image dessinée pour un personnage haut d'une unité (il n'en remplit que la moitié).
const COTE_POUR_UN := 2.05
const PLANCHES_DES_CLASSES := {
	&"classes-guerrier": "guerrier", &"classes-magicien": "magicien", &"classes-roublard": "roublard",
	&"classes-clerc": "clerc", &"classes-rodeur": "rodeur", &"classes-occultiste-warlock": "occultiste",
}
## Planches propres à une espèce : « espèce/classe », prioritaires sur celle de la classe.
const PLANCHES_D_ESPECE := {"especes-nain/classes-guerrier": "guerrier_nain"}
## La lumière de chaque héros (« feu » de modeles_3d/braise/sculpter.py) : elle teinte ses coups d'arme.
const LUMIERES := {
	"guerrier": Color(1.0, 0.45, 0.1), "guerrier_nain": Color(1.0, 0.25, 0.15), "magicien": Color(0.25, 0.6, 1.0),
	"roublard": Color(0.1, 0.9, 0.75), "clerc": Color(1.0, 0.8, 0.25), "rodeur": Color(0.5, 0.95, 0.2),
	"occultiste": Color(0.75, 0.3, 1.0),
}

static var _planches: Dictionary = {}


## Le nom de la planche d'un héros, ou "".
static func nom_de_planche(p: Personnage) -> String:
	return PLANCHES_D_ESPECE.get("%s/%s" % [p.espece, p.classe], PLANCHES_DES_CLASSES.get(p.classe, "")) if p else ""


## La planche d'un héros, ou null s'il n'en a pas encore : le pion rond reste alors.
static func planche_de(p: Personnage) -> Texture2D:
	var nom := nom_de_planche(p)
	if nom.is_empty():
		return null
	if not _planches.has(nom):
		var chemin := DOSSIER + nom + ".png"
		_planches[nom] = load(chemin) if ResourceLoader.exists(chemin) else null
	return _planches[nom]


## Dessine un personnage debout sur « pieds » (le milieu entre ses deux semelles), haut de « hauteur » pixels.
static func dessiner(calque: CanvasItem, planche: Texture2D, pieds: Vector2, hauteur: float, image: int, ligne: int, teinte := Color.WHITE) -> void:
	var cote := hauteur * COTE_POUR_UN
	calque.draw_texture_rect_region(planche, Rect2(pieds - Vector2(cote * 0.5, cote * (PIEDS + 0.03)), Vector2(cote, cote)),
		Rect2(Vector2(image, ligne) * COTE, Vector2(COTE, COTE)), teinte)


## L'ombre au sol et le cercle du camp sous les pieds.
static func dessiner_socle(calque: CanvasItem, pieds: Vector2, rayon: float, anneau: Color, force := 1.0) -> void:
	calque.draw_set_transform(pieds + Vector2(rayon * 0.12, rayon * 0.05), 0.0, Vector2(1.0, 0.58))
	calque.draw_circle(Vector2.ZERO, rayon, Color(0.04, 0.03, 0.06, 0.42 * force), true, -1.0, true)
	calque.draw_set_transform(pieds, 0.0, Vector2(1.0, 0.58))
	calque.draw_arc(Vector2.ZERO, rayon, 0, TAU, 40, Color(anneau, anneau.a * force), maxf(1.5, rayon * 0.12), true)
	calque.draw_set_transform(Vector2.ZERO)


static func colonnes() -> int:
	return 44


## La ligne de la planche la plus proche d'un déplacement à l'écran.
static func direction(vers: Vector2) -> int:
	if vers.is_zero_approx():
		return SUD
	return posmod(roundi(vers.angle() / (PI / 4)), 8)


## L'image à montrer « temps » secondes après le début. La marche boucle, le reste s'arrête à la fin.
static func image_a(animation: String, temps: float) -> int:
	var a: Array = ANIMATIONS[animation]
	if a[1] == 1:
		return a[0]
	var i := int(temps / a[2] * a[1])
	return a[0] + (posmod(i, a[1]) if animation == "marche" else clampi(i, 0, a[1] - 1))
