class_name Sauvegarde
extends RefCounted
## Écrire et relire une partie sans jamais la perdre (tâche 6.2, partie qui ne dépend pas de D1).
##
## - Fichier JSON compressé : lisible pour déboguer, stable d'une version à l'autre.
## - Écriture sûre : on écrit un fichier temporaire, on vérifie qu'il se relit,
##   puis on le met à la place de l'ancien. Une coupure au mauvais moment laisse
##   toujours une partie entière.
## - La copie précédente est gardée en « .bak » : elle ne sert que si le fichier
##   principal est abîmé, jamais à revenir en arrière.
## Quand sauvegarder : SauvegardeContinue. Ce que le joueur peut recharger (D1) :
## en Héroïque, seulement la dernière écriture ; en Récit, aussi l'aube d'un des
## 3 derniers jours (copies « aube-N.sav » rangées à côté de la partie).

const DOSSIER: String = "user://parties/"
const NOM_FICHIER: String = "partie.sav"


## Le chemin de la sauvegarde d'une partie, rangée par code de seed.
static func chemin_pour(partie: Partie) -> String:
	return DOSSIER.path_join(Hasard.seed_vers_code(partie.hasard.seed_partie)).path_join(NOM_FICHIER)


static func ecrire(partie: Partie, chemin: String) -> Error:
	var erreur := DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	if erreur != OK:
		return erreur
	var texte := JSON.stringify(partie.vers_dict(), "", true)
	var temporaire := chemin + ".tmp"
	erreur = _ecrire_texte(temporaire, texte)
	if erreur != OK:
		return erreur
	# On ne remplace l'ancienne sauvegarde que si la nouvelle se relit à l'identique.
	if _lire_texte(temporaire) != texte:
		DirAccess.remove_absolute(temporaire)
		return ERR_FILE_CORRUPT
	var secours := chemin + ".bak"
	if FileAccess.file_exists(chemin):
		if FileAccess.file_exists(secours):
			DirAccess.remove_absolute(secours)
		erreur = DirAccess.rename_absolute(chemin, secours)
		if erreur != OK:
			return erreur
	return DirAccess.rename_absolute(temporaire, chemin)


## Relit une partie. Si le fichier est abîmé, essaie la copie de secours.
## Renvoie null si rien n'est lisible.
static func lire(chemin: String, catalogue_du_jeu: Catalogue = null) -> Partie:
	for candidat in [chemin, chemin + ".bak"]:
		if not FileAccess.file_exists(candidat):
			continue
		var lecteur := JSON.new()
		if lecteur.parse(_lire_texte(candidat)) == OK and lecteur.data is Dictionary:
			var donnees: Dictionary = lecteur.data
			var partie := Partie.depuis_dict(donnees, catalogue_du_jeu)
			if partie:
				return partie
		push_warning("Sauvegarde illisible : %s" % candidat)
	return null


## Mode Récit : le chemin de la copie gardée à l'aube du jour donné.
static func chemin_aube(chemin: String, jour: int) -> String:
	return chemin.get_base_dir().path_join("aube-%d.sav" % jour)


## Mode Récit : les jours dont l'aube est gardée, du plus ancien au plus récent.
static func aubes_disponibles(chemin: String) -> Array[int]:
	var jours: Array[int] = []
	var dossier := DirAccess.open(chemin.get_base_dir())
	if dossier == null:
		return jours
	for nom in dossier.get_files():
		if nom.begins_with("aube-") and nom.ends_with(".sav") and nom.trim_prefix("aube-").trim_suffix(".sav").is_valid_int():
			jours.append(int(nom.trim_prefix("aube-").trim_suffix(".sav")))
	jours.sort()
	return jours


## Mode Récit : garde la partie telle qu'elle est à l'aube de son jour, et oublie
## les aubes plus anciennes que les « gardees » derniers jours.
static func garder_aube(partie: Partie, chemin: String, gardees: int) -> Error:
	var jour := partie.horloge.jour
	var erreur := ecrire(partie, chemin_aube(chemin, jour))
	if erreur != OK:
		return erreur
	for ancien in aubes_disponibles(chemin):
		if ancien <= jour - gardees or ancien > jour:
			_effacer(chemin_aube(chemin, ancien))
	return OK


## Mode Récit : revient à l'aube d'un jour gardé. La copie devient la partie en
## cours (fichier principal) et les aubes d'après sont oubliées : ce futur n'a
## pas eu lieu. Renvoie null si la partie n'est pas en Récit ou si l'aube n'est pas gardée.
static func revenir_a_l_aube(chemin: String, jour: int, catalogue_du_jeu: Catalogue = null) -> Partie:
	if not aubes_disponibles(chemin).has(jour):
		push_warning("Aucune aube gardée pour le jour %d." % jour)
		return null
	var partie := lire(chemin_aube(chemin, jour), catalogue_du_jeu)
	if partie == null:
		return null
	if partie.mode_sauvegarde() != &"recit":
		push_warning("Retour à l'aube refusé : la partie n'est pas en mode Récit.")
		return null
	if ecrire(partie, chemin) != OK:
		return null
	for apres in aubes_disponibles(chemin):
		if apres > jour:
			_effacer(chemin_aube(chemin, apres))
	return partie


static func _effacer(chemin: String) -> void:
	for suffixe in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(chemin + suffixe):
			DirAccess.remove_absolute(chemin + suffixe)


static func existe(chemin: String) -> bool:
	return FileAccess.file_exists(chemin) or FileAccess.file_exists(chemin + ".bak")


static func _ecrire_texte(chemin: String, texte: String) -> Error:
	var fichier := FileAccess.open_compressed(chemin, FileAccess.WRITE, FileAccess.COMPRESSION_GZIP)
	if fichier == null:
		return FileAccess.get_open_error()
	fichier.store_string(texte)
	fichier.close()
	return OK


static func _lire_texte(chemin: String) -> String:
	# Un fichier compressé par Godot commence par « GCPF » : sinon il est abîmé,
	# et on évite une erreur du moteur en essayant de le décompresser.
	var brut := FileAccess.open(chemin, FileAccess.READ)
	if brut == null or brut.get_length() < 4 or brut.get_buffer(4).get_string_from_ascii() != "GCPF":
		return ""
	brut.close()
	var fichier := FileAccess.open_compressed(chemin, FileAccess.READ, FileAccess.COMPRESSION_GZIP)
	if fichier == null:
		return ""
	var texte := fichier.get_as_text()
	fichier.close()
	return texte
