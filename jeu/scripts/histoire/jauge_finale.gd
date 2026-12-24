class_name JaugeFinale
extends RefCounted
## Les chances des héros dans la finale, montrées dès son annonce ([02], 22 déc., Proposé) :
## le joueur doit savoir si la bataille lui est défavorable avant qu'elle commence.
##
## Rien n'est simulé ici : les écrans peuvent la lire à chaque affichage. Les chances viennent
## du tableau « histoire.finale.jauge » de regles.json, mesuré d'avance (toutes les vagues à la
## suite, IA, équipement de départ), lu selon le nombre de héros, leur niveau et la force de la
## horde. Les blessures et les vagues déjà battues les corrigent ensuite (approché).

const PV_BLESSES: float = 0.75
const ECART_DE_NIVEAU: int = 15


## {chance: 0 à 100, mot: "facile", "serré" ou "défavorable", detail: une phrase}, ou {} avant
## l'annonce, après la fin, ou sans héros vivant.
static func calculer(h: Histoire, partie: Partie) -> Dictionary:
	if partie == null or not ["annoncee", "raid"].has(h.finale["etat"]):
		return {}
	var heros := GroupesHistoire.heros_vivants(partie)
	# Jauge propre à l'histoire quand [02] l'a mesurée, sinon celle de la horde.
	var regle: Dictionary = h.reglage(partie, "finale.jauge", {})
	if heros.is_empty() or regle.is_empty():
		return {}
	var niveau := GroupesHistoire.niveau_moyen(heros)
	var de_base := _chance_du_tableau(regle, heros.size(), niveau, h.force())
	var pv := _part_des_pv(heros)
	var chance := de_base / 100.0
	if h.finale["etat"] == "raid":
		chance = pow(chance, float((h.finale["vagues"] as Array).size()) / maxi(1, int(h.finale.get("nb_vagues", 1))))
	var resultat := clampi(roundi(chance * pv * 100.0), 1, 99)
	var mot := ""
	for seuil: Array in regle["mots"]:
		if resultat < int(seuil[0]):
			mot = str(seuil[1])
			break
	var manque_de_niveau := _chance_du_tableau(regle, heros.size(), 100.0, h.force()) - de_base
	return {"chance": resultat, "mot": mot, "detail": _detail(h, pv, manque_de_niveau)}


## Le tableau, interpolé entre les niveaux et les forces mesurés ; au-delà, la valeur du bord.
static func _chance_du_tableau(regle: Dictionary, nombre: int, niveau: float, force: float) -> float:
	var tableaux: Array = regle["par_nombre_de_heros"]
	var tableau: Dictionary = tableaux[mini(nombre, tableaux.size()) - 1]
	var par_niveau: Array = (tableau["chances"] as Array).map(
		func(ligne: Array) -> float: return _interpoler(regle["forces"], ligne, force))
	return _interpoler(tableau["niveaux"], par_niveau, niveau)


static func _interpoler(abscisses: Array, valeurs: Array, x: float) -> float:
	for i in range(1, abscisses.size()):
		if x < float(abscisses[i]):
			return lerpf(valeurs[i - 1], valeurs[i], clampf(inverse_lerp(float(abscisses[i - 1]), float(abscisses[i]), x), 0.0, 1.0))
	return valeurs.back()


static func _part_des_pv(heros: Array) -> float:
	var pv := 0
	var pv_max := 0
	for p: Personnage in heros:
		pv += maxi(0, p.pv)
		pv_max += p.pv_max
	return clampf(float(pv) / maxi(1, pv_max), 0.0, 1.0)


## Ce qui pèse le plus : les blessures, puis le niveau, puis l'événement qui a le plus changé
## la force de la horde dans le sens où elle penche.
static func _detail(h: Histoire, pv: float, manque_de_niveau: float) -> String:
	if pv < PV_BLESSES:
		return "Tes héros sont blessés : soigne-les avant de te battre."
	if manque_de_niveau >= ECART_DE_NIVEAU:
		return "Tes héros manquent d'expérience."
	var sens := 1.0 if h.force() > 1.0 else -1.0
	var poids := 0.0
	var raison := ""
	var textes: Dictionary = h.contenu["finale"]["raisons"]
	for id_ev: String in h.evenements:
		var issue := str(h.evenements[id_ev]["issue"])
		if issue.is_empty():
			continue
		var contenu_issue: Dictionary = h.evenement(id_ev)["issues"][issue]
		var effet := sens * float((contenu_issue["effets"] as Dictionary).get("force_finale", 0.0))
		for fait: String in contenu_issue["faits"]:
			if effet > poids and textes.has(fait):
				poids = effet
				raison = h.remplir(str(textes[fait]))
	return "Ce qui pèse le plus : %s." % raison if not raison.is_empty() else "Rien ne fait encore pencher la bataille."
