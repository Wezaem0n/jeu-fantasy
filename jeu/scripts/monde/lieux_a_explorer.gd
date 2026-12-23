class_name LieuxAExplorer
## Les lieux à explorer (lieux_et_raids_v1 de [05], partie 1 ; chiffres Proposés, section
## « lieux » de regles.json). Un lieu, c'est un site de repaire de Population : les groupes
## en repaire posés sur une même case (ni site de quête, ni groupe d'une histoire).
##
## - Type du lieu : sans hasard, d'après le groupe le plus fort (XP × nombre) et la case.
## - Découverte : à 1 case, si la meilleure Perception passive atteint le DD du type ; sur
##   la case même, toujours. XP d'exploration de Partie.trouver_lieu.
## - Entrer (OrdreEntrerLieu, sans action) : un seul test de piège ; les salles sont fixées,
##   une par groupe vivant, le plus fort en dernier. Chaque salle se combat (1 action),
##   dans l'ordre ; on peut sortir entre deux salles.
## - Amas : quand la dernière salle tombe, 112,5 % de la valeur de tous les groupes du site
##   (Tresor), × 2 pour un dragon, × 0,5 pour un site repeuplé.
## - Repousse : un site vidé reste fermé « reapparition » semaines (fiche Structure) ; 0 =
##   jamais repeuplé.
##
## L'état de chaque site est dans Partie.lieux_etat[id] :
## {entre, salles: [ids de groupes], xp, vide_le, repeuple}.

const DOMAINE := "lieux"


static func _r(partie: Partie, cle: String, defaut: Variant) -> Variant:
	return partie.reglages.valeur("lieux." + cle, defaut)


static func actif(partie: Partie) -> bool:
	return partie.lancement != null and bool(_r(partie, "actif", true))


## Un groupe d'un lieu à explorer : en repaire, ni gardien d'un site de quête ni posé par
## une histoire, ni des civils (on ne pille pas un hameau).
static func est_du_lieu(g: Dictionary) -> bool:
	return bool(g.get("repaire", false)) and not g.has("site") and not g.has("histoire") \
		and not (Population.effectif(g) > 0 and TableauQuetes._civils(g))


## Tous les sites de repaire de la carte : [{id, zone, case}] (gardés tant que la
## population est la même : ses sites ne bougent plus une fois posés).
static func sites(partie: Partie) -> Array[Dictionary]:
	var pop := partie.population()
	if partie._lieux_cache.get("population") == pop:
		return partie._lieux_cache["sites"]
	var liste: Array[Dictionary] = []
	var par_case := {}
	var zones: Array = pop.sites.keys()
	zones.sort()
	for zone: int in zones:
		var cases: Array = pop.sites[zone]
		for i in cases.size():
			var s := {"id": "site-%d-%d" % [zone, i], "zone": zone, "case": cases[i]}
			liste.append(s)
			if not par_case.has(cases[i]):
				par_case[cases[i]] = s
	partie._lieux_cache = {"population": pop, "sites": liste, "par_case": par_case}
	return liste


static func site(partie: Partie, id: String) -> Dictionary:
	for s in sites(partie):
		if s["id"] == id:
			return s
	return {}


## Le site de cette case, ou {}.
static func site_sur(partie: Partie, c: Vector2i) -> Dictionary:
	sites(partie)
	return (partie._lieux_cache["par_case"] as Dictionary).get(c, {})


## Le site d'un groupe du lieu, ou {}.
static func site_du_groupe(partie: Partie, g: Dictionary) -> Dictionary:
	if not est_du_lieu(g):
		return {}
	return site_sur(partie, g["case"])


## Les groupes vivants du site, du plus faible au plus fort (à égalité, par id).
static func groupes(partie: Partie, s: Dictionary) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for g in partie.population().groupes_sur(s["case"]):
		if est_du_lieu(g):
			liste.append(g)
	var cat := partie.catalogue
	liste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := points(a, cat)
		var pb := points(b, cat)
		return pa < pb or (pa == pb and int(a["id"]) < int(b["id"])))
	return liste


## Les points d'un groupe : XP × nombre, membre par membre.
static func points(g: Dictionary, catalogue: Catalogue) -> int:
	var total := 0
	for id: StringName in g["membres"]:
		total += int(g["membres"][id]) * _xp(id, catalogue)
	return total


static func _xp(id: StringName, catalogue: Catalogue) -> int:
	var fiche_id := Population.fiche_de_combat(id, catalogue)
	return int(catalogue.fiche(fiche_id).valeur("xp_donnee", 0)) if catalogue.a(fiche_id) else 0


## L'espèce la plus forte d'un groupe (XP × nombre).
static func espece_forte(g: Dictionary, catalogue: Catalogue) -> StringName:
	var meilleure: StringName = &""
	var meilleurs := -1
	var ids: Array = (g["membres"] as Dictionary).keys()
	ids.sort()
	for id: StringName in ids:
		var p := int(g["membres"][id]) * _xp(id, catalogue)
		if p > meilleurs:
			meilleurs = p
			meilleure = id
	return meilleure


## Le type du lieu (clé de « lieux.types ») : d'après le groupe le plus fort et la case.
static func type_de(partie: Partie, s: Dictionary) -> String:
	var vivants := groupes(partie, s)
	if vivants.is_empty():
		return str((partie.lieux_etat.get(str(s["id"]), {}) as Dictionary).get("type", "antre"))
	return type_pour(partie, vivants.back(), s["case"])


static func type_pour(partie: Partie, g: Dictionary, c: Vector2i) -> String:
	var id := espece_forte(g, partie.catalogue)
	var fiche_id := Population.fiche_de_combat(id, partie.catalogue)
	var type_creature := str(partie.catalogue.fiche(fiche_id).valeur("type_creature", "")) if partie.catalogue.a(fiche_id) else ""
	var texte := String(fiche_id)
	if type_creature == "dragon":
		return "dragon"
	if type_creature == "mort_vivant":
		return "crypte"
	if type_creature == "artificiel" or (_r(partie, "lanceurs", []) as Array).any(func(m: String) -> bool: return m in texte):
		return "tour"
	if type_creature == "humanoide" and (_r(partie, "humanoides_de_camp", []) as Array).any(func(m: String) -> bool: return m in texte):
		return "camp"
	var biome := str(partie.monde().cases[c]["biome"]) if partie.monde().contient(c) else ""
	if (_r(partie, "biomes_mine", []) as Array).has(biome):
		return "mine"
	if (_r(partie, "biomes_chateau", []) as Array).has(biome):
		return "chateau"
	return "antre"


static func regle_du_type(partie: Partie, type: String) -> Dictionary:
	return (_r(partie, "types", {}) as Dictionary).get(type, {})


## La fiche Structure du type, ou null.
static func fiche_du_type(partie: Partie, type: String) -> FicheData:
	var id := StringName(str(regle_du_type(partie, type).get("structure", "")))
	return partie.catalogue.fiche(id) if partie.catalogue.a(id) else null


## Le nom affiché : « Crypte des goules ».
static func nom(partie: Partie, s: Dictionary) -> String:
	var type := type_de(partie, s)
	var base := str(regle_du_type(partie, type).get("nom", "Repaire"))
	var vivants := groupes(partie, s)
	if vivants.is_empty():
		return str((partie.lieux_etat.get(str(s["id"]), {}) as Dictionary).get("nom", base))
	var id := Population.fiche_de_combat(espece_forte(vivants.back(), partie.catalogue), partie.catalogue)
	var espece := partie.catalogue.fiche(id).nom.split(" (")[0].to_lower() if partie.catalogue.a(id) else String(id)
	return "%s des %s" % [base, TableauQuetes._pluriel(espece)]


## Le DD de découverte du type.
static func dd(partie: Partie, s: Dictionary) -> int:
	return int(regle_du_type(partie, type_de(partie, s)).get("dd", 12))


## Le plan du type : "salles", "exterieur" ou "dragon".
static func plan(partie: Partie, s: Dictionary) -> String:
	return str(regle_du_type(partie, type_de(partie, s)).get("plan", "exterieur"))


static func trouve(partie: Partie, s: Dictionary) -> bool:
	return partie.lieux_trouves.has(str(s["id"]))


static func etat(partie: Partie, s: Dictionary) -> Dictionary:
	return partie.lieux_etat.get(str(s["id"]), {})


static func entre(partie: Partie, s: Dictionary) -> bool:
	return bool(etat(partie, s).get("entre", false))


# --- Découverte ---------------------------------------------------------------------

## Après chaque pas (Partie.voir) : les sites occupés à 1 case ou moins.
static func apres_deplacement(partie: Partie) -> void:
	if not actif(partie):
		return
	var perception := -1
	for s in sites(partie):
		if CarteMonde.distance(s["case"], partie.position) > 1 or trouve(partie, s):
			continue
		if groupes(partie, s).is_empty():
			continue
		if perception < 0:
			perception = Vision.meilleure_perception_passive(partie)
		if s["case"] == partie.position or perception >= dd(partie, s):
			partie.trouver_lieu(str(s["id"]), s["case"])


# --- Entrer, salles, piège ------------------------------------------------------------

## "" si le groupe peut entrer dans ce site maintenant, sinon la raison.
static func raison_d_entrer(partie: Partie, s: Dictionary) -> String:
	if s.is_empty():
		return "Aucun lieu ici."
	if s["case"] != partie.position:
		return "Le groupe n'est pas devant ce lieu."
	if not trouve(partie, s):
		return "Vous n'avez pas encore trouvé ce lieu."
	if groupes(partie, s).is_empty():
		return "Ce lieu est vide."
	if entre(partie, s):
		return "Le groupe est déjà entré."
	if partie.groupe.all(func(p: Personnage) -> bool: return p.pv <= 0):
		return "Aucun héros en état d'entrer."
	return ""


## Entrer : fixe les salles, puis le piège de l'entrée. Renvoie le bilan du piège
## {declenche, evite, heros, degats, sauve}.
static func entrer(partie: Partie, s: Dictionary) -> Dictionary:
	var id := str(s["id"])
	var e: Dictionary = partie.lieux_etat.get(id, {})
	# Chaque entrée ouvre une occupation (la première, ou un site repeuplé après vidage).
	var occupation := int(e.get("occupation", 0)) + 1
	var repeuple := bool(e.get("repeuple", false)) or int(e.get("vide_le", 0)) > 0
	var vivants := groupes(partie, s)
	var ids: Array = []
	var xp := 0
	for g in vivants:
		ids.append(int(g["id"]))
		xp += points(g, partie.catalogue)
	var type := type_de(partie, s)
	e = {"entre": true, "salles": ids, "xp": xp, "vide_le": 0, "repeuple": repeuple, "occupation": occupation,
		"type": type, "nom": nom(partie, s)}
	partie.lieux_etat[id] = e
	var piege := piege(partie, s, occupation)
	partie.bus.annoncer(&"lieu_entre", {"id": id, "nom": str(e["nom"]), "salles": ids.size(), "piege": piege})
	return piege


## Le piège de l'entrée (règle de [02], Proposé) : la chance de la fiche ; la tranche suit
## le niveau D&D du héros le plus bas ; DD = 10 + 2 × tranche contre la meilleure
## Perception passive ; raté, un héros au hasard prend les dégâts, moitié avec un JS de
## Dextérité au même DD. Un héros qui tombe à 0 PV est stable.
static func piege(partie: Partie, s: Dictionary, occupation: int) -> Dictionary:
	var fiche := fiche_du_type(partie, type_de(partie, s))
	var chance := int(fiche.valeur("pieges_detection", 0)) if fiche else 0
	var flux := Hasard.flux(partie.hasard.seed_partie, DOMAINE, [str(s["id"]), occupation, "piege"])
	var bilan := {"declenche": false, "evite": false, "heros": "", "degats": 0, "sauve": false}
	if not flux.reussite(chance):
		return bilan
	bilan["declenche"] = true
	var tranche := tranche_de_piege(partie)
	var dd_piege := int(_r(partie, "piege.dd_base", 10)) + int(_r(partie, "piege.dd_par_tranche", 2)) * int(tranche["tranche"])
	bilan["dd"] = dd_piege
	if Vision.meilleure_perception_passive(partie) >= dd_piege:
		bilan["evite"] = true
		return bilan
	var debout: Array[Personnage] = []
	for p in partie.groupe:
		if p.pv > 0:
			debout.append(p)
	if debout.is_empty():
		return bilan
	var victime: Personnage = debout[flux.entier(0, debout.size() - 1)]
	var degats := flux.des(int(tranche["des"]), 10)
	var sauve := flux.de(20) + victime.modificateur("dexterite") >= dd_piege
	if sauve:
		degats /= 2
	victime.pv = maxi(0, victime.pv - degats)
	bilan["heros"] = victime.nom
	bilan["degats"] = degats
	bilan["sauve"] = sauve
	return bilan


## {tranche (1 à 4), des (nombre de d10)} selon le niveau D&D du héros le plus bas.
static func tranche_de_piege(partie: Partie) -> Dictionary:
	var plus_bas := 99
	for p in partie.groupe:
		if not p.mort:
			plus_bas = mini(plus_bas, RegleReussite.niveau_dnd(p.niveau))
	if plus_bas == 99:
		plus_bas = 1
	var tranches: Array = _r(partie, "piege.tranches", [])
	for i in tranches.size():
		if plus_bas <= int(tranches[i]["niveau_max"]):
			return {"tranche": i + 1, "des": int(tranches[i]["des"])}
	return {"tranche": tranches.size(), "des": int(tranches.back()["des"]) if not tranches.is_empty() else 1}


## Le groupe de la salle suivante, ou {} : la première salle fixée encore habitée, sinon un
## groupe arrivé depuis.
static func salle_suivante(partie: Partie, s: Dictionary) -> Dictionary:
	var e := etat(partie, s)
	var pop := partie.population()
	for gid: Variant in e.get("salles", []):
		var g: Dictionary = pop.groupes[int(gid)]
		if Population.effectif(g) > 0 and g["case"] == s["case"]:
			return g
	var vivants := groupes(partie, s)
	return vivants[0] if not vivants.is_empty() else {}


## {numero, total} de la salle suivante.
static func numero_de_salle(partie: Partie, s: Dictionary) -> Dictionary:
	var e := etat(partie, s)
	var salles: Array = e.get("salles", [])
	var suivante := salle_suivante(partie, s)
	var total := salles.size()
	var numero := total
	for i in salles.size():
		if not suivante.is_empty() and int(salles[i]) == int(suivante["id"]):
			numero = i + 1
	if not suivante.is_empty() and not salles.has(int(suivante["id"])):
		total += 1
		numero = total
	return {"numero": numero, "total": total}


## "" si ce groupe du lieu peut être combattu maintenant, sinon la raison.
static func raison_combat(partie: Partie, g: Dictionary) -> String:
	if not actif(partie):
		return ""
	var s := site_du_groupe(partie, g)
	if s.is_empty():
		return ""
	if not entre(partie, s):
		return "Entrez d'abord dans %s." % nom(partie, s)
	var suivante := salle_suivante(partie, s)
	if not suivante.is_empty() and int(suivante["id"]) != int(g["id"]):
		return "Il faut d'abord passer la salle %d." % int(numero_de_salle(partie, s)["numero"])
	return ""


## Le numéro de salle d'un groupe du lieu (pour le plan), 1 par défaut.
static func salle_du_groupe(partie: Partie, g: Dictionary) -> int:
	var s := site_du_groupe(partie, g)
	var salles: Array = etat(partie, s).get("salles", []) if not s.is_empty() else []
	var i := salles.find(int(g["id"]))
	return i + 1 if i >= 0 else salles.size() + 1


## Le plan du combat contre un groupe du lieu, ou null (pas un lieu).
static func plan_du_combat(partie: Partie, g: Dictionary) -> GrillePlan:
	if not actif(partie):
		return null
	var s := site_du_groupe(partie, g)
	if s.is_empty():
		return null
	var c: Vector2i = s["case"]
	var genre := plan(partie, s)
	if genre == "exterieur":
		return GenerateurPlan.pour_case(partie.hasard.seed_partie, c, str(partie.monde().cases[c]["type"]),
			partie.reglages, OrdreCombattre.ECART_DE_DEPART)
	var anneau := partie.monde().anneau(c)
	var bornes := Vector2i(8 + anneau / 2, mini(14 + anneau, int(_r(partie, "salle_cote_plafond", 24))))
	if genre == "dragon":
		var d: Array = _r(partie, "salle_dragon", [20, 26])
		bornes = Vector2i(int(d[0]), mini(int(d[1]), int(_r(partie, "salle_cote_plafond", 24)) + 2))
		return GenerateurPlan.salle_de_donjon(partie.hasard.seed_partie, c, 1, partie.reglages, bornes)
	return GenerateurPlan.salle_de_donjon(partie.hasard.seed_partie, c, salle_du_groupe(partie, g), partie.reglages, bornes)


## Vrai si le combat contre ce groupe se joue dans une salle fermée (éclairage « donjon »).
static func en_salle(partie: Partie, g: Dictionary) -> bool:
	if not actif(partie):
		return false
	var s := site_du_groupe(partie, g)
	return not s.is_empty() and plan(partie, s) != "exterieur"


# --- Après le combat : amas et site vidé ------------------------------------------------

## Après un combat contre un groupe du lieu. Renvoie les XP qui font l'amas (le site vient
## d'être vidé), 0 s'il n'y a pas d'amas, -1 si ce n'est pas un groupe de lieu.
static func apres_combat(partie: Partie, g: Dictionary) -> int:
	if not actif(partie) or not est_du_lieu(g):
		return -1
	var s := site_sur(partie, g["case"])
	if s.is_empty():
		return -1
	if not groupes(partie, s).is_empty():
		return 0
	var id := str(s["id"])
	var e: Dictionary = partie.lieux_etat.get(id, {})
	var type := str(e.get("type", type_pour(partie, g, s["case"])))
	var xp := float(e.get("xp", points(g, partie.catalogue)))
	xp *= float(regle_du_type(partie, type).get("mult_amas", 1.0))
	if bool(e.get("repeuple", false)):
		xp *= float(_r(partie, "repousse_part_amas", 0.5))
	e["entre"] = false
	e["salles"] = []
	e["vide_le"] = partie.horloge.jour
	e["type"] = type
	partie.lieux_etat[id] = e
	partie.bus.annoncer(&"lieu_vide", {"id": id, "nom": str(e.get("nom", "le lieu")), "jour": partie.horloge.jour})
	return roundi(xp)


## Les cases des sites encore fermés à la repousse (délai en semaines de la fiche, 0 =
## jamais) : {case: true}.
static func sites_fermes(partie: Partie) -> Dictionary:
	var fermes := {}
	if not actif(partie):
		return fermes
	for s in sites(partie):
		var e := etat(partie, s)
		var vide_le := int(e.get("vide_le", 0))
		if vide_le <= 0:
			continue
		var fiche := fiche_du_type(partie, str(e.get("type", "antre")))
		var semaines := int(fiche.valeur("reapparition", 0)) if fiche else 0
		if semaines <= 0 or partie.horloge.jour < vide_le + 7 * semaines:
			fermes[s["case"]] = true
	return fermes


## La ligne d'infobulle d'un site trouvé : « Crypte des goules — 3 salles — occupé ».
static func infobulle(partie: Partie, s: Dictionary) -> String:
	var vivants := groupes(partie, s)
	if vivants.is_empty():
		var vide_le := int(etat(partie, s).get("vide_le", 0))
		if vide_le > 0:
			return "%s — vidé il y a %d jours" % [nom(partie, s), partie.horloge.jour - vide_le]
		return nom(partie, s)
	var n := vivants.size()
	return "%s — %d salle%s — occupé" % [nom(partie, s), n, "s" if n > 1 else ""]


## Le site trouvé de la case du groupe, ou {}.
static func site_trouve_ici(partie: Partie) -> Dictionary:
	if not actif(partie):
		return {}
	var s := site_sur(partie, partie.position)
	return s if not s.is_empty() and trouve(partie, s) else {}


## Les cases des sites trouvés.
static func cases_trouvees(partie: Partie) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	if not actif(partie):
		return liste
	for s in sites(partie):
		if trouve(partie, s):
			liste.append(s["case"])
	return liste
