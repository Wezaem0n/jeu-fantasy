class_name GrilleEssai
extends GrillePlan
## Grille d'essai pour les tests du combat, en attendant le choix de la grille (2.2) :
## un rectangle sans obstacle, 8 voisins, chaque pas coûte 1, distance = le plus grand
## écart. Ce n'est PAS la règle du jeu (ni 1-2-1, ni hexagones) : seulement de quoi
## vérifier le moteur indépendamment de la géométrie.

var largeur: int = 30
var hauteur: int = 30
## Cases bloquées (murs), pour tester la ligne de vue et les chemins.
var murs: Dictionary = {}


func _init(largeur_plan: int = 30, hauteur_plan: int = 30) -> void:
	largeur = largeur_plan
	hauteur = hauteur_plan


func contient(case: Vector2i) -> bool:
	return case.x >= 0 and case.y >= 0 and case.x < largeur and case.y < hauteur


func est_au_bord(case: Vector2i) -> bool:
	return case.x == 0 or case.y == 0 or case.x == largeur - 1 or case.y == hauteur - 1


func distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func voisins(case: Vector2i) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var voisin := case + Vector2i(dx, dy)
			if (dx != 0 or dy != 0) and contient(voisin) and not murs.has(voisin):
				liste.append(voisin)
	return liste


func cout_du_pas(_de: Vector2i, vers: Vector2i, _diagonales_faites: int) -> int:
	return -1 if murs.has(vers) or not contient(vers) else 1


func ligne_de_vue(a: Vector2i, b: Vector2i) -> bool:
	# Tracé simple case par case : un mur sur le chemin coupe la vue.
	var pas := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in range(1, pas):
		var t := float(i) / pas
		var case := Vector2i(roundi(lerpf(a.x, b.x, t)), roundi(lerpf(a.y, b.y, t)))
		if murs.has(case):
			return false
	return true


func cases_de_zone(forme: String, origine: Vector2i, taille: int, _direction: Vector2i) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	match forme:
		"sphere", "cylindre", "aura":
			for y in range(origine.y - taille, origine.y + taille + 1):
				for x in range(origine.x - taille, origine.x + taille + 1):
					if contient(Vector2i(x, y)):
						liste.append(Vector2i(x, y))
		"cible", "":
			liste.append(origine)
	return liste


## Comme le moteur de référence : le joueur en ligne 3, les monstres « ecart » lignes
## plus bas, sur deux lignes en quinconce, au milieu du plan.
func cases_de_depart(camp: int, nombre: int, ecart: int) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for i in nombre:
		var x := largeur / 2 - nombre / 2 + i
		liste.append(Vector2i(x, 3) if camp == 0 else Vector2i(x, 3 + ecart + i % 2))
	return liste
