class_name RegleReussite
extends RefCounted
## La formule unique de réussite et les dégâts (Règles du jeu, « Réussir une action », Validé).
##
## Chance = (21 − (défense − bonus)) × 5 %, bornée de 1 à 99 %. Avantage : on tire deux
## fois et on garde le meilleur (1 − (1 − p)²) ; désavantage : le pire (p²). Le jeu
## affiche ce pourcentage, puis tire un d100 : réussi si le dé ≤ la chance.

const CHANCE_CRITIQUE: int = 5 ## % des coups qui touchent (Validé)


## La chance de réussite en %, de 1 à 99. avantage : +1, 0 ou −1 (déjà annulés entre eux).
static func chance(bonus: int, defense: int, avantage: int = 0) -> int:
	var p := clampf((21.0 - float(defense - bonus)) / 20.0, 0.01, 0.99)
	if avantage > 0:
		p = 1.0 - (1.0 - p) * (1.0 - p)
	elif avantage < 0:
		p = p * p
	return clampi(roundi(p * 100.0), 1, 99)


## Avantages et désavantages ne se cumulent pas et s'annulent (Validé).
static func combiner(avantages: int, desavantages: int) -> int:
	return signi(int(avantages > 0) - int(desavantages > 0))


## Bonus de maîtrise D&D (+2 au niveau 1, +3 au 5…). Un niveau D&D = un rang de 5 niveaux de jeu.
static func maitrise(niveau_jeu: int) -> int:
	return 2 + (niveau_dnd(niveau_jeu) - 1) / 4


static func niveau_dnd(niveau_jeu: int) -> int:
	return (maxi(niveau_jeu, 1) - 1) / 5 + 1


## Jette des dégâts. Critique : les dés sont doublés, pas le bonus (Validé).
## Qualité de l'arme (Validé) : « mediocre » minimum 1, « ordinaire » moitié du maximum − 1,
## « superieure » moitié du maximum + 1 (sur les dés) ; « » = pas de minimum (monstres, sorts).
static func degats(flux: FluxHasard, des_degats: Vector3i, critique: bool = false, qualite: String = "") -> int:
	var nombre := des_degats.x * (2 if critique else 1)
	var total := flux.des(nombre, des_degats.y)
	var maximum := des_degats.x * des_degats.y
	match qualite:
		"ordinaire":
			total = maxi(total, maximum / 2 - 1)
		"superieure":
			total = maxi(total, maximum / 2 + 1)
	return maxi(1, total + des_degats.z) if des_degats.x > 0 else maxi(0, des_degats.z)


## Des dés (nombre, faces, bonus) depuis le minimum et le maximum d'une fiche, quand
## la fiche ne les écrit pas : le plus petit nombre de dés D&D qui donne ces bornes.
static func des_depuis_bornes(minimum: int, maximum: int) -> Vector3i:
	for nombre in range(1, 13):
		for faces in [4, 6, 8, 10, 12, 20]:
			var bonus := minimum - nombre
			if nombre * faces + bonus == maximum:
				return Vector3i(nombre, faces, bonus)
	return Vector3i(0, 0, (minimum + maximum) / 2)


## Lit « 1d8+2 » (ou « 2d6 », « 1d4 - 1 ») dans un texte, sinon Vector3i.ZERO.
static func des_depuis_texte(texte: String) -> Vector3i:
	var lecteur := RegEx.create_from_string("(\\d+)\\s*d\\s*(\\d+)\\s*(?:([+-])\\s*(\\d+))?")
	var trouve := lecteur.search(texte)
	if trouve == null:
		return Vector3i.ZERO
	var bonus := trouve.get_string(4).to_int() if trouve.get_string(4) != "" else 0
	if trouve.get_string(3) == "-":
		bonus = -bonus
	return Vector3i(trouve.get_string(1).to_int(), trouve.get_string(2).to_int(), bonus)
