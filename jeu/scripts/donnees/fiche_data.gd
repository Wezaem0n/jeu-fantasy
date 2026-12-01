@tool
class_name FicheData
extends Resource
## Une fiche de l'app de suivi (monstre, sort, classe, bâtiment…), importée dans le jeu.
##
## Ces fichiers sont créés par l'importeur (outils/importer_fiches.gd) à partir
## de l'export de l'app : l'app reste la source du contenu.
## Ne modifie pas « fiche » ou « catalogue » à la main : le prochain import les
## remplacerait. Pour régler une valeur propre au jeu, utilise « reglages_jeu » :
## l'importeur ne la touche jamais.

## Id de l'app, de la forme <catégorie>-<slug> (ex. monstres-loup).
@export var identifiant: StringName = &""
## Catégorie de l'app (monstres, sorts, classes…).
@export var categorie: StringName = &""
@export var nom: String = ""
@export var sous_categorie: String = ""
## srd, generique, renomme ou nouveau.
@export var licence: String = ""
## v1, patch ou ecarte.
@export var tri: String = ""
## La ligne du catalogue de l'app, telle quelle.
@export var catalogue: Dictionary = {}
## La fiche remplie (valeurs D&D) ; vide si la fiche n'est pas encore remplie dans l'app.
@export var fiche: Dictionary = {}
## Réglages propres au jeu, gardés d'un import à l'autre.
@export var reglages_jeu: Dictionary = {}


## Une valeur de la fiche, ou la valeur par défaut si le champ manque
## (« champs absents = valeur par défaut », format de l'app).
func valeur(champ: String, par_defaut: Variant = null) -> Variant:
	if reglages_jeu.has(champ):
		return reglages_jeu[champ]
	return fiche.get(champ, par_defaut)


func est_remplie() -> bool:
	return not fiche.is_empty()
