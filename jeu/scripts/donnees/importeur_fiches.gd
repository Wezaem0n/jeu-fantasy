class_name ImporteurFiches
extends RefCounted
## Transforme l'export JSON de l'app de suivi en fichiers .tres (un FicheData par fiche).
##
## - Par défaut, seules les fiches triées « v1 » sont importées.
## - Un fichier déjà importé garde ses « reglages_jeu ».
## - Une fiche qui n'est plus dans l'export n'est pas effacée : elle est signalée.
## - Les références entre fiches sont remises au format des ids de l'app
##   (ex. etat_inflige « a_terre » devient « etats-a-terre ») et vérifiées.
##   Un lien vers un état qui n'est pas importé (trié Patch) est ignoré.
##
## Utilisation dans l'éditeur : ouvre outils/importer_fiches.gd et fais Fichier > Exécuter.

const EXPORT_PAR_DEFAUT := "res://donnees/app/fiches-app.json"
const DOSSIER_PAR_DEFAUT := "res://donnees/fiches/"


## Renvoie un rapport : {crees, mis_a_jour, ignores, orphelins, erreurs, avertissements}.
static func importer(
	chemin_export: String = EXPORT_PAR_DEFAUT,
	dossier_sortie: String = DOSSIER_PAR_DEFAUT,
	tris: PackedStringArray = PackedStringArray(["v1"])
) -> Dictionary:
	var rapport := {
		"crees": 0, "mis_a_jour": 0, "ignores": 0,
		"orphelins": PackedStringArray(), "erreurs": PackedStringArray(), "avertissements": PackedStringArray(),
	}
	var texte := FileAccess.get_file_as_string(chemin_export)
	var export: Variant = JSON.parse_string(texte)
	if not export is Dictionary or not (export as Dictionary).has("categories"):
		rapport.erreurs.append("Export illisible : %s" % chemin_export)
		return rapport

	var categories: Dictionary = export["categories"]
	var tous_les_ids := {}
	for nom_categorie: String in categories:
		for element: Dictionary in categories[nom_categorie]:
			var id := str(element.get("id", ""))
			if tous_les_ids.has(id):
				rapport.erreurs.append("Id en double : %s" % id)
			tous_les_ids[id] = element

	var importes := {}
	for nom_categorie: String in categories:
		for element: Dictionary in categories[nom_categorie]:
			if not tris.has(str(element.get("tri", ""))):
				rapport.ignores += 1
				continue
			var id := str(element["id"])
			var fiche := _normaliser(nom_categorie, id, element.get("fiche", {}) if element.get("fiche") is Dictionary else {}, tous_les_ids, tris, rapport)
			var dossier := dossier_sortie.path_join(nom_categorie)
			DirAccess.make_dir_recursive_absolute(dossier)
			var chemin := dossier.path_join(id + ".tres")
			var ressource: FicheData
			if ResourceLoader.exists(chemin):
				ressource = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as FicheData
			if ressource == null:
				ressource = FicheData.new()
				rapport.crees += 1
			else:
				rapport.mis_a_jour += 1
			ressource.identifiant = StringName(id)
			ressource.categorie = StringName(nom_categorie)
			ressource.nom = str(element.get("nom", ""))
			ressource.sous_categorie = str(element.get("sous_categorie", ""))
			ressource.licence = str(element.get("licence", ""))
			ressource.tri = str(element.get("tri", ""))
			ressource.catalogue = _entiers(element.get("catalogue", {}) if element.get("catalogue") is Dictionary else {})
			ressource.fiche = fiche
			var erreur := ResourceSaver.save(ressource, chemin)
			if erreur != OK:
				rapport.erreurs.append("Écriture impossible (%s) : %s" % [error_string(erreur), chemin])
			importes[chemin] = true

	for chemin in _fichiers_tres(dossier_sortie):
		if not importes.has(chemin):
			rapport.orphelins.append(chemin)

	var creees: Array = export.get("fiches_creees_dans_l_app", [])
	if not creees.is_empty():
		rapport.avertissements.append("%d fiches créées à la main dans l'app ne sont pas importées (pas d'id de catalogue)." % creees.size())
	return rapport


## Remet les références au format des ids de l'app et signale celles qui ne mènent nulle part.
static func _normaliser(categorie: String, id: String, fiche_source: Dictionary, tous_les_ids: Dictionary, tris: PackedStringArray, rapport: Dictionary) -> Dictionary:
	var fiche: Dictionary = _entiers(fiche_source.duplicate(true))
	if categorie == "sorts":
		var etat := str(fiche.get("etat_inflige", ""))
		if not etat.is_empty():
			var id_etat := etat if etat.begins_with("etats-") else "etats-" + etat.replace("_", "-")
			fiche["etat_inflige"] = id_etat
			if not tous_les_ids.has(id_etat):
				rapport.erreurs.append("%s : état inconnu « %s »" % [id, etat])
			elif not tris.has(str((tous_les_ids[id_etat] as Dictionary).get("tri", ""))):
				# Décision de [00] (1er décembre) : un état hors du tri importé n'est pas
				# suivi ; le sort applique l'effet décrit dans sa propre fiche.
				fiche["etat_inflige"] = ""
				rapport.avertissements.append("%s : lien vers %s ignoré (état trié %s)" % [id, id_etat, (tous_les_ids[id_etat] as Dictionary).get("tri")])
	return fiche


## Le JSON lit tous les nombres en décimaux : 12 devient 12.0. On remet en entiers
## les nombres ronds, car les règles D&D comptent en entiers (dés, CA, PV).
static func _entiers(valeur: Variant) -> Variant:
	match typeof(valeur):
		TYPE_FLOAT:
			var nombre: float = valeur
			if is_finite(nombre) and nombre == floorf(nombre) and absf(nombre) < 9.0e15:
				return int(nombre)
			return nombre
		TYPE_DICTIONARY:
			var dictionnaire: Dictionary = valeur
			for cle in dictionnaire:
				dictionnaire[cle] = _entiers(dictionnaire[cle])
			return dictionnaire
		TYPE_ARRAY:
			var liste: Array = valeur
			for i in liste.size():
				liste[i] = _entiers(liste[i])
			return liste
	return valeur


static func _fichiers_tres(dossier: String) -> PackedStringArray:
	var resultat: PackedStringArray = []
	var acces := DirAccess.open(dossier)
	if acces == null:
		return resultat
	for fichier in acces.get_files():
		if fichier.ends_with(".tres"):
			resultat.append(dossier.path_join(fichier))
	for sous_dossier in acces.get_directories():
		resultat.append_array(_fichiers_tres(dossier.path_join(sous_dossier)))
	return resultat


## Le rapport en quelques lignes lisibles.
static func resume(rapport: Dictionary) -> String:
	var lignes := PackedStringArray([
		"Import des fiches : %d créées, %d mises à jour, %d ignorées (hors tri)." % [rapport.crees, rapport.mis_a_jour, rapport.ignores],
	])
	for avertissement in rapport.avertissements:
		lignes.append("Attention : " + avertissement)
	if not rapport.orphelins.is_empty():
		lignes.append("%d fichiers ne sont plus dans l'export (non effacés) : %s" % [rapport.orphelins.size(), ", ".join(rapport.orphelins)])
	for erreur in rapport.erreurs:
		lignes.append("Erreur : " + erreur)
	return "\n".join(lignes)
