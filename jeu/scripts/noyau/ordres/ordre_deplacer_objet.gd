class_name OrdreDeplacerObjet
extends Ordre
## Passer des objets d'un lieu à un autre (R11 de [03], Proposé (provisoire)). Un lieu est le sac
## d'un personnage (son identifiant), « coffre » (le coffre de la ville, en ville
## seulement) ou « sol » (le butin de la case du groupe). Gratuit.
##
## Le sol ne se vide sans action que pour le butin du combat qui vient de finir (le
## partage d'après-combat) ; plus tard, reprendre le butin est OrdreRamasser (1 action).
## Un objet harmonisé qui quitte son porteur perd l'harmonisation.

const COFFRE := "coffre"
const SOL := "sol"

var de: String = ""
var vers: String = ""
var uid: String = ""
var objet: String = ""
var etat: String = "neuf"
var nombre: int = 1


func _init(depuis: String = "", jusqu_a: String = "", id_unique: String = "", id_objet: String = "", etat_objet: String = "neuf", combien: int = 1) -> void:
	de = depuis
	vers = jusqu_a
	uid = id_unique
	objet = id_objet
	etat = etat_objet
	nombre = combien


func type() -> StringName:
	return &"deplacer_objet"


func parametres() -> Dictionary:
	return {"de": de, "vers": vers, "uid": uid, "objet": objet, "etat": etat, "nombre": nombre}


func charger_parametres(donnees: Dictionary) -> void:
	de = str(donnees.get("de", ""))
	vers = str(donnees.get("vers", ""))
	uid = str(donnees.get("uid", ""))
	objet = str(donnees.get("objet", ""))
	etat = str(donnees.get("etat", "neuf"))
	nombre = int(donnees.get("nombre", 1))


## La liste d'objets d'un lieu, ou null s'il n'existe pas ici.
static func liste(partie: Partie, lieu: String) -> Variant:
	if lieu == COFFRE:
		return partie.coffre
	if lieu == SOL:
		var b := partie.butin_sur(partie.position)
		return b["objets"] if not b.is_empty() else []
	var p := partie.membre(lieu)
	return p.sac if p else null


static func raison_lieu(partie: Partie, lieu: String) -> String:
	if lieu == COFFRE:
		return "" if partie.en_ville() else "Le coffre est en ville."
	if lieu == SOL:
		return ""
	return "" if partie.membre(lieu) else "Lieu inconnu : %s." % lieu


func verifier(partie: Partie) -> String:
	if de == vers:
		return "L'objet est déjà là."
	for lieu in [de, vers]:
		var raison := raison_lieu(partie, lieu)
		if not raison.is_empty():
			return raison
	if de == SOL:
		var b := partie.butin_sur(partie.position)
		if b.is_empty():
			return "Rien au sol ici."
		if not bool(b["frais"]):
			return "Reprendre le butin laissé ici prend une action (Ramasser)."
	var source: Array = liste(partie, de)
	var deplaces: Array = []
	if not uid.is_empty():
		var i := Inventaire.indice_unique(source, uid)
		if i < 0:
			return "Cet objet n'est pas là."
		deplaces.append(source[i])
	else:
		if nombre < 1:
			return "Nombre invalide."
		if Inventaire.combien(source, objet, etat) < nombre:
			return "Il n'y en a pas assez."
		deplaces.append({"objet": objet, "etat": etat, "nombre": nombre})
	var porteur := partie.membre(vers)
	return Inventaire.raison_sac_plein(deplaces, porteur, partie.catalogue, partie.reglages) if porteur else ""


func appliquer(partie: Partie) -> void:
	var source: Array = liste(partie, de)
	var deplaces: Array = []
	if not uid.is_empty():
		var o: Dictionary = source[Inventaire.indice_unique(source, uid)]
		source.erase(o)
		deplaces.append(o)
		var porteur := partie.membre(de)
		if porteur:
			porteur.harmonises.erase(uid)
	else:
		Inventaire.changer(source, objet, etat, -nombre)
		deplaces.append({"objet": objet, "etat": etat, "nombre": nombre})
	if vers == SOL:
		partie.deposer_butin(partie.position, deplaces, 0)
	else:
		Inventaire.verser(deplaces, liste(partie, vers))
	if de == SOL:
		var b := partie.butin_sur(partie.position)
		if (b["objets"] as Array).is_empty() and int(b["or_pc"]) == 0:
			partie.butin_au_sol.erase(b)
	partie.bus.annoncer(&"objet_deplace", parametres())
