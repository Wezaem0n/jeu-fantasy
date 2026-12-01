class_name OrdreChoisirSuccesseur
extends Ordre
## Quand le héros principal meurt, le joueur choisit le compagnon qui lui succède
## ([03] R12, Proposé). Tant qu'il n'a pas choisi, c'est le seul ordre accepté.

var identifiant: String = ""


func _init(identifiant_compagnon: String = "") -> void:
	identifiant = identifiant_compagnon


func type() -> StringName:
	return &"choisir_successeur"


func parametres() -> Dictionary:
	return {"identifiant": identifiant}


func charger_parametres(donnees: Dictionary) -> void:
	identifiant = str(donnees.get("identifiant", ""))


func possible_pendant_la_succession() -> bool:
	return true


func verifier(partie: Partie) -> String:
	if not partie.succession_en_attente:
		return "Aucune succession n'est en attente."
	var compagnon := partie.membre(identifiant)
	if compagnon == null or not compagnon.est_vivant() or compagnon.role != &"compagnon":
		return "Il faut choisir un compagnon vivant du groupe."
	return ""


func appliquer(partie: Partie) -> void:
	partie.nommer_heros_principal(partie.membre(identifiant))
