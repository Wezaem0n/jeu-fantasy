class_name OrdreRenoncerResurrection
extends Ordre
## Renoncer à ressusciter le héros principal mort : le nouveau héros arrive tout de
## suite à la capitale ([03] R13, Proposé). Sans coût d'action.


func type() -> StringName:
	return &"renoncer_resurrection"


func possible_sans_heros() -> bool:
	return true


func verifier(partie: Partie) -> String:
	if partie.heritier_attendu.is_empty():
		return "Aucun héros mort n'attend de résurrection."
	if partie.heritier_a_creer():
		return "Le nouveau héros est déjà arrivé."
	return ""


func appliquer(partie: Partie) -> void:
	partie.faire_arriver_heritier()
