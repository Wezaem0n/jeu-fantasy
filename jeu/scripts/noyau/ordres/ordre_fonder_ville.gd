class_name OrdreFonderVille
extends Ordre
## Fonder sa ville en allumant un feu de camp (nomade, N1, Alexandre, 15 déc., Validé : à
## tout moment ; la partie devient normale). Proposé (provisoire) (fil [06]) : sur la case du
## groupe, à plus de « nomade.distance_lieu_min » cases de tout lieu de la carte ; la ville
## reçoit ce qu'a la ville de départ d'une partie avec ville ; 1 action.


func type() -> StringName:
	return &"fonder_ville"


func verifier(partie: Partie) -> String:
	if not partie.est_nomade():
		return "Vous avez déjà une ville."
	if partie.heros_principal() == null:
		return "Il faut le héros principal pour fonder une ville."
	if partie.rencontre_en_attente >= 0:
		return "Pas pendant une rencontre."
	var ecart := int(partie.reglages.valeur("nomade.distance_lieu_min", 3))
	for lieu: Dictionary in partie.monde().etablissements.lieux:
		if CarteMonde.distance(lieu["case"], partie.position) < ecart:
			return "Trop près de %s pour fonder une ville." % str(lieu.get("nom", "un autre lieu"))
	var exclus: Array = partie.reglages.valeur("ville.types_de_case_exclus_du_repli", [])
	if exclus.has(str(partie.monde().cases[partie.position].get("type", ""))):
		return "On ne fonde pas une ville sur cette case."
	if partie.horloge.actions_restantes() < 1:
		return "Plus d'action aujourd'hui."
	return ""


func appliquer(partie: Partie) -> void:
	partie.fonder_la_ville(partie.position)
	partie.horloge.terminer_actions(1)
	partie.bus.annoncer(&"ville_fondee", {"case": [partie.position.x, partie.position.y], "jour": partie.horloge.jour})
