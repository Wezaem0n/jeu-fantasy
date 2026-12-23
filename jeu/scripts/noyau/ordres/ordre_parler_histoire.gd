class_name OrdreParlerHistoire
extends Ordre
## Parler pour une quête de l'histoire. Aucune action, comme OrdreParlerQuete ; le héros
## principal doit être sur place :
##   convaincre : rallier le clan rebelle (Persuasion) ou gâcher le festin (la meilleure de
##                Tromperie et Discrétion). Raté, il reste à battre le groupe voisin ;
##   interroger : un témoin de l'espion (« donneur », « allie », « garde ») ;
##   accuser    : après tous les témoins, Perspicacité. Raté, l'espion s'enfuit.
## Un test ne se retente pas : son résultat vient du flux « histoire ». DD : « histoire.quetes ».

const ETAPES := {"convaincre": "convaincre", "interroger": "enqueter", "accuser": "enqueter"}

var action: String = "convaincre"
var quete: String = ""
var pnj: String = ""


func _init(quoi: String = "convaincre", id_quete: String = "", temoin: String = "") -> void:
	action = quoi
	quete = id_quete
	pnj = temoin


func type() -> StringName:
	return &"parler_histoire"


func parametres() -> Dictionary:
	return {"action": action, "quete": quete, "pnj": pnj}


func charger_parametres(donnees: Dictionary) -> void:
	action = str(donnees.get("action", "convaincre"))
	quete = str(donnees.get("quete", ""))
	pnj = str(donnees.get("pnj", ""))


func verifier(partie: Partie) -> String:
	var h := partie.histoire
	if not ETAPES.has(action):
		return "Action inconnue : %s." % action
	var q := QuetesHistoire.de(h, quete) if h else {}
	if q.is_empty() or q["statut"] != "en_cours" or q["etape"] != ETAPES[action]:
		return "Il n'y a rien à dire pour l'instant."
	if partie.heros_principal() == null:
		return "Il faut un héros principal pour parler."
	if partie.position != (QuetesHistoire.case_du_test(h, q) if action == "convaincre" else h.lieux["base"]):
		return "Il faut être sur place pour parler."
	if (q["tests"] as Dictionary).has(action):
		return "Un test ne se retente pas."
	var interroges: Array = q["interroges"]
	if action == "interroger":
		if not QuetesHistoire.temoins(h, quete).has(pnj):
			return "Cette personne ne peut pas répondre."
		if interroges.has(pnj):
			return "Cette personne a déjà tout dit."
	elif action == "accuser" and not QuetesHistoire.temoins(h, quete).all(func(t: String) -> bool: return interroges.has(t)):
		return "Il reste des gens à interroger."
	return ""


## La chance du test, en %, montrée au joueur (même formule que les quêtes : le modificateur
## du héros principal, sans maîtrise de compétence).
func chance(partie: Partie) -> int:
	var test: Dictionary = QuetesHistoire._r(partie, quete, partie.histoire).get("test", {})
	var meilleur := -99
	for carac: String in test.get("caracteristiques", ["sagesse"]):
		meilleur = maxi(meilleur, partie.heros_principal().modificateur(carac))
	return RegleReussite.chance(meilleur, int(test.get("dd", 13)))


func appliquer(partie: Partie) -> void:
	var h := partie.histoire
	var q := QuetesHistoire.de(h, quete)
	if action == "interroger":
		(q["interroges"] as Array).append(pnj)
		partie.bus.annoncer(&"histoire_indice", {"quete": quete, "pnj": pnj, "texte": QuetesHistoire.indice(h, quete, pnj)})
		return
	var pourcent := chance(partie)
	var reussi := Hasard.flux(h.seed_partie, Histoire.DOMAINE, h.cles([quete, action])).reussite(pourcent)
	q["tests"][action] = reussi
	partie.bus.annoncer(&"test_de_dialogue", {"quete": quete, "sujet": action, "chance": pourcent, "reussi": reussi})
	if reussi:
		QuetesHistoire.finir(h, partie, q, "gagne")
	elif action == "accuser":
		QuetesHistoire.finir(h, partie, q, "perd")
	else:
		q["etape"] = "vaincre"
		var c: Vector2i = partie.population().groupes[int(q["groupe"])]["case"]
		q["case"] = [c.x, c.y]
