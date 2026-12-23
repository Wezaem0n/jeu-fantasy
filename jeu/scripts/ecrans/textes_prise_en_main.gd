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


## L'explication d'un mot de règle, ou "".
static func infobulle(mot: String) -> String:
	return str(infobulles().get(mot, ""))


## Tous les mots expliqués : ceux de [04], puis ceux du tutoriel, qui priment.
static func infobulles() -> Dictionary:
	var toutes: Dictionary = (donnees().get("infobulles", {}) as Dictionary).duplicate()
	toutes.merge(tutoriel().get("infobulles", {}), true)
	toutes.erase("_regle")
	return toutes


## Pose l'explication d'un mot au survol d'un contrôle.
static func expliquer(c: Control, mot: String) -> void:
	c.tooltip_text = "%s : %s" % [mot, en_lignes(infobulle(mot))]
	if c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		c.mouse_filter = Control.MOUSE_FILTER_PASS


## Coupe un texte en lignes : les info-bulles de Godot ne passent pas à la ligne seules.
static func en_lignes(texte: String, largeur: int = 60) -> String:
	var lignes: PackedStringArray = [""]
	for mot in texte.split(" ", false):
		var derniere := lignes[lignes.size() - 1]
		if derniere.length() + mot.length() + 1 > largeur:
			lignes.append(mot)
		else:
			lignes[lignes.size() - 1] = mot if derniere.is_empty() else derniere + " " + mot
	return "\n".join(lignes)


static func conseils_de_chargement() -> Array:
	return donnees().get("conseils_chargement", [])


# --- Le tutoriel (provisoire, fil « Créer le tuto et les réglages ») ------------------------

const CHEMIN_TUTORIEL := "res://donnees/textes/tutoriel_textes.json"

static var _tutoriel: Dictionary = {}


static func tutoriel() -> Dictionary:
	if _tutoriel.is_empty():
		var fichier := FileAccess.open(CHEMIN_TUTORIEL, FileAccess.READ)
		if fichier:
			var lu: Variant = JSON.parse_string(fichier.get_as_text())
			_tutoriel = lu if lu is Dictionary else {}
	return _tutoriel


## Les étapes d'une visite guidée : [{zone?, titre, texte, humeur}].
static func visite(id: String) -> Array:
	return (tutoriel().get("visites", {}) as Dictionary).get(id, [])


## Le conseil d'une ligne montré sur la carte (« marcher », « entrer », « repos », « retour »).
static func conseil(id: String) -> String:
	return str((tutoriel().get("conseils", {}) as Dictionary).get(id, ""))


static func commandes_souris() -> Array:
	return tutoriel().get("commandes_souris", [])


## Les pages du livret d'aide : [{titre, intro, entrees: [[mot, texte, icône?]]}].
## Un texte « @ » (ou « @Mot ») reprend l'info-bulle ; « mots » liste toutes les info-bulles.
static func livret() -> Array:
	var pages: Array = []
	for source: Dictionary in tutoriel().get("livret", []):
		var page := {"titre": source["titre"], "intro": source.get("intro", ""), "entrees": []}
		for e: Array in source.get("entrees", []):
			var ligne := e.duplicate()
			if str(e[1]).begins_with("@"):
				var mot := str(e[1]).substr(1)
				ligne[1] = infobulle(mot if not mot.is_empty() else str(e[0]))
			(page["entrees"] as Array).append(ligne)
		if bool(source.get("mots", false)):
			var tous := infobulles()
			var mots := tous.keys()
			mots.sort_custom(func(a: String, b: String) -> bool: return _pour_trier(a) < _pour_trier(b))
			for mot: String in mots:
				(page["entrees"] as Array).append([mot, str(tous[mot])])
		pages.append(page)
	return pages


## Sans accents, pour ranger « Épuisement » à E et « À terre » à A.
static func _pour_trier(mot: String) -> String:
	return mot.to_lower().replace("é", "e").replace("è", "e").replace("à", "a").replace("ê", "e")


## Remplace {touche:sac} et {deplacement} par les touches du joueur.
static func avec_les_touches(texte: String) -> String:
	var resultat := texte
	for action: String in ReglagesJoueur.TOUCHES:
		resultat = resultat.replace("{touche:%s}" % action, ReglagesJoueur.nom_de_touche(ReglagesJoueur.touche(action)))
	var fleches := ""
	for action: String in ["haut", "gauche", "bas", "droite"]:
		fleches += ReglagesJoueur.nom_de_touche(ReglagesJoueur.touche(action))
	return resultat.replace("{deplacement}", fleches)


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
