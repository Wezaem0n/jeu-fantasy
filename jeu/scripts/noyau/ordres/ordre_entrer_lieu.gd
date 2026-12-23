class_name OrdreEntrerLieu
extends Ordre
## Entrer dans un lieu à explorer trouvé, depuis sa case (lieux_et_raids_v1 de [05],
## Proposé) : sans action ; le piège de l'entrée est tiré une seule fois par occupation,
## puis les salles se combattent dans l'ordre (1 action chacune). Annonce « lieu_entre ».

var site: String = ""


func _init(id_site: String = "") -> void:
	site = id_site


func type() -> StringName:
	return &"entrer_lieu"


func parametres() -> Dictionary:
	return {"site": site}


func charger_parametres(donnees: Dictionary) -> void:
	site = str(donnees.get("site", ""))


func verifier(partie: Partie) -> String:
	if not LieuxAExplorer.actif(partie):
		return "Aucun lieu à explorer."
	return LieuxAExplorer.raison_d_entrer(partie, LieuxAExplorer.site(partie, site))


func appliquer(partie: Partie) -> void:
	LieuxAExplorer.entrer(partie, LieuxAExplorer.site(partie, site))
