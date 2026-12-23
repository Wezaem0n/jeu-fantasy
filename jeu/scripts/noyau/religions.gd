class_name Religions
extends RefCounted
## Les religions de la V1 (règle « religion » de regles.json : Validé par Alexandre les 14
## et 15 déc., précisions Proposées de [03] et [05]). Rien que des calculs sur la partie :
## les ordres (OrdreChoisirReligion, OrdreRessusciter, OrdreLeguer) changent l'état.
##
## - Église de la Lumière : grands temples à son siège, à la capitale des Hommes et à la
##   capitale naine (celles qui sont sur la carte).
## - Cercle druidique : grand temple à son siège et au cercle de pierres isolé.
## - Culte du joueur : ses grands temples bâtis en ville ressuscitent.
## Un grand temple vu fait découvrir sa religion (Partie.grands_temples garde les lieux vus).

const SANS := ""
const CULTE := "culte_du_joueur"


static func _regles(partie: Partie) -> Dictionary:
	return partie.reglages.valeur("religion.religions", {})


## Les religions existantes de la V1, dans l'ordre des réglages.
static func ids(partie: Partie) -> Array[String]:
	var liste: Array[String] = []
	for id: String in _regles(partie):
		liste.append(id)
	return liste


static func nom(partie: Partie, religion: String) -> String:
	if religion == SANS:
		return "Sans religion"
	if religion == CULTE:
		return partie.nom_du_culte if not partie.nom_du_culte.is_empty() else "Ton culte"
	return str((_regles(partie).get(religion, {}) as Dictionary).get("nom", religion))


## Les grands temples de la carte : [{id, nom, religion, case}]. Calculés une fois par
## carte (quelques lieux) et gardés par la partie.
static func temples(partie: Partie) -> Array[Dictionary]:
	if partie._temples_de_la_carte != null:
		return partie._temples_de_la_carte
	var liste: Array[Dictionary] = []
	var carte := partie.monde()
	if carte != null and carte.etablissements != null:
		for religion: String in _regles(partie):
			var r: Dictionary = _regles(partie)[religion]
			var factions: Array = r.get("grands_temples", [])
			for lieu: Dictionary in carte.etablissements.lieux:
				var est_temple: bool = lieu["genre"] == "capitale" and factions.has(str(lieu["faction"]))
				if bool(r.get("cercle_isole", false)) and lieu["genre"] == "cercle_de_pierres":
					est_temple = true
				if est_temple:
					liste.append({"id": str(lieu["id"]), "nom": "Grand temple (%s)" % str(lieu["nom"]),
						"religion": religion, "case": lieu["case"]})
	partie._temples_de_la_carte = liste
	return liste


## Le grand temple de la carte sur cette case, ou {}.
static func temple_sur(partie: Partie, case_axiale: Vector2i) -> Dictionary:
	for t in temples(partie):
		if t["case"] == case_axiale:
			return t
	return {}


## Les religions découvertes : celles dont un grand temple a été vu.
static func decouvertes(partie: Partie) -> Array[String]:
	var liste: Array[String] = []
	for t in temples(partie):
		if partie.grands_temples.has(str(t["id"])) and not liste.has(str(t["religion"])):
			liste.append(str(t["religion"]))
	return liste


## L'attitude d'une religion envers le joueur : celle de sa faction au départ, un cran
## plus bas si le joueur a fondé son culte (une seule fois).
static func attitude(partie: Partie, religion: String) -> String:
	var echelle: Array = partie.reglages.valeur("religion.attitudes", ["hostile", "mefiant", "indifferent", "amical", "allie"])
	var faction := str((_regles(partie).get(religion, {}) as Dictionary).get("faction", ""))
	var fiche := partie.catalogue.fiche(StringName(faction)) if not faction.is_empty() else null
	var depart := str(fiche.valeur("attitude_depart", "indifferent")) if fiche else "indifferent"
	var rang := maxi(0, echelle.find(depart))
	if partie.religion == CULTE:
		rang = maxi(0, rang - 1)
	return str(echelle[rang])


static func _indifferente_ou_mieux(partie: Partie, religion: String) -> bool:
	var echelle: Array = partie.reglages.valeur("religion.attitudes", [])
	return echelle.find(attitude(partie, religion)) >= echelle.find("indifferent")


## Ce que coûte la résurrection dans ce temple pour le groupe du joueur : 1.0, 1.5 pour
## une autre religion indifférente ou mieux, 0.0 s'il ne ressuscite pas (sans religion,
## religion hostile ou méfiante).
static func facteur_de_prix(partie: Partie, temple: Dictionary) -> float:
	if partie.religion == SANS or temple.is_empty():
		return 0.0
	var religion := str(temple.get("religion", ""))
	if religion == partie.religion:
		return 1.0
	if _indifferente_ou_mieux(partie, religion):
		return 1.0 + float(partie.reglages.valeur("religion.majoration_autre_religion", 0.5))
	return 0.0


## Le temple où le groupe est et qui ressuscite pour lui : {id, nom, religion, facteur}, ou
## {} avec la raison dans « raison ». Le culte du joueur ressuscite dans les grands temples
## de sa ville (le groupe y est).
static func temple_ici(partie: Partie) -> Dictionary:
	if partie.religion == SANS:
		return {"raison": "Sans religion, un héros mort ne revient pas."}
	if partie.religion == CULTE and partie.en_ville() and partie.ville and partie.ville.nombre(&"batiments-grand-temple") > 0:
		return {"id": "ma-ville", "nom": "Ton grand temple", "religion": CULTE, "facteur": 1.0}
	var t := temple_sur(partie, partie.position)
	if t.is_empty():
		return {"raison": "Il faut porter le corps jusqu'à un grand temple (le petit temple ne ressuscite pas)."}
	var facteur := facteur_de_prix(partie, t)
	if facteur <= 0.0:
		return {"raison": "%s ne ressuscite pas les tiens." % nom(partie, str(t["religion"]))}
	var vu := t.duplicate()
	vu["facteur"] = facteur
	return vu


## « » si le joueur peut choisir sa religion maintenant, sinon la raison. Avec ville : au
## premier Petit temple bâti (Validé). Dans un grand temple, avec ou sans ville, 1 action
## (Proposé : le nomade n'a pas de Petit temple, et le Petit temple n'est pas encore
## constructible en ville).
static func raison_de_choisir(partie: Partie) -> String:
	if partie.religion != SANS:
		return "Ton groupe a déjà choisi : %s." % nom(partie, partie.religion)
	if not temple_sur(partie, partie.position).is_empty() or au_petit_temple(partie):
		return ""
	return "On choisit sa religion dans un grand temple, ou au premier Petit temple de sa ville."


## Vrai si le groupe est dans sa ville et qu'elle a un Petit temple.
static func au_petit_temple(partie: Partie) -> bool:
	return partie.ville != null and partie.en_ville() and partie.ville.nombre(&"batiments-petit-temple") > 0


## Les choix possibles maintenant : les religions découvertes (au moins celle du grand
## temple où il est), et le culte du joueur au Petit temple de sa ville.
static func choix_possibles(partie: Partie) -> Array[String]:
	var liste := decouvertes(partie)
	var ici := temple_sur(partie, partie.position)
	if not ici.is_empty() and not liste.has(str(ici["religion"])):
		liste.append(str(ici["religion"]))
	if au_petit_temple(partie):
		liste.append(CULTE)
	return liste


## Esprit libre (Validé) : tout le groupe tant que le joueur est sans religion.
static func esprit_libre(partie: Partie) -> bool:
	return partie.religion == SANS


## Pose Esprit libre sur les héros d'un combat qu'on prépare.
static func preparer_combat(partie: Partie, combat: Combat) -> Combat:
	var libre := esprit_libre(partie)
	for c in combat.heros():
		c.esprit_libre = libre
	return combat
