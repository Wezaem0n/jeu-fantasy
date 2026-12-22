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
## - Les fiches créées à la main dans l'app (sans ligne de catalogue) sont importées
##   quand leur type a une catégorie dans le jeu (TYPES_CREES) et que leur version
##   est un des tris importés ; leur id devient <catégorie>-<id de la fiche>.
##
## Utilisation dans l'éditeur : ouvre outils/importer_fiches.gd et fais Fichier > Exécuter.

const EXPORT_PAR_DEFAUT := "res://donnees/app/fiches-app.json"
const DOSSIER_PAR_DEFAUT := "res://donnees/fiches/"
## Type d'une fiche créée dans l'app -> catégorie du jeu. Les autres types
## (ressource, variante, amélioration, personnage) attendent leur système.
const TYPES_CREES := {"monstre": "monstres"}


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
			_ecrire(dossier_sortie, nom_categorie, id, element, fiche, importes, rapport)

	var hors_jeu := {}
	for element: Dictionary in export.get("fiches_creees_dans_l_app", []):
		var type_fiche := str(element.get("type", ""))
		var fiche_source: Dictionary = element.get("fiche", {}) if element.get("fiche") is Dictionary else {}
		if not TYPES_CREES.has(type_fiche):
			hors_jeu[type_fiche] = int(hors_jeu.get(type_fiche, 0)) + 1
			continue
		if not tris.has(str(fiche_source.get("version", ""))):
			rapport.ignores += 1
			continue
		var categorie: String = TYPES_CREES[type_fiche]
		var id := "%s-%s" % [categorie, str(fiche_source.get("id", element.get("id", ""))).replace("_", "-")]
		if tous_les_ids.has(id):
			rapport.erreurs.append("Id en double : %s (fiche créée dans l'app)" % id)
			continue
		tous_les_ids[id] = element
		var ligne := {
			"nom": fiche_source.get("nom", ""),
			"licence": fiche_source.get("licence", ""),
			"tri": fiche_source.get("version", ""),
			"catalogue": {"Créée dans l'app": str(element.get("id", "")), "Variante de": str(element.get("from", ""))},
		}
		_ecrire(dossier_sortie, categorie, id, ligne, _normaliser(categorie, id, fiche_source, tous_les_ids, tris, rapport), importes, rapport)
	for type_fiche: String in hors_jeu:
		rapport.avertissements.append("%d fiche(s) « %s » créée(s) dans l'app : pas encore de catégorie dans le jeu." % [hors_jeu[type_fiche], type_fiche])

	for chemin in _fichiers_tres(dossier_sortie):
		if not importes.has(chemin):
			rapport.orphelins.append(chemin)
	return rapport


## Écrit (ou met à jour) le .tres d'une fiche, en gardant ses réglages du jeu.
static func _ecrire(dossier_sortie: String, categorie: String, id: String, ligne: Dictionary, fiche: Dictionary, importes: Dictionary, rapport: Dictionary) -> void:
	var dossier := dossier_sortie.path_join(categorie)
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
	ressource.categorie = StringName(categorie)
	ressource.nom = str(ligne.get("nom", ""))
	ressource.sous_categorie = str(ligne.get("sous_categorie", ""))
	ressource.licence = str(ligne.get("licence", ""))
	ressource.tri = str(ligne.get("tri", ""))
	ressource.catalogue = _entiers(ligne.get("catalogue", {}) if ligne.get("catalogue") is Dictionary else {})
	ressource.fiche = fiche
	var erreur := ResourceSaver.save(ressource, chemin)
	if erreur != OK:
		rapport.erreurs.append("Écriture impossible (%s) : %s" % [error_string(erreur), chemin])
	importes[chemin] = true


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
		# Dans le jeu exporté, les .tres sont convertis et listés en « .tres.remap ».
		if fichier.ends_with(".tres.remap"):
			fichier = fichier.trim_suffix(".remap")
		if fichier.ends_with(".tres") and not resultat.has(dossier.path_join(fichier)):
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
