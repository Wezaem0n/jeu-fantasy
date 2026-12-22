class_name TextesPriseEnMain
extends RefCounted
## Les textes de prise en main écrits par [04] (narration/textes/prise_en_main_textes.json,
## copié dans donnees/textes/) : peuples et classes de la création, bulles du tutoriel,
## objectifs de départ, info-bulles des mots de règle, conseils de chargement.
## Un atout marqué « a_venir » n'est pas encore codé : il n'est jamais montré.

const CHEMIN := "res://donnees/textes/prise_en_main_textes.json"

static var _donnees: Dictionary = {}


static func donnees() -> Dictionary:
	if _donnees.is_empty():
		var fichier := FileAccess.open(CHEMIN, FileAccess.READ)
		if fichier:
			var lu: Variant = JSON.parse_string(fichier.get_as_text())
			_donnees = lu if lu is Dictionary else {}
	return _donnees


## La fiche d'un peuple ou d'une classe : {nom, ambiance, atouts, role, equipement}, ou {}.
static func fiche(id: StringName) -> Dictionary:
	var rubrique := "especes" if String(id).begins_with("especes-") else "classes"
	return (donnees().get(rubrique, {}) as Dictionary).get(String(id), {})


## Les atouts déjà codés d'un peuple ou d'une classe : [{nom, texte}].
static func atouts(id: StringName) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for a: Dictionary in fiche(id).get("atouts", []):
		if not bool(a.get("a_venir", false)):
			liste.append(a)
	return liste


static func objectif_de_depart(nomade: bool) -> Dictionary:
	return (donnees().get("objectifs_depart", {}) as Dictionary).get("nomade" if nomade else "ville", {})


static func bulles() -> Array:
	return (donnees().get("tutoriel", {}) as Dictionary).get("bulles", [])


static func infobulle(mot: String) -> String:
	return str((donnees().get("infobulles", {}) as Dictionary).get(mot, ""))


static func conseils_de_chargement() -> Array:
	return donnees().get("conseils_chargement", [])
