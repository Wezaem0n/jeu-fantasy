class_name OrdreSeReposer
extends Ordre
## Se reposer sur place : repos court = 1 action, moyen = 2, long = 4 (règle Validée).
## Mana (Validé) : repos long = tout, moyen = la moitié, court = magie de pacte seulement.
## Les autres effets du repos (PV, charges) viendront avec les fiches de personnage ([03]).

const DUREES: Dictionary = {&"court": 1, &"moyen": 2, &"long": 4}

var duree: StringName = &"court"
## Repos long : nouvelle préparation des sorts ({id du personnage: [ids de sorts]}) ; les
## personnages absents gardent la leur (Grimoire, [03]).
var preparations: Dictionary = {}


func _init(duree_repos: StringName = &"court", sorts_a_preparer: Dictionary = {}) -> void:
	duree = duree_repos
	preparations = sorts_a_preparer.duplicate(true)


func charger_parametres(donnees: Dictionary) -> void:
	duree = StringName(str(donnees.get("duree", "court")))
	preparations = {}
	var lues: Dictionary = donnees.get("preparations", {})
	for id: Variant in lues:
		preparations[str(id)] = (lues[id] as Array).map(func(x: Variant) -> String: return str(x))


func type() -> StringName:
	return &"se_reposer"


func parametres() -> Dictionary:
	return {"duree": String(duree)}.merged({"preparations": preparations.duplicate(true)} if not preparations.is_empty() else {})


func actions() -> int:
	return DUREES.get(duree, 0)


func verifier(partie: Partie) -> String:
	if not DUREES.has(duree):
		return "Repos inconnu : %s." % duree
	if actions() > partie.horloge.actions_restantes():
		return "Il ne reste que %d action(s) aujourd'hui." % partie.horloge.actions_restantes()
	if not preparations.is_empty() and duree != &"long":
		return "On ne prépare ses sorts qu'au repos long."
	for id: Variant in preparations:
		var p := partie.membre(str(id))
		if p == null:
			return "Personnage inconnu : %s." % id
		var raison := Grimoire.raison_preparation(p, preparations[id], partie.reglages)
		if not raison.is_empty():
			return raison
	return ""


func appliquer(partie: Partie) -> void:
	for p in partie.groupe:
		Mana.recuperer(p, duree, partie.catalogue, partie.reglages)
		if preparations.has(p.identifiant):
			p.sorts_prepares.assign((preparations[p.identifiant] as Array).map(func(x: Variant) -> String: return str(x)))
	partie.bus.annoncer(&"repos", {"duree": String(duree), "jour": partie.horloge.jour})
	partie.horloge.terminer_actions(actions())
