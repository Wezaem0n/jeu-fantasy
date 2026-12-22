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


# --- L'aubergiste (provisoire, fil de l'interface) ------------------------------------------

const CHEMIN_AUBERGISTE := "res://donnees/textes/aubergiste.json"

static var _aubergiste: Dictionary = {}


static func aubergiste() -> Dictionary:
	if _aubergiste.is_empty():
		var fichier := FileAccess.open(CHEMIN_AUBERGISTE, FileAccess.READ)
		if fichier:
			var lu: Variant = JSON.parse_string(fichier.get_as_text())
			_aubergiste = lu if lu is Dictionary else {}
	return _aubergiste


## Ce que dit l'aubergiste à une étape de la création ("" s'il ne dit rien).
## « somme_des » : la somme des six valeurs du lancer gardé (-1 : pas encore lancé).
static func replique_creation(etape: int, classe: StringName, espece: StringName, somme_des: int, nomade: bool) -> String:
	var creation: Dictionary = aubergiste().get("creation", {})
	match etape:
		0:
			return str((creation.get("classe", {}) as Dictionary).get(String(classe), ""))
		1:
			return str((creation.get("peuple", {}) as Dictionary).get(String(espece), ""))
		2:
			var des: Dictionary = creation.get("des", {})
			if somme_des < 0:
				return str(des.get("avant", ""))
			for palier: Array in des.get("paliers", []):
				if somme_des >= int(palier[0]):
					return str(palier[1])
		3:
			return str((creation.get("depart", {}) as Dictionary).get("nomade" if nomade else "ville", ""))
	return ""


## L'humeur de l'aubergiste pendant la création (le buste qu'on montre à côté de sa réplique).
static func humeur_creation(etape: int, somme_des: int) -> String:
	var creation: Dictionary = aubergiste().get("creation", {})
	var humeurs: Dictionary = creation.get("humeurs", {})
	match etape:
		0:
			return str(humeurs.get("classe", "accueillant"))
		1:
			return str(humeurs.get("peuple", "moqueur"))
		2:
			if somme_des < 0:
				return str(humeurs.get("des_avant", "moqueur"))
			for palier: Array in (creation.get("des", {}) as Dictionary).get("paliers", []):
				if somme_des >= int(palier[0]):
					return str(palier[2]) if palier.size() > 2 else "moqueur"
		3:
			return str(humeurs.get("depart", "accueillant"))
	return str(aubergiste().get("portrait", "moqueur"))
