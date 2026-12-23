class_name GrillePlan
extends RefCounted
## Ce que le combat demande à la grille du plan. Le moteur de combat ne fait jamais
## de géométrie lui-même : il passe par ces fonctions.
## La grille retenue est GrilleCarree (cases carrées de 1,5 m, diagonales 1-2-1,
## Validé par Alexandre le 1er décembre).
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


## Tous les pas permis depuis la case à une créature d'une case : [état suivant, coût], où
## l'état est Vector3i(x, y, parité des diagonales déjà faites). Même ordre que voisins().
func pas_depuis(case: Vector2i, parite: int) -> Array:
	var liste: Array = []
	for voisin in voisins(case):
		var cout := cout_du_pas(case, voisin, parite)
		if cout >= 0:
			liste.append([Vector3i(voisin.x, voisin.y, (parite + int(est_diagonale(case, voisin))) % 2), cout])
	return liste


## Vrai si on voit la case b depuis la case a.
func ligne_de_vue(_a: Vector2i, _b: Vector2i) -> bool:
	push_error("GrillePlan.ligne_de_vue() à définir par la grille retenue")
	return false


const DEMI_ABRI := 2
const TROIS_QUARTS := 5
## Abri total : on ne peut pas viser.
const ABRI_TOTAL := 100


## Bonus d'abri de la cible en b vue depuis a : 0, DEMI_ABRI, TROIS_QUARTS, ou
## ABRI_TOTAL quand on ne la voit pas.
func abri(_a: Vector2i, _b: Vector2i) -> int:
	return 0


## Les cases touchées par une zone : forme (sphere, cube, cone, ligne…), point d'origine,
## taille (rayon, côté ou longueur en cases) et direction (case visée, pour cône et ligne).
func cases_de_zone(_forme: String, _origine: Vector2i, _taille: int, _direction: Vector2i) -> Array[Vector2i]:
	push_error("GrillePlan.cases_de_zone() à définir par la grille retenue")
	return []


## Vrai si la case gêne la ligne tracée du centre de a au centre de b (une créature
## dans cette case donne alors un demi-abri, D&D).
func gene_la_ligne(_a: Vector2i, _b: Vector2i, _case: Vector2i) -> bool:
	return false


## Les cases de départ d'un camp (0 = le joueur, 1 = les monstres) : une case (le coin
## haut-gauche) par créature, d'après leurs tailles (1 = une case, 2 = 2 × 2…), les
## deux camps séparés d'environ « ecart » cases.
func cases_de_depart(_camp: int, _tailles: Array, _ecart: int) -> Array[Vector2i]:
	push_error("GrillePlan.cases_de_depart() à définir par la grille retenue")
	return []
