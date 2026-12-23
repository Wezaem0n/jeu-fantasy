class_name ModeleHistoire
extends RefCounted
## Ce que les écrans de l'histoire montrent, lu dans Partie.histoire (aucun nœud, aucun
## changement d'état) : la quête à suivre, à qui parler ici, les titres, les conséquences
## d'un choix, ce qui renforce ou affaiblit la horde. Les titres des écrans sont dans
## donnees/textes/histoire_ecrans.json (Provisoire, relecture [04]).

const CHEMIN_TEXTES := "res://donnees/textes/histoire_ecrans.json"

static var _textes: Dictionary = {}


static func textes() -> Dictionary:
	if _textes.is_empty():
		var f := FileAccess.open(CHEMIN_TEXTES, FileAccess.READ)
		if f:
			var lu: Variant = JSON.parse_string(f.get_as_text())
			_textes = lu if lu is Dictionary else {}
	return _textes


static func active(partie: Partie) -> bool:
	return partie != null and partie.histoire != null


## Histoire.intrigue du jour ; avec la partie quand le moteur la prend (la jauge de [02]
## regarde les héros, PR 69), sinon sans.
static func intrigue(partie: Partie) -> Dictionary:
	var h := partie.histoire
	for m: Dictionary in h.get_method_list():
		if m["name"] == "intrigue" and (m["args"] as Array).size() >= 2:
			return h.call("intrigue", partie.horloge.jour, partie)
	return h.intrigue(partie.horloge.jour)


static func remplir(partie: Partie, texte: String) -> String:
	return partie.histoire.remplir(texte) if active(partie) else texte


## Le titre d'un événement : celui de sa quête, sinon celui des écrans, sinon son annonce.
static func titre_evenement(partie: Partie, id_ev: String) -> String:
	var h := partie.histoire
	var q := QuetesHistoire.de(h, id_ev)
	if not q.is_empty():
		return str(q["titre"])
	var titres: Dictionary = textes().get("evenements", {})
	return remplir(partie, str(titres.get(id_ev, "Des nouvelles de la horde")))


## Ce que change une issue, en clair : « 20 vivres en moins, 8 habitants en plus ».
static func consequence(partie: Partie, id_ev: String, issue: String) -> String:
	var e := partie.histoire.evenement(id_ev)
	if e.is_empty():
		return ""
	var effets: Dictionary = e["issues"][issue]["effets"]
	var morceaux: Array[String] = []
	var vivres := int(effets.get("nourriture", 0))
	if vivres != 0:
		morceaux.append("%d vivres en %s" % [absi(vivres), "moins" if vivres < 0 else "plus"])
	var habitants := int(effets.get("habitants", 0))
	if habitants != 0:
		morceaux.append("%d habitants en %s" % [absi(habitants), "moins" if habitants < 0 else "plus"])
	var force := float(effets.get("force_finale", 0.0))
	if force < 0.0:
		morceaux.append("la horde sera plus faible")
	elif force > 0.0:
		morceaux.append("la horde sera plus forte")
	return ", ".join(morceaux)


## La quête de l'histoire à suivre (la plus pressée), au format de ModelePartie.quete_en_cours.
static func quete_en_cours(partie: Partie) -> Dictionary:
	if not active(partie):
		return {}
	var choisie := {}
	for q: Dictionary in partie.histoire.quetes:
		if q["statut"] == "en_cours" and (choisie.is_empty() or int(q["echeance"]) < int(choisie["echeance"])):
			choisie = q
	if choisie.is_empty():
		return {}
	var c := QuetesHistoire.case_de(choisie)
	return {"titre": str(choisie["titre"]), "etape": etape(partie, str(choisie["etape"])),
		"echeance": "Dernier jour : %d" % int(choisie["echeance"]), "recompense": "la horde affaiblie",
		"cible": c if c != partie.position else null, "id": str(choisie["id"])}


## Ce qu'il faut faire pour une étape de quête (« revenir » a sa phrase pour un nomade).
static func etape(partie: Partie, id_etape: String) -> String:
	var etapes: Dictionary = textes().get("etapes", {})
	if partie.est_nomade() and etapes.has(id_etape + "_nomade"):
		return remplir(partie, str(etapes[id_etape + "_nomade"]))
	return remplir(partie, str(etapes.get(id_etape, "")))


## Un texte des écrans, dans sa version nomade s'il en a une (« regle » → « regle_nomade »).
static func texte(partie: Partie, groupe: String, cle: String) -> String:
	var g: Dictionary = textes().get(groupe, {})
	if partie.est_nomade() and g.has(cle + "_nomade"):
		return remplir(partie, str(g[cle + "_nomade"]))
	return remplir(partie, str(g.get(cle, "")))


## À qui parler ici pour l'histoire : {genre: "convaincre"|"enquete", quete}, ou {}.
static func a_parler(partie: Partie) -> Dictionary:
	if not active(partie):
		return {}
	var h := partie.histoire
	for q: Dictionary in h.quetes:
		if q["statut"] != "en_cours":
			continue
		if q["etape"] == "convaincre" and partie.position == QuetesHistoire.case_du_test(h, q) and not (q["tests"] as Dictionary).has("convaincre"):
			return {"genre": "convaincre", "quete": str(q["id"])}
		if q["etape"] == "enqueter" and partie.position == h.lieux.get("base"):
			return {"genre": "enquete", "quete": str(q["id"])}
	return {}


## Les choix qui attendent une réponse (Histoire.choix_en_attente), avec leur titre.
static func choix(partie: Partie) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	if active(partie):
		for c: Dictionary in partie.histoire.choix_en_attente():
			liste.append(c.merged({"titre": titre_evenement(partie, str(c["id"]))}))
	return liste


## Ce qui renforce ou affaiblit la horde : {renforce: [phrases], affaiblit: [phrases]}. Le sens
## d'une raison vient de l'issue qui a posé son fait (effet « force_finale »).
static func raisons_triees(partie: Partie) -> Dictionary:
	var h := partie.histoire
	var tri := {"renforce": [], "affaiblit": []}
	var textes_raisons: Dictionary = h.contenu["finale"]["raisons"]
	for fait: String in textes_raisons:
		if not h.faits.has(fait):
			continue
		if fait == "allie_ami" and (h.faits.has("allie_sauve") or h.faits.has("allie_mort")):
			continue
		var sens := 0.0
		for e: Dictionary in h.contenu["evenements"]:
			for issue: String in e["issues"]:
				if (e["issues"][issue]["faits"] as Array).has(fait):
					sens += float((e["issues"][issue]["effets"] as Dictionary).get("force_finale", 0.0))
		(tri["affaiblit" if sens < 0.0 else "renforce"] as Array).append(_majuscule(h.remplir(str(textes_raisons[fait]))))
	return tri


## Les mots de la force, du plus faible au plus fort, et l'indice du mot actuel.
static func echelle_de_force(partie: Partie) -> Array:
	var h := partie.histoire
	var mots: Array = []
	for seuil: Array in h.contenu["finale"]["mots_force"]["seuils"]:
		mots.append(str(seuil[1]))
	return [mots, mots.find(h.mot_de_la_force())]


## Le témoin vu par l'écran : {nom, role, buste ou icone}.
static func temoin(partie: Partie, pnj: String) -> Dictionary:
	var t: Dictionary = (textes().get("temoins", {}) as Dictionary).get(pnj, {"nom": pnj, "role": ""})
	var vu := t.duplicate()
	vu["nom"] = remplir(partie, str(t.get("nom", pnj)))
	vu["role"] = remplir(partie, str(t.get("role", "")))
	# Le donneur du jour 1 : « Le marchand » ou « La prêtresse », avec son buste.
	if pnj == "donneur" and not partie.quetes.is_empty():
		var id_donneur := str((partie.quetes[0].get("donneur", {}) as Dictionary).get("id", ""))
		var fonction := str(RolesHistoire.FONCTION_DU_DONNEUR.get(id_donneur, ""))
		if not fonction.is_empty():
			vu["nom"] = _majuscule(fonction)
		vu["buste"] = str((t.get("bustes", {}) as Dictionary).get(id_donneur, t.get("buste", "marchand")))
	return vu


## Le numéro de la vague qu'on combat (1 pour la première), ou 0 hors de la finale.
static func vague_en_cours(partie: Partie) -> int:
	if not active(partie) or partie.histoire.finale["etat"] != "raid":
		return 0
	var f: Dictionary = partie.histoire.finale
	return int(f.get("nb_vagues", 0)) - (f["vagues"] as Array).size() + 1


static func _majuscule(texte: String) -> String:
	return texte.substr(0, 1).to_upper() + texte.substr(1)
