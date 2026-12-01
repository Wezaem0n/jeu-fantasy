class_name OrdreSeReposer
extends Ordre
## Se reposer sur place : repos court = 1 action, moyen = 2, long = 4 (règle Validée).
## Les effets du repos sur les héros (PV, mana, charges) viendront avec les fiches
## de personnage ([03]) : ici, l'ordre consomme le temps et l'annonce sur le bus.

const DUREES: Dictionary = {&"court": 1, &"moyen": 2, &"long": 4}

var duree: StringName = &"court"


func _init(duree_repos: StringName = &"court") -> void:
	duree = duree_repos


func charger_parametres(donnees: Dictionary) -> void:
	duree = StringName(str(donnees.get("duree", "court")))


func type() -> StringName:
	return &"se_reposer"


func parametres() -> Dictionary:
	return {"duree": String(duree)}


func actions() -> int:
	return DUREES.get(duree, 0)


func verifier(partie: Partie) -> String:
	if not DUREES.has(duree):
		return "Repos inconnu : %s." % duree
	if actions() > partie.horloge.actions_restantes():
		return "Il ne reste que %d action(s) aujourd'hui." % partie.horloge.actions_restantes()
	return ""


func appliquer(partie: Partie) -> void:
	partie.bus.annoncer(&"repos", {"duree": String(duree), "jour": partie.horloge.jour})
	partie.horloge.terminer_actions(actions())
