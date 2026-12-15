class_name Reglages
extends RefCounted
## Les chiffres des règles pas encore Validées (donnees/reglages/regles.json).
##
## Ils changent souvent pendant la conception : on les garde dans un fichier de
## données plutôt qu'en dur dans le code. Lus une fois, pas sauvegardés (comme
## les fiches) : une partie rejouée avec d'autres réglages peut donc différer.
## À l'export du jeu, ajouter *.json aux fichiers non ressources à inclure.

const CHEMIN_PAR_DEFAUT: String = "res://donnees/reglages/regles.json"

var _donnees: Dictionary = {}


static func charger(chemin: String = CHEMIN_PAR_DEFAUT) -> Reglages:
	var reglages := Reglages.new()
	var texte := FileAccess.get_file_as_string(chemin)
	var lecteur := JSON.new()
	if texte.is_empty() or lecteur.parse(texte) != OK or not lecteur.data is Dictionary:
		push_error("Réglages illisibles : %s" % chemin)
		return reglages
	reglages._donnees = lecteur.data
	return reglages


static func depuis_dict(donnees: Dictionary) -> Reglages:
	var reglages := Reglages.new()
	reglages._donnees = donnees.duplicate(true)
	return reglages


## La valeur d'un chemin pointé (« resurrection.delai_rappel_a_la_vie_jours »), ou la valeur par défaut.
func valeur(chemin: String, par_defaut: Variant = null) -> Variant:
	var courant: Variant = _donnees
	for cle in chemin.split("."):
		if not courant is Dictionary or not (courant as Dictionary).has(cle):
			return par_defaut
		courant = courant[cle]
	return courant
