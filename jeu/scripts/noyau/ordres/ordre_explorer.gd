class_name OrdreExplorer
extends Ordre
## Explorer la case (écart E9 de [01], Proposé (provisoire)) : 1 action. Le meilleur héros fait
## Sagesse (Perception) ou Intelligence (Investigation), la plus haute, contre le DD de
## chaque lieu caché de la case. Une case explorée ne se réexplore qu'au mois suivant.
## Annonce « exploration » {trouves, message}.


func type() -> StringName:
	return &"explorer"


static func cle(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


func verifier(partie: Partie) -> String:
	if partie.horloge.actions_restantes() < 1:
		return "Plus d'action aujourd'hui."
	if partie.groupe.all(func(p: Personnage) -> bool: return p.pv <= 0):
		return "Aucun héros en état d'explorer."
	if int(partie.cases_explorees.get(cle(partie.position), 0)) == partie.horloge.mois():
		return "Déjà explorée ce mois-ci."
	return ""


func appliquer(partie: Partie) -> void:
	partie.cases_explorees[cle(partie.position)] = partie.horloge.mois()
	var meilleur := -99
	for p in partie.groupe:
		if p.pv > 0:
			meilleur = maxi(meilleur, maxi(p.modificateur("sagesse"), p.modificateur("intelligence")) - Vivres.malus_d20(p, partie.reglages))
	var flux := Hasard.flux(partie.hasard.seed_partie, "explorer", [partie.horloge.jour, partie.horloge.action_en_cours(), cle(partie.position)])
	var jet := flux.de(20) + meilleur
	var trouves: Array[String] = []
	for lieu in Vision.lieux_caches(partie):
		if lieu["case"] == partie.position and not partie.lieux_trouves.has(lieu["id"]) and jet >= int(lieu["dd"]):
			trouves.append(lieu["id"])
			partie.trouver_lieu(lieu["id"], lieu["case"])
	partie.bus.annoncer(&"exploration", {"case": [partie.position.x, partie.position.y], "jet": jet,
		"trouves": trouves, "message": "Rien d'autre ici." if trouves.is_empty() else ""})
	partie.voir()
	partie.horloge.terminer_actions(1)
