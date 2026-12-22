class_name OrdreChoixHistoire
extends Ordre
## Répondre à un choix de l'histoire (s'allier, accueillir les réfugiés, épargner le traître).
## Aucune action, d'où que soient les héros : un messager porte la réponse (Proposé). Sans
## réponse à l'échéance, c'est non (Histoire.aube).

var evenement: String = ""
var oui: bool = true


func _init(id_evenement: String = "", reponse: bool = true) -> void:
	evenement = id_evenement
	oui = reponse


func type() -> StringName:
	return &"choix_histoire"


func parametres() -> Dictionary:
	return {"evenement": evenement, "oui": oui}


func charger_parametres(donnees: Dictionary) -> void:
	evenement = str(donnees.get("evenement", ""))
	oui = bool(donnees.get("oui", true))


func verifier(partie: Partie) -> String:
	if partie.histoire == null or not partie.histoire.choix_en_attente().any(
			func(c: Dictionary) -> bool: return c["id"] == evenement):
		return "Ce choix ne se pose pas."
	if oui and partie.ville and partie.villes.has(Partie.VILLE_DE_DEPART):
		var effets: Dictionary = partie.histoire.evenement(evenement)["issues"]["gagne"]["effets"]
		var cout := -int(effets.get("nourriture", 0))
		if int(partie.ville.stocks.get("nourriture", 0)) < cout:
			return "Il faut %d de nourriture en réserve." % cout
	return ""


func appliquer(partie: Partie) -> void:
	partie.histoire.resoudre(partie, evenement, "gagne" if oui else "perd", partie.horloge.jour)
