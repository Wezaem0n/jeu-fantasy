class_name OrdreMarcher
extends Ordre
## Marcher sur la carte du monde pendant 1 action (Règles du jeu, « Le temps et la carte ») :
## 1 case = 3 km, 8 cases par jour, soit 2 points de marche par action (Validé) ;
## chaque case coûte le « cout_deplacement » de son type dans la fiche Environnement
## (terrain difficile = 2, D&D).
##
## Le chemin donné peut être plus long : le groupe avance tant que ses 2 points le
## permettent. Une case plus chère que 2 (Pic : 5) prend une action entière si c'est le
## premier pas (Provisoire, fil [06]). Allures prudente et rapide : plus tard.
##
## Entrer sur une case où vit un groupe de monstres arrête la marche : c'est la
## rencontre, qui se joue dans la même action (OrdreCombattre sur ce groupe ne coûte
## alors rien de plus ; Proposé, [01] : une rencontre consomme l'action en cours).

const POINTS_PAR_ACTION: int = 2

## Les cases à parcourir, dans l'ordre, sans la case de départ.
var chemin: Array[Vector2i] = []


func _init(cases: Array = []) -> void:
	for c: Vector2i in cases:
		chemin.append(c)


func type() -> StringName:
	return &"marcher"


func parametres() -> Dictionary:
	return {"chemin": chemin.map(func(c: Vector2i) -> Array: return [c.x, c.y])}


func charger_parametres(donnees: Dictionary) -> void:
	chemin.clear()
	for c: Array in donnees.get("chemin", []):
		chemin.append(Vector2i(int(c[0]), int(c[1])))


func verifier(partie: Partie) -> String:
	if partie.horloge.actions_restantes() < 1:
		return "Plus d'action aujourd'hui."
	if chemin.is_empty():
		return "Aucune case où aller."
	var precedente := partie.position
	for c in chemin:
		if CarteMonde.distance(c, precedente) != 1:
			return "Le chemin doit aller de case voisine en case voisine."
		if not partie.monde().contient(c):
			return "Cette case est hors de la carte."
		precedente = c
	if partie.groupe.all(func(p: Personnage) -> bool: return p.pv <= 0):
		return "Aucun héros en état de marcher."
	return ""


## Les cases réellement parcourues pendant l'action.
func pas_faits(partie: Partie) -> Array[Vector2i]:
	var faits: Array[Vector2i] = []
	var depense := 0
	for c in chemin:
		var cout := partie.monde().cout(c)
		if not faits.is_empty() and depense + cout > POINTS_PAR_ACTION:
			break
		faits.append(c)
		depense += cout
		if depense >= POINTS_PAR_ACTION or not partie.population().groupes_sur(c).is_empty():
			break
	return faits


func appliquer(partie: Partie) -> void:
	var depart := partie.position
	partie.rencontre_en_attente = -1
	for c in pas_faits(partie):
		partie.position = c
		var groupes := partie.population().groupes_sur(c)
		if not groupes.is_empty():
			partie.rencontre_en_attente = int(groupes[0]["id"])
	partie.bus.annoncer(&"marche", {"depuis": [depart.x, depart.y], "vers": [partie.position.x, partie.position.y],
		"jour": partie.horloge.jour})
	if partie.rencontre_en_attente >= 0:
		partie.bus.annoncer(&"rencontre", {"groupe": partie.rencontre_en_attente, "case": [partie.position.x, partie.position.y]})
	partie.horloge.terminer_actions(1)
