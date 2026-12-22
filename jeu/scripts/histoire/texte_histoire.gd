class_name TexteHistoire
extends RefCounted
## Remplit les {marqueurs} des textes d'une histoire (fil [04]) en gardant un français juste :
## « de le tertre » devient « du tertre », « de Uzgar » devient « d'Uzgar », et un nom qui
## commence une phrase prend sa majuscule.

const VOYELLES: String = "aeiouyàâäéèêëîïôöùûü"
## Les mots qui s'élident devant une voyelle, et leur forme élidée.
const ELISIONS := {"de ": "d'", "que ": "qu'"}

static var _marqueur := RegEx.create_from_string("\\{(\\w+)\\}")


static func remplir(texte: String, roles: Dictionary) -> String:
	var sortie := ""
	var depuis := 0
	for trouve in _marqueur.search_all(texte):
		sortie += texte.substr(depuis, trouve.get_start() - depuis)
		depuis = trouve.get_end()
		var cle := trouve.get_string(1)
		if not roles.has(cle):
			push_error("Marqueur d'histoire inconnu : %s" % cle)
			sortie += trouve.get_string()
			continue
		sortie = _ajouter(sortie, str(roles[cle]))
	return sortie + texte.substr(depuis)


## Les marqueurs d'un texte, dans l'ordre.
static func marqueurs(texte: String) -> Array[String]:
	var liste: Array[String] = []
	for trouve in _marqueur.search_all(texte):
		liste.append(trouve.get_string(1))
	return liste


## « de » + nom : « du col », « des mines », « d'Uzgar », « de la tour ».
static func de(nom: String) -> String:
	return _ajouter("de ", nom)


## « à » + nom : « au col », « aux mines », « à la tour ».
static func a(nom: String) -> String:
	return _ajouter("à ", nom)


static func majuscule(texte: String) -> String:
	return texte.substr(0, 1).to_upper() + texte.substr(1)


static func _ajouter(debut: String, valeur: String) -> String:
	if valeur.is_empty():
		return debut
	if _commence_une_phrase(debut):
		return debut + majuscule(valeur)
	for contraction: Array in [["de ", "le ", "du "], ["de ", "les ", "des "], ["à ", "le ", "au "], ["à ", "les ", "aux "]]:
		if _finit_par_le_mot(debut, contraction[0]) and valeur.begins_with(contraction[1]):
			return debut.left(-(contraction[0] as String).length()) + contraction[2] + valeur.substr((contraction[1] as String).length())
	if VOYELLES.contains(valeur.left(1).to_lower()):
		for mot: String in ELISIONS:
			if _finit_par_le_mot(debut, mot):
				return debut.left(-mot.length()) + ELISIONS[mot] + valeur
	return debut + valeur


## Vrai si « debut » finit par ce mot entier (« de » mais pas « grande »).
static func _finit_par_le_mot(debut: String, mot: String) -> bool:
	if not debut.ends_with(mot):
		return false
	var avant := debut.left(-mot.length())
	return avant.is_empty() or " '«(".contains(avant.right(1))


static func _commence_une_phrase(debut: String) -> bool:
	return debut.is_empty() or [". ", "! ", "? ", "« "].any(func(fin: String) -> bool: return debut.ends_with(fin))
