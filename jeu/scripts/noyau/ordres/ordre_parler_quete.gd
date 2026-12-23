class_name OrdreParlerQuete
extends Ordre
## Parler au donneur d'une quête (dialogue de [04] 4.2) : parler ne coûte aucune action.
## Le donneur est en ville (pour un nomade : au village PNJ le plus proche du départ) : le
## héros principal doit y être, sauf pour abandonner.
##   accepter   : l'échéance part du jour d'acceptation (jour + délai) ;
##   details    : Perspicacité DD 10, révèle le nombre de salles et le chef ;
##   negocier   : Persuasion DD 12, avantage si le donneur est amical : prime × 1,25 ;
##   rendre     : objectif rempli, la récompense (or, XP pour chaque héros, renommée) ;
##   abandonner : la quête échoue.
## Un test ne se retente pas : son résultat vient du flux « quete » de la quête.

const ACTIONS: Array[String] = ["accepter", "details", "negocier", "rendre", "abandonner"]

var action: String = "accepter"
var quete: String = QueteJ1.ID


func _init(quoi: String = "accepter", id_quete: String = QueteJ1.ID) -> void:
	action = quoi
	quete = id_quete


func type() -> StringName:
	return &"parler_quete"


func parametres() -> Dictionary:
	return {"action": action, "quete": quete}


func charger_parametres(donnees: Dictionary) -> void:
	action = str(donnees.get("action", "accepter"))
	quete = str(donnees.get("quete", QueteJ1.ID))


func verifier(partie: Partie) -> String:
	if not ACTIONS.has(action):
		return "Action inconnue : %s." % action
	var q := partie.quete(quete)
	if q.is_empty():
		return "Quête inconnue."
	if partie.heros_principal() == null:
		return "Il faut un héros principal pour parler au donneur."
	var ici: Variant = QueteJ1.case_du_donneur(q, partie.ville)
	if action != "abandonner" and (ici == null or partie.position != ici):
		return "Le donneur est à %s." % str(q.get("lieu_donneur", "la ville")) if q.has("lieu_donneur") else "Le donneur est en ville."
	match action:
		"accepter":
			if q["statut"] != "offerte":
				return "Cette quête n'est plus offerte."
			if partie.horloge.jour > int(q["accepter_avant"]):
				return "Le donneur a trouvé quelqu'un d'autre."
			var max_actives := int(partie.reglages.valeur("quetes.tableau.quetes_actives_max", 5))
			if TableauQuetes.actives(partie) >= max_actives:
				return "Tu as déjà %d quêtes en cours." % max_actives
			var raison_tableau := TableauQuetes.raison_d_accepter(partie, q)
			if not raison_tableau.is_empty():
				return raison_tableau
		"details", "negocier":
			if q["statut"] != "offerte":
				return "On ne discute plus : la quête est %s." % q["statut"]
			if (q["tests"] as Dictionary).has(action):
				return "Un test ne se retente pas."
		"rendre":
			if q["statut"] != "objectif_rempli":
				return "L'objectif n'est pas rempli."
		"abandonner":
			if q["statut"] not in ["acceptee", "objectif_rempli"]:
				return "Cette quête n'est pas en cours."
	return ""


func appliquer(partie: Partie) -> void:
	var q := partie.quete(quete)
	match action:
		"accepter":
			q["echeance"] = partie.horloge.jour + int(q["delai_jours"])
			q["statut"] = "acceptee"
			TableauQuetes.au_depart(partie, q)
			var deja := TableauQuetes.objectif_rempli(partie, q) if TableauQuetes.est_du_tableau(q) \
				else QueteJ1.salles_habitees(q).all(func(s: int) -> bool: return (q["salles_faites"] as Array).has(s))
			if deja:
				q["statut"] = "objectif_rempli"
			partie.bus.annoncer(&"quete_acceptee", {"quete": quete, "echeance": q["echeance"]})
		"details", "negocier":
			var chance := QueteJ1.chance_du_test(q, action, partie.heros_principal(), partie.reglages)
			var flux := Hasard.flux(partie.hasard.seed_partie, QueteJ1.DOMAINE, [quete, action])
			var reussi := flux.reussite(chance)
			q["tests"][action] = reussi
			if reussi and action == "details":
				q["revele"] = ["nb_salles", "chef"]
			elif reussi and action == "negocier":
				var facteur := float(partie.reglages.valeur("quetes.test_negocier", {}).get("facteur_prime", 1.25))
				q["or_po"] = roundi(int(q["or_base_po"]) * facteur)
			partie.bus.annoncer(&"test_de_dialogue", {"quete": quete, "sujet": action, "chance": chance, "reussi": reussi})
		"rendre":
			var or_po := int(q["or_po"])
			if bool(q["chef_enfui"]):
				or_po = roundi(or_po * float(partie.reglages.valeur("quetes.part_or_chef_enfui", 0.5)))
			# Livrer ([04]) : la ressource est remboursée en plus de la prime.
			or_po += int(q.get("remboursement_po", 0))
			partie.tresor_pc += or_po * 100
			var xp := QueteJ1.xp_de_recompense(q, partie.heros_principal().niveau, partie.reglages)
			for p in partie.groupe.duplicate():
				partie.donner_xp(p, xp)
			var faction := str(q["donneur"].get("faction", ""))
			partie.renommee[faction] = int(partie.renommee.get(faction, 0)) + int(q["renommee"])
			q["statut"] = "reussie"
			partie.bus.annoncer(&"quete_reussie", {"quete": quete, "or_po": or_po, "xp": xp, "partielle": bool(q["chef_enfui"])})
		"abandonner":
			partie.echouer_quete(q, "abandon")
