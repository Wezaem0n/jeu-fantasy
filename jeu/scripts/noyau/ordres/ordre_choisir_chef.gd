class_name OrdreChoisirChef
extends Ordre
## Après la mort du héros principal, le joueur choisit aussitôt le compagnon vivant qui
## devient héros principal (Alexandre, 15 déc., Validé). Gratuit, sans coût d'action ;
## tant qu'il n'a pas choisi, c'est le seul ordre accepté (avec Abandonner).

var personnage: String = ""


func _init(id_personnage: String = "") -> void:
	personnage = id_personnage


func type() -> StringName:
	return &"choisir_chef"


func parametres() -> Dictionary:
	return {"personnage": personnage}


func charger_parametres(donnees: Dictionary) -> void:
	personnage = str(donnees.get("personnage", ""))


func possible_pendant_la_succession() -> bool:
	return true


func verifier(partie: Partie) -> String:
	if not partie.chef_a_remplacer():
		return "Le groupe a déjà un héros principal."
	var p := partie.membre(personnage)
	if p == null or not p.est_vivant() or p.role != &"compagnon":
		return "Il faut choisir un compagnon vivant."
	return ""


func appliquer(partie: Partie) -> void:
	partie.choisir_chef(partie.membre(personnage))
