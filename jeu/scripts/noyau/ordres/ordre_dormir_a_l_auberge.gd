class_name OrdreDormirALAuberge
extends Ordre
## Dormir à l'auberge d'un village PNJ ou d'une ville de faction non hostile (Alexandre,
## 15 déc., Validé : payant ; 0,5 po par héros et par nuit, Validé le 22 déc.) : pas de
## rencontre de nuit ce soir. Ne coûte aucune action ; le repos vient toujours des actions
## non jouées. Ailleurs, le camp reste gratuit et risqué.


func type() -> StringName:
	return &"dormir_a_l_auberge"


func verifier(partie: Partie) -> String:
	if not ServicesDesLieux.a_une_auberge(ServicesDesLieux.lieu_ici(partie)):
		return "Pas d'auberge ici."
	if partie.nuit_a_l_auberge == partie.horloge.jour:
		return "La chambre est déjà payée pour cette nuit."
	var prix := ServicesDesLieux.prix_nuit_pc(partie)
	if partie.tresor_pc < prix:
		return "Il faut %s po pour la nuit (trésor : %d po)." % [str(prix / 100.0), partie.tresor_pc / 100]
	return ""


func appliquer(partie: Partie) -> void:
	var prix := ServicesDesLieux.prix_nuit_pc(partie)
	partie.tresor_pc -= prix
	partie.nuit_a_l_auberge = partie.horloge.jour
	partie.bus.annoncer(&"nuit_a_l_auberge", {"jour": partie.horloge.jour, "prix_pc": prix,
		"lieu": str(ServicesDesLieux.lieu_ici(partie).get("nom", ""))})
