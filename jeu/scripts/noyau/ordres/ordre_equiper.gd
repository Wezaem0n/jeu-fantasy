class_name OrdreEquiper
extends Ordre
## Porter ou ranger un objet (R11 de [03], Proposé (provisoire)) : l'objet vient du sac du personnage
## (un objet unique par son uid, ou un objet d'une pile par objet et état) et va à
## l'emplacement donné ; ce qui l'occupait retourne au sac. Sans objet, l'emplacement se
## vide dans le sac. Gratuit (Proposé, provisoire), hors combat.

var personnage: String = ""
var emplacement: String = ""
var uid: String = ""
var objet: String = ""
var etat: String = "neuf"


func _init(id_personnage: String = "", vers: String = "", id_unique: String = "", id_objet: String = "", etat_objet: String = "neuf") -> void:
	personnage = id_personnage
	emplacement = vers
	uid = id_unique
	objet = id_objet
	etat = etat_objet


func type() -> StringName:
	return &"equiper"


func parametres() -> Dictionary:
	return {"personnage": personnage, "emplacement": emplacement, "uid": uid, "objet": objet, "etat": etat}


func charger_parametres(donnees: Dictionary) -> void:
	personnage = str(donnees.get("personnage", ""))
	emplacement = str(donnees.get("emplacement", ""))
	uid = str(donnees.get("uid", ""))
	objet = str(donnees.get("objet", ""))
	etat = str(donnees.get("etat", "neuf"))


func ranger() -> bool:
	return uid.is_empty() and objet.is_empty()


## L'objet à porter tel qu'il est dans le sac ({} s'il n'y est pas).
func _objet_du_sac(p: Personnage) -> Dictionary:
	if not uid.is_empty():
		var i := Inventaire.indice_unique(p.sac, uid)
		return p.sac[i] if i >= 0 else {}
	if Inventaire.combien(p.sac, objet, etat) > 0:
		return {"objet": objet, "etat": etat}
	return {}


func verifier(partie: Partie) -> String:
	var p := partie.membre(personnage)
	if p == null:
		return "Personnage inconnu : %s." % personnage
	if not Inventaire.EMPLACEMENTS.has(emplacement):
		return "Emplacement inconnu : %s." % emplacement
	if ranger():
		return "" if not Inventaire.porte(p, emplacement).is_empty() else "Rien à ranger."
	var o := _objet_du_sac(p)
	if o.is_empty():
		return "Cet objet n'est pas dans le sac de %s." % p.nom
	return Inventaire.raison_equiper(p, o, emplacement, partie.catalogue)


func appliquer(partie: Partie) -> void:
	var p := partie.membre(personnage)
	if ranger():
		Inventaire.retirer(p, emplacement)
	else:
		var o: Dictionary
		if not uid.is_empty():
			o = p.sac[Inventaire.indice_unique(p.sac, uid)]
			p.sac.erase(o)
		else:
			Inventaire.changer(p.sac, objet, etat, -1)
			o = Inventaire.nouvel_unique(partie.nouvel_uid(), objet, etat)
		Inventaire.equiper(p, o, emplacement, partie.catalogue)
	partie.bus.annoncer(&"equipement_change", {"personnage": personnage, "emplacement": emplacement})
