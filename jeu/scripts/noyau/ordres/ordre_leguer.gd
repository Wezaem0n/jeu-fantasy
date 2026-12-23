class_name OrdreLeguer
extends Ordre
## Héritage (Validé ; détails de [03], Proposé) : après une mort sans religion, le joueur
## choisit 1 objet que portait le mort et le héros vivant qui le reçoit, dans son sac ;
## l'objet est harmonisé d'office s'il en demande une et qu'il reste une place. Le reste
## de l'équipement reste sur le corps. Sans coût d'action. Un uid vide : ne rien prendre.

var objet: String = ""
var receveur: String = ""


func _init(uid: String = "", id_receveur: String = "") -> void:
	objet = uid
	receveur = id_receveur


func type() -> StringName:
	return &"leguer"


func parametres() -> Dictionary:
	return {"objet": objet, "receveur": receveur}


func charger_parametres(donnees: Dictionary) -> void:
	objet = str(donnees.get("objet", ""))
	receveur = str(donnees.get("receveur", ""))


func possible_pendant_la_succession() -> bool:
	return true


func _mort(partie: Partie) -> Personnage:
	for p in partie.morts:
		if p.identifiant == str(partie.heritage_a_choisir.get("mort", "")):
			return p
	return null


func verifier(partie: Partie) -> String:
	if partie.heritage_a_choisir.is_empty():
		return "Rien à léguer."
	if objet.is_empty():
		return ""
	if not (partie.heritage_a_choisir.get("objets", []) as Array).has(objet):
		return "Le mort ne portait pas cet objet."
	var p := partie.membre(receveur)
	if p == null or not p.est_vivant():
		return "Il faut choisir un héros vivant."
	var mort := _mort(partie)
	if mort == null:
		return "Rien à léguer."
	for emplacement: String in Inventaire.EMPLACEMENTS:
		var o := Inventaire.porte(mort, emplacement)
		if o.get("uid", "") == objet:
			return Inventaire.raison_sac_plein([o], p, partie.catalogue, partie.reglages)
	return "Le mort ne portait pas cet objet."


func appliquer(partie: Partie) -> void:
	var mort := _mort(partie)
	partie.heritage_a_choisir = {}
	if objet.is_empty() or mort == null:
		return
	var p := partie.membre(receveur)
	for emplacement: String in Inventaire.EMPLACEMENTS:
		var o := Inventaire.porte(mort, emplacement)
		if o.get("uid", "") == objet:
			mort.equipe.erase(emplacement)
			mort.harmonises.erase(objet)
			p.sac.append(o)
			if bool(o.get("harmonisation", false)) and p.harmonises.size() < Inventaire.MAX_HARMONISES:
				p.harmonises.append(objet)
			partie.bus.annoncer(&"objet_legue", {"mort": mort.identifiant, "receveur": p.identifiant, "objet": str(o["objet"])})
			return
