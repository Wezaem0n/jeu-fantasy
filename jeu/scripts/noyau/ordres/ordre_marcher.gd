class_name OrdreMarcher
extends Ordre
## Marcher sur la carte du monde pendant 1 action (Règles du jeu, « Le temps et la carte ») :
## 1 case = 3 km, 8 cases par jour, soit 2 points de marche par action (Validé) ;
## chaque case coûte le « cout_deplacement » de son type dans la fiche Biome
## (terrain difficile = 2, D&D).
##
## Le chemin donné peut être plus long : le groupe avance tant que ses points le
## permettent (les 2 de l'action, plus ceux qui restent d'une action précédente du jour :
## ils restent jusqu'au crépuscule, [01]). Devant une case plus chère que le budget, le
## groupe attend et garde ses points pour l'action suivante (Validé par Alexandre le
## 10 décembre, option A de Q1 de [01]) ; ils se perdent au crépuscule. Les types de case
## infranchissables à pied (Pic infranchissable) sont refusés. Pas de poids d'équipement
## (Alexandre, 15 déc.) : la charge ne ralentit pas la marche. Allures : plus tard.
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
		var type_case := str(partie.monde().cases[c].get("type", ""))
		if (partie.reglages.valeur("marche.types_infranchissables", []) as Array).has(type_case):
			return "%s ne se traverse pas à pied." % type_case
		precedente = c
	if partie.groupe.all(func(p: Personnage) -> bool: return p.pv <= 0):
		return "Aucun héros en état de marcher."
	return ""


## 2 points par action (Validé ; réglage « marche.points_par_action »).
static func points_par_action(partie: Partie) -> int:
	return int(partie.reglages.valeur("marche.points_par_action", POINTS_PAR_ACTION))


## Les cases réellement parcourues pendant l'action.
func pas_faits(partie: Partie) -> Array[Vector2i]:
	return _marche(partie)["faits"]


## {faits, reste} : les cases parcourues et les points qui restent après la marche.
func _marche(partie: Partie) -> Dictionary:
	var faits: Array[Vector2i] = []
	var budget := partie.points_de_marche + points_par_action(partie)
	var depense := 0
	for c in chemin:
		var cout := partie.monde().cout(c)
		if depense + cout > budget:
			# Case trop chère : on attend devant, les points restent (Validé).
			break
		faits.append(c)
		depense += cout
		if depense >= budget or not OrdreMarcher.groupes_visibles_sur(partie, c).is_empty():
			break
	return {"faits": faits, "reste": maxi(0, budget - depense)}


## Les groupes de cette case qu'on rencontre : pas ceux d'un site caché pas encore trouvé
## (Vision : le groupe passe à côté sans le voir).
static func groupes_visibles_sur(partie: Partie, c: Vector2i) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for g in partie.population().groupes_sur(c):
		if not Vision.groupe_cache(partie, g):
			liste.append(g)
	return liste


func appliquer(partie: Partie) -> void:
	var depart := partie.position
	partie.rencontre_en_attente = -1
	partie.rencontre_par_approche = false
	var marche := _marche(partie)
	partie.points_de_marche = int(marche["reste"])
	for c: Vector2i in marche["faits"]:
		partie.position = c
		partie.voir()
		if partie.histoire:
			QuetesHistoire.sur_case(partie.histoire, partie)
		# Les occupants d'un lieu à explorer restent dans leur repaire : on y entre exprès.
		var groupes := OrdreMarcher.groupes_visibles_sur(partie, c).filter(func(g: Dictionary) -> bool:
			return not (LieuxAExplorer.actif(partie) and LieuxAExplorer.est_du_lieu(g)))
		if not groupes.is_empty():
			partie.rencontre_en_attente = int(groupes[0]["id"])
	partie.bus.annoncer(&"marche", {"depuis": [depart.x, depart.y], "vers": [partie.position.x, partie.position.y],
		"jour": partie.horloge.jour})
	if partie.rencontre_en_attente >= 0:
		partie.bus.annoncer(&"rencontre", {"groupe": partie.rencontre_en_attente, "case": [partie.position.x, partie.position.y]})
	partie.horloge.terminer_actions(1)


## Vrai si le groupe peut entrer sur cette case à pied (même règle que verifier()).
static func case_franchissable(partie: Partie, c: Vector2i) -> bool:
	if not partie.monde().contient(c):
		return false
	var type_case := str(partie.monde().cases[c].get("type", ""))
	return not (partie.reglages.valeur("marche.types_infranchissables", []) as Array).has(type_case)


## Les cases que le groupe peut atteindre en dépensant au plus « budget » points
## (Dijkstra, coûts de CarteMonde.cout) : case -> {cout, depuis}. La case du groupe en fait partie.
## C'est la seule règle de déplacement : l'écran de la carte l'utilise pour sa surbrillance (B2).
## Avec une cible, la recherche s'arrête dès qu'elle est sûre de son chemin. « depuis » : une
## autre case de départ que celle du groupe (lieux et trajets d'une histoire). « tout_droit » :
## avec une cible, regarde d'abord les cases qui s'en rapprochent (A*) ; le chemin trouvé
## coûte pareil, mais une cible lointaine ne fait plus parcourir toute la carte.
static func cases_atteignables(partie: Partie, budget: int, cible: Variant = null, depuis: Variant = null,
		tout_droit: bool = false) -> Dictionary:
	var depart: Vector2i = partie.position if depuis == null else depuis
	var resultat := {depart: {"cout": 0, "depuis": depart}}
	var tas := TasMin.new()
	var ordre := 0
	# Lus une fois : la recherche peut parcourir des milliers de cases.
	var monde := partie.monde()
	var infranchissables: Array = partie.reglages.valeur("marche.types_infranchissables", [])
	tas.pousser(0, ordre, depart)
	while not tas.vide():
		var ici := tas.retirer()
		if cible != null and ici == cible:
			break
		var cout_ici := int(resultat[ici]["cout"])
		for v in CarteMonde.voisines(ici):
			if not monde.contient(v) or infranchissables.has(str(monde.cases[v].get("type", ""))):
				continue
			var cout := cout_ici + monde.cout(v)
			if cout > budget or (resultat.has(v) and int(resultat[v]["cout"]) <= cout):
				continue
			resultat[v] = {"cout": cout, "depuis": ici}
			ordre += 1
			# Une case coûte au moins 1 : la distance ne dépasse jamais ce qui reste à payer.
			tas.pousser(cout + (CarteMonde.distance(v, cible) if tout_droit else 0), ordre, v)
	return resultat


## Le chemin (sans la case de départ) qui suit « depuis » jusqu'à la cible, ou [].
static func chemin_dans(atteignables: Dictionary, cible: Vector2i) -> Array[Vector2i]:
	var chemin: Array[Vector2i] = []
	if not atteignables.has(cible):
		return chemin
	var ici := cible
	while atteignables[ici]["depuis"] != ici:
		chemin.push_front(ici)
		ici = atteignables[ici]["depuis"]
	return chemin


## Le chemin le moins cher jusqu'à une case lointaine (plusieurs actions), ou [] si elle
## est hors d'atteinte dans « budget_max » points.
static func chemin_vers(partie: Partie, cible: Vector2i, budget_max: int = 240) -> Array[Vector2i]:
	if cible == partie.position or not case_franchissable(partie, cible):
		return []
	return chemin_dans(cases_atteignables(partie, budget_max, cible, null, true), cible)


## Les points de marche de la prochaine action : ceux qui restent plus ceux d'une action.
static func budget_de_l_action(partie: Partie) -> int:
	return partie.points_de_marche + points_par_action(partie)
