class_name OrdreRamasser
extends Ordre
## Reprendre le butin laissé sur la case du groupe (R11 de [03], Proposé (provisoire)) : 1 action,
## tout le butin d'un coup. Les objets vont au sac du personnage choisi (ensuite,
## OrdreDeplacerObjet les répartit), l'or à la bourse commune.

var personnage: String = ""


func _init(id_personnage: String = "") -> void:
	personnage = id_personnage


func type() -> StringName:
	return &"ramasser"


func parametres() -> Dictionary:
	return {"personnage": personnage}


func charger_parametres(donnees: Dictionary) -> void:
	personnage = str(donnees.get("personnage", ""))


func verifier(partie: Partie) -> String:
	var p := partie.membre(personnage)
	if p == null or p.pv <= 0:
		return "Il faut un personnage debout pour ramasser."
	if partie.butin_sur(partie.position).is_empty():
		return "Rien au sol ici."
	if partie.horloge.actions_restantes() < 1:
		return "Il ne reste plus d'action aujourd'hui."
	return Inventaire.raison_sac_plein(partie.butin_sur(partie.position)["objets"], p, partie.catalogue, partie.reglages)


func appliquer(partie: Partie) -> void:
	var b := partie.butin_sur(partie.position)
	Inventaire.verser(b["objets"], partie.membre(personnage).sac)
	partie.tresor_pc += int(b["or_pc"])
	partie.butin_au_sol.erase(b)
	partie.bus.annoncer(&"butin_ramasse", {"personnage": personnage, "case": b["case"], "or_pc": int(b["or_pc"])})
	partie.horloge.terminer_actions(1)
