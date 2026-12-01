class_name Catalogue
extends RefCounted
## Toutes les fiches du jeu, retrouvées par leur id de l'app (ex. « monstres-loup »).

var _fiches: Dictionary = {}
var _par_categorie: Dictionary = {}


## Charge tous les FicheData d'un dossier (et de ses sous-dossiers).
static func depuis_dossier(dossier: String = ImporteurFiches.DOSSIER_PAR_DEFAUT) -> Catalogue:
	var catalogue := Catalogue.new()
	for chemin in ImporteurFiches._fichiers_tres(dossier):
		var fiche := load(chemin) as FicheData
		if fiche:
			catalogue.ajouter(fiche)
	return catalogue


func ajouter(fiche: FicheData) -> void:
	_fiches[fiche.identifiant] = fiche
	if not _par_categorie.has(fiche.categorie):
		_par_categorie[fiche.categorie] = [] as Array[FicheData]
	(_par_categorie[fiche.categorie] as Array[FicheData]).append(fiche)


## La fiche de cet id, ou null.
func fiche(identifiant: StringName) -> FicheData:
	return _fiches.get(identifiant)


func a(identifiant: StringName) -> bool:
	return _fiches.has(identifiant)


## Les fiches d'une catégorie, triées par id pour que l'ordre soit toujours le même
## (important pour tirer au hasard dans une liste).
func categorie(nom_categorie: StringName) -> Array[FicheData]:
	var liste: Array[FicheData] = _par_categorie.get(nom_categorie, [] as Array[FicheData]).duplicate()
	liste.sort_custom(func(a: FicheData, b: FicheData) -> bool: return String(a.identifiant) < String(b.identifiant))
	return liste


func nombre() -> int:
	return _fiches.size()
