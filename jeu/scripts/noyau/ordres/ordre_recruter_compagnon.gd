class_name OrdreRecruterCompagnon
extends Ordre
## Recruter un candidat de l'auberge de la capitale : 1 action (gouverner = 1 ordre,
## Validé), la prime payée sur le trésor, au plus 3 compagnons (Validé).
## Proposé (provisoire) : le héros principal est censé être en ville (la position sur la carte
## sera vérifiée quand la carte sera branchée, 6.8).

## Rang du candidat dans la liste de l'auberge (0 = le premier).
var candidat: int = 0


func _init(rang_candidat: int = 0) -> void:
	candidat = rang_candidat


func type() -> StringName:
	return &"recruter_compagnon"


func parametres() -> Dictionary:
	return {"candidat": candidat}


func charger_parametres(donnees: Dictionary) -> void:
	candidat = int(donnees.get("candidat", 0))


func verifier(partie: Partie) -> String:
	if partie.heros_principal() == null:
		return "Il faut un héros principal pour recruter."
	if candidat < 0 or candidat >= partie.candidats_auberge.size():
		return "Ce candidat n'est pas à l'auberge."
	if partie.horloge.actions_restantes() < 1:
		return "Plus d'action aujourd'hui."
	if partie.groupe.filter(func(p: Personnage) -> bool: return p.role == &"compagnon").size() >= Partie.MAX_COMPAGNONS:
		return "Le groupe a déjà %d compagnons." % Partie.MAX_COMPAGNONS
	var prime := int(partie.candidats_auberge[candidat]["prime_po"]) * 100
	if partie.tresor_pc < prime:
		return "Il faut %d po pour la prime (trésor : %d po)." % [prime / 100, partie.tresor_pc / 100]
	return ""


func appliquer(partie: Partie) -> void:
	var fiche: Dictionary = partie.candidats_auberge[candidat]
	partie.candidats_auberge.remove_at(candidat)
	partie.tresor_pc -= int(fiche["prime_po"]) * 100
	var compagnon := Personnage.depuis_dict(fiche["personnage"])
	partie.ajouter_compagnon(compagnon)
	partie.horloge.terminer_actions(1)
