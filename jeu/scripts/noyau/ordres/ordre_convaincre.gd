class_name OrdreConvaincre
extends Ordre
## Quête Parler du tableau ([04], Proposé) : sur la case du groupe, le héros principal le
## convainc de partir (Persuasion : modificateur de Charisme contre le DD de la taille ;
## Provisoire (fil [06]) : sans maîtrise, un seul essai) ou le paie (la moitié des points
## de menace, en po). Sans coût d'action. Réussi ou payé, le groupe quitte la carte.

var quete: String = ""
var payer: bool = false


func _init(id_quete: String = "", en_payant: bool = false) -> void:
	quete = id_quete
	payer = en_payant


func type() -> StringName:
	return &"convaincre"


func parametres() -> Dictionary:
	return {"quete": quete, "payer": payer}


func charger_parametres(donnees: Dictionary) -> void:
	quete = str(donnees.get("quete", ""))
	payer = bool(donnees.get("payer", false))


static func chance(partie: Partie, q: Dictionary) -> int:
	var heros := partie.heros_principal()
	return RegleReussite.chance(heros.modificateur("charisme") if heros else 0, int(q.get("parler_dd", 13)))


func verifier(partie: Partie) -> String:
	var q := partie.quete(quete)
	if q.is_empty() or q.get("type", "") != "parler":
		return "Quête inconnue."
	if q["statut"] != "acceptee":
		return "Il faut d'abord accepter la quête."
	if TableauQuetes.a_convaincre_ici(partie) != q:
		return "Le groupe n'est pas ici."
	if partie.heros_principal() == null:
		return "Il faut un héros principal pour parlementer."
	if payer:
		if partie.tresor_pc < int(q["payer_po"]) * 100:
			return "Il faut %d po (trésor : %d po)." % [int(q["payer_po"]), partie.tresor_pc / 100]
	elif (q["tests"] as Dictionary).has("convaincre"):
		return "Ils ne t'écoutent plus : paie, ou bats-toi."
	return ""


func appliquer(partie: Partie) -> void:
	var q := partie.quete(quete)
	if payer:
		partie.tresor_pc -= int(q["payer_po"]) * 100
		TableauQuetes.groupe_convaincu(partie, q)
		return
	var c := chance(partie, q)
	var reussi := Hasard.flux(partie.hasard.seed_partie, QueteJ1.DOMAINE, [quete, "convaincre"]).reussite(c)
	q["tests"]["convaincre"] = reussi
	partie.bus.annoncer(&"test_de_dialogue", {"quete": quete, "sujet": "convaincre", "chance": c, "reussi": reussi})
	if reussi:
		TableauQuetes.groupe_convaincu(partie, q)
