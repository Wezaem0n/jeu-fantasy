class_name OrdreCreerHeritier
extends Ordre
## L'héritier arrivé à la capitale est créé par le joueur, comme le héros au lancement
## ([03] R13) : nom, classe, une des 3 séries et le placement ; l'espèce est celle du
## mort. Gratuit, sans coût d'action. Tant qu'il n'est pas créé, c'est le seul ordre accepté.

## Mêmes champs que les choix de création (voir CreationHeros) ; l'espèce est ignorée.
var choix: Dictionary = {}


func _init(choix_heritier: Dictionary = {}) -> void:
	choix = CreationHeros.normaliser(choix_heritier)


func type() -> StringName:
	return &"creer_heritier"


func parametres() -> Dictionary:
	return {"choix": choix.duplicate(true)}


func charger_parametres(donnees: Dictionary) -> void:
	choix = CreationHeros.normaliser(donnees.get("choix", {}))


func possible_sans_heros() -> bool:
	return true


func possible_pendant_la_succession() -> bool:
	return true


func verifier(partie: Partie) -> String:
	if not partie.heritier_a_creer():
		return "Aucun héritier n'attend à la capitale."
	var complet := choix.duplicate(true)
	complet["espece"] = str(partie.heritier_attendu.get("espece", ""))
	return CreationHeros.verifier(complet, partie.catalogue)


func appliquer(partie: Partie) -> void:
	partie.accueillir_heritier(CreationHeros.creer_heritier(choix, partie.heritier_attendu, partie.hasard.seed_partie, partie.catalogue))
