class_name GrillePlan
extends RefCounted
## Ce que le combat demande à la grille du plan, sans savoir si elle est en carrés
## ou en hexagones (choix d'Alexandre en attente, tâche 2.2 de [02]).
##
## Le moteur de combat ne fait jamais de géométrie lui-même : il passe par ces
## fonctions. La grille retenue en héritera ; en attendant, les tests utilisent une
## grille d'essai (test/outils/grille_essai.gd).
## Les distances et les tailles de zone sont en cases de 1,5 m.


## Vrai si la case est sur le plan.
func contient(_case: Vector2i) -> bool:
	push_error("GrillePlan.contient() à définir par la grille retenue")
	return false


## Vrai si la case est un bord du plan : en finissant son déplacement là, on peut sortir (fuir).
func est_au_bord(_case: Vector2i) -> bool:
	push_error("GrillePlan.est_au_bord() à définir par la grille retenue")
	return false


## Distance en cases, celle des portées et des zones.
func distance(_a: Vector2i, _b: Vector2i) -> int:
	push_error("GrillePlan.distance() à définir par la grille retenue")
	return 0


## Les cases où l'on peut aller en un pas depuis cette case (sans tenir compte des créatures).
func voisins(_case: Vector2i) -> Array[Vector2i]:
	push_error("GrillePlan.voisins() à définir par la grille retenue")
	return []


## Le coût en cases de déplacement d'un pas, sachant combien de pas en diagonale
## ont déjà été faits pendant ce déplacement (pour une règle comme 1-2-1). −1 si impossible.
func cout_du_pas(_de: Vector2i, _vers: Vector2i, _diagonales_faites: int) -> int:
	push_error("GrillePlan.cout_du_pas() à définir par la grille retenue")
	return -1


## Vrai si ce pas compte comme une diagonale (sert à cout_du_pas).
func est_diagonale(_de: Vector2i, _vers: Vector2i) -> bool:
	return false


## Vrai si on voit la case b depuis la case a.
func ligne_de_vue(_a: Vector2i, _b: Vector2i) -> bool:
	push_error("GrillePlan.ligne_de_vue() à définir par la grille retenue")
	return false


## Bonus d'abri de la cible en b vue depuis a : 0, 2 (demi) ou 5 (trois quarts).
func abri(_a: Vector2i, _b: Vector2i) -> int:
	return 0


## Les cases touchées par une zone : forme (sphere, cube, cone, ligne…), point d'origine,
## taille (rayon, côté ou longueur en cases) et direction (case visée, pour cône et ligne).
func cases_de_zone(_forme: String, _origine: Vector2i, _taille: int, _direction: Vector2i) -> Array[Vector2i]:
	push_error("GrillePlan.cases_de_zone() à définir par la grille retenue")
	return []


## Les cases de départ d'un camp (0 = le joueur, 1 = les monstres), « nombre » cases
## libres, les deux camps séparés d'environ « ecart » cases. Le plan créé pour la case
## (biome, structure) choisira plus tard ; en attendant, la grille décide.
func cases_de_depart(_camp: int, _nombre: int, _ecart: int) -> Array[Vector2i]:
	push_error("GrillePlan.cases_de_depart() à définir par la grille retenue")
	return []
