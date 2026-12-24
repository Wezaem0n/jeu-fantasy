class_name RolesHistoire
extends RefCounted
## La distribution d'une histoire (fil [04], champ « roles » du contenu) : qui est le chef,
## l'allié, le traître, et où sont son camp, le village, la route et le site sur la vraie
## carte. Tout vient de la seed (flux « histoire »).
##
## Renvoie {textes: {MARQUEUR: valeur}, lieux: {base, village, camp, clan, site: Vector2i},
## metier_allie…} ; ou {} si la carte n'a pas de quoi jouer l'histoire (Partie s'en passe).

const FORETS: Array[String] = ["foret_temperee", "foret_ancienne_et_feerique"]
const COLLINES: Array[String] = ["collines"]
const RUINES: Array[String] = ["ruines_cimetieres_tertres"]
## Le métier du donneur de la quête du jour 1 -> la fonction qui ne peut pas trahir.
const FONCTION_DU_DONNEUR := {"pnj-marchand": "le marchand", "pnj-pretre": "la prêtresse"}
## Les noms de lieux de la carte n'ont pas d'article ; le premier mot le donne.
const ARTICLES := {"Village": "le ", "Bourg": "le ", "Bourg-carrefour": "le ", "Comptoir": "le ", "Terrier": "le ",
	"Campement": "le ", "Camp": "le ", "Repaire": "le ", "Refuge": "le ", "Cercle": "le ", "Royaume": "le ",
	"Avant-poste": "l'", "Académie": "l'", "Forteresse": "la ", "Forteresse-village": "la ", "Tribu": "la ",
	"Clairière": "la ", "Colonie": "la ", "Cour": "la ", "Communes": "les ", "Clans": "les "}


static func distribuer(partie: Partie, contenu: Dictionary, cles: Array, config: Dictionary = {}) -> Dictionary:
	if config.has("lieux"):
		return _distribuer_selon(partie, contenu, cles, config)
	var lieux := _placer(partie, cles)
	if lieux.is_empty():
		return {}
	var quete: Dictionary = partie.quetes[0] if not partie.quetes.is_empty() else {}
	var donneur := str((quete.get("donneur", {}) as Dictionary).get("id", ""))
	var textes := noms(partie.hasard.seed_partie, contenu, cles, donneur,
		"foret" if FORETS.has(_biome(partie, lieux["camp"])) else "collines", str((quete.get("site", {}) as Dictionary).get("nom", "")))
	var ville := "la capitale" if partie.ville else avec_article(str(quete.get("lieu_donneur", "")))
	textes.merge(textes_des_lieux(ville, avec_article(str(lieux["nom_village"]))), true)
	lieux.erase("nom_village")
	return {"textes": textes, "lieux": lieux}


## Les noms tirés par la seed, sans regarder la carte.
static func noms(seed_partie: int, contenu: Dictionary, cles: Array, donneur: String, terrain: String, site_pris: String = "") -> Dictionary:
	var roles: Dictionary = contenu["roles"]
	var flux := Hasard.flux(seed_partie, Histoire.DOMAINE, cles + ["roles"])
	var chef: Array = flux.choisir(roles["CHEF"]["noms_chef"])
	var pnj: Array = roles["pnj_possibles"]["liste"]
	var allie: Array = flux.choisir(pnj.filter(func(p: Array) -> bool: return str(p[3]) == "allie"))
	var traitre: Array = flux.choisir(pnj.filter(func(p: Array) -> bool:
		return str(p[3]) != "allie" and str(p[1]) != str(FONCTION_DU_DONNEUR.get(donneur, ""))))
	var camp := str(flux.choisir(roles["CAMP"]["noms"][terrain]))
	var site := str(flux.choisir((roles["SITE"]["noms"] as Array).filter(func(n: String) -> bool: return n != site_pris)))
	var textes := {"CHEF": str(chef[0]), "CAMP": camp, "A_CAMP": TexteHistoire.a(camp), "DE_CAMP": TexteHistoire.de(camp),
		"SITE": site, "A_SITE": TexteHistoire.a(site), "DE_SITE": TexteHistoire.de(site),
		"ALLIE": "%s, %s," % [allie[0], allie[1]], "ALLIE_NOM": str(allie[0]),
		"TRAITRE": "%s, %s" % [traitre[0], traitre[1]], "TRAITRE_NOM": str(traitre[0])}
	for role: Array in [["CHEF", chef[1]], ["ALLIE", allie[2]], ["TRAITRE", traitre[2]]]:
		var elle := str(role[1]) == "f"
		textes["%s_IL" % role[0]] = "elle" if elle else "il"
		textes["%s_ILM" % role[0]] = "Elle" if elle else "Il"
		textes["%s_E" % role[0]] = "e" if elle else ""
	return textes


static func textes_des_lieux(ville: String, village: String) -> Dictionary:
	return {"VILLE": ville, "VILLE_M": TexteHistoire.majuscule(ville), "DE_VILLE": TexteHistoire.de(ville), "A_VILLE": TexteHistoire.a(ville), "VILLAGE": village,
		"DE_VILLAGE": TexteHistoire.de(village),
		"ROUTE": "la route " + TexteHistoire.de(village)}


## « Bourg-carrefour » -> « le bourg-carrefour » ; un nom au premier mot inconnu reste tel quel.
static func avec_article(nom: String) -> String:
	var article := str(ARTICLES.get(nom.get_slice(" ", 0), ""))
	return nom if article.is_empty() else article + nom.left(1).to_lower() + nom.substr(1)


# --- Les lieux --------------------------------------------------------------------------

static func _r(partie: Partie, cle: String, defaut: Variant) -> Variant:
	return partie.reglages.valeur("histoire.lieux." + cle, defaut)


static func _biome(partie: Partie, c: Vector2i) -> String:
	return partie.monde().etablissements.biome_id(c)


static func _placer(partie: Partie, cles: Array) -> Dictionary:
	var base: Variant = partie.ville.case_ville if partie.ville else null
	if base == null and not partie.quetes.is_empty():
		base = QueteJ1.case_du_donneur(partie.quetes[0], null)
	if base == null:
		return {}
	var village := _village(partie, base)
	if village.is_empty():
		return {}
	var flux := Hasard.flux(partie.hasard.seed_partie, Histoire.DOMAINE, cles + ["lieux"])
	var atteignables := OrdreMarcher.cases_atteignables(partie, int(_r(partie, "marche_max", 80)), null, base)
	var ecart_lieu := int(_r(partie, "ecart_des_lieux", 3))
	var libre := func(c: Vector2i) -> bool:
		return atteignables.has(c) and not partie.monde().etablissements.lieux.any(
			func(l: Dictionary) -> bool: return CarteMonde.distance(l["case"], c) < ecart_lieu)
	var camp_min := int(_r(partie, "camp_min", 10))
	var camp_max := int(_r(partie, "camp_max", 16))
	var camp: Variant = _tirer(flux, _couronne(base, camp_min, camp_max).filter(libre), [
		func(c: Vector2i) -> bool: return (COLLINES + FORETS).has(_biome(partie, c)),
		func(c: Vector2i) -> bool: return _village(partie, c, base).get("case") == village["case"]])
	if camp == null:
		return {}
	var clan: Variant = _tirer(flux, _couronne(camp, int(_r(partie, "clan_min", 2)), int(_r(partie, "clan_max", 3))).filter(libre), [])
	var site_max := int(_r(partie, "site_ville_max", 14))
	var site: Variant = _tirer(flux, _couronne(camp, int(_r(partie, "site_min", 6)), int(_r(partie, "site_max", 12))).filter(libre), [
		func(c: Vector2i) -> bool: return CarteMonde.distance(c, base) >= ecart_lieu and CarteMonde.distance(c, base) <= site_max,
		func(c: Vector2i) -> bool: return RUINES.has(_biome(partie, c))])
	if clan == null or site == null:
		return {}
	return {"base": base, "village": village["case"], "nom_village": village["nom"], "camp": camp, "clan": clan, "site": site}


## Le lieu PNJ non hostile le plus proche de cette case, autre que la base.
static func _village(partie: Partie, depuis: Vector2i, base: Vector2i = depuis) -> Dictionary:
	var meilleur: Dictionary = {}
	for lieu: Dictionary in partie.monde().etablissements.lieux:
		if bool(lieu["hostile"]) or lieu["case"] == base or not ["village", "plaque_tournante"].has(str(lieu["genre"])):
			continue
		if meilleur.is_empty() or CarteMonde.distance(lieu["case"], depuis) < CarteMonde.distance(meilleur["case"], depuis):
			meilleur = lieu
	return meilleur


static func _couronne(centre: Vector2i, minimum: int, maximum: int) -> Array:
	return CarteMonde.cases_de_l_hexagone(maximum).filter(
		func(d: Vector2i) -> bool: return CarteMonde.distance(d, Vector2i.ZERO) >= minimum).map(
		func(d: Vector2i) -> Vector2i: return centre + d)


## Une case au hasard. Chaque préférence réduit la liste, sauf si elle la viderait.
static func _tirer(flux: FluxHasard, cases: Array, preferences: Array) -> Variant:
	for preference: Callable in preferences:
		var gardees := cases.filter(preference)
		if not gardees.is_empty():
			cases = gardees
	return flux.choisir(cases)


# --- Les autres histoires (dragon, diable, nécromancien) ---------------------------------
# Leurs lieux viennent de « histoire.par_histoire.<id>.lieux » (Proposé (provisoire), fil [06],
# d'après les champs « choix » des rôles de [04]) : {lieu: {role, depuis, min, max, biomes}},
# placés dans l'ordre ; « depuis » est « base » ou un lieu déjà placé.

static func _distribuer_selon(partie: Partie, contenu: Dictionary, cles: Array, config: Dictionary) -> Dictionary:
	var base: Variant = partie.ville.case_ville if partie.ville else null
	if base == null and not partie.quetes.is_empty():
		base = QueteJ1.case_du_donneur(partie.quetes[0], null)
	if base == null:
		return {}
	var village := _village(partie, base)
	if village.is_empty():
		return {}
	var flux := Hasard.flux(partie.hasard.seed_partie, Histoire.DOMAINE, cles + ["lieux"])
	var atteignables := OrdreMarcher.cases_atteignables(partie, int(_r(partie, "marche_max", 80)), null, base)
	var ecart_lieu := int(_r(partie, "ecart_des_lieux", 3))
	var lieux := {"base": base, "village": village["case"]}
	var noms_de_lieux := {}
	var plan: Dictionary = config["lieux"]
	for nom: String in plan:
		var spec: Dictionary = plan[nom]
		var depuis: Vector2i = lieux[str(spec.get("depuis", "base"))]
		var libre := func(c: Vector2i) -> bool:
			return atteignables.has(c) and CarteMonde.distance(c, base) >= ecart_lieu and not partie.monde().etablissements.lieux.any(
				func(l: Dictionary) -> bool: return CarteMonde.distance(l["case"], c) < ecart_lieu) \
				and not lieux.values().any(func(p: Vector2i) -> bool: return CarteMonde.distance(p, c) < 2)
		var biomes: Array = spec.get("biomes", [])
		var c: Variant = _tirer(flux, _couronne(depuis, int(spec.get("min", 6)), int(spec.get("max", 12))).filter(libre), [
			func(x: Vector2i) -> bool: return biomes.is_empty() or biomes.has(_biome(partie, x))])
		if c == null:
			return {}
		lieux[nom] = c
		noms_de_lieux[str(spec.get("role", nom.to_upper()))] = true
	var quete: Dictionary = partie.quetes[0] if not partie.quetes.is_empty() else {}
	var donneur := str((quete.get("donneur", {}) as Dictionary).get("id", ""))
	var textes := noms_selon(partie.hasard.seed_partie, contenu, cles, donneur)
	var ville := "la capitale" if partie.ville else avec_article(str(quete.get("lieu_donneur", "")))
	textes.merge(textes_des_lieux(ville, avec_article(str(village["nom"]))), true)
	textes["VILLAGE_M"] = TexteHistoire.majuscule(str(textes["VILLAGE"]))
	return {"textes": textes, "lieux": lieux}


## Les noms de tous les rôles d'une histoire, tirés par la seed, selon leur type ([04]) :
## pnj_monstre et pnj_nomme (noms [nom, genre]), pnj (pool de la ville : « allie » parmi ceux
## marqués allie, les autres parmi le reste), case, site et lieu (noms de lieux avec article).
static func noms_selon(seed_partie: int, contenu: Dictionary, cles: Array, donneur: String) -> Dictionary:
	var roles: Dictionary = contenu["roles"]
	var flux := Hasard.flux(seed_partie, Histoire.DOMAINE, cles + ["roles"])
	var pnj: Array = (roles.get("pnj_possibles", {}) as Dictionary).get("liste", [])
	var pris: Array = []
	var textes := {}
	var cles_roles: Array = roles.keys()
	cles_roles.sort()
	# L'allié d'abord, pour que les autres PNJ ne le prennent pas.
	cles_roles.sort_custom(func(a: String, b: String) -> bool:
		return str((roles[a] as Dictionary).get("marque", "")) == "allie" and str((roles[b] as Dictionary).get("marque", "")) != "allie")
	for role: String in cles_roles:
		var spec: Variant = roles[role]
		if not spec is Dictionary or role == "pnj_possibles":
			continue
		match str(spec.get("type", "")):
			"pnj_monstre", "pnj_nomme":
				var choisi: Array = flux.choisir(spec["noms"])
				textes[role] = str(choisi[0])
				_genre(textes, role, str(choisi[1]))
			"pnj":
				var allie := str(spec.get("marque", "")) == "allie"
				var possibles := pnj.filter(func(x: Array) -> bool: return not pris.has(x[0]) \
					and (str(x[3]) == "allie") == allie and str(x[1]) != str(FONCTION_DU_DONNEUR.get(donneur, "")))
				if possibles.is_empty():
					possibles = pnj.filter(func(x: Array) -> bool: return not pris.has(x[0]))
				var p: Array = flux.choisir(possibles)
				pris.append(p[0])
				textes[role] = "%s, %s," % [p[0], p[1]]
				textes[role + "_NOM"] = str(p[0])
				textes[role + "_FONCTION"] = str(p[1])
				_genre(textes, role, str(p[2]))
			"case", "site", "lieu":
				var noms: Variant = spec.get("noms", [])
				var nom := str(flux.choisir(noms if noms is Array else (noms as Dictionary).values()[0]))
				textes[role] = nom
				textes[role + "_M"] = TexteHistoire.majuscule(nom)
				textes["A_" + role] = TexteHistoire.a(nom)
				textes["DE_" + role] = TexteHistoire.de(nom)
	return textes


static func _genre(textes: Dictionary, role: String, genre: String) -> void:
	var elle := genre == "f"
	textes["%s_IL" % role] = "elle" if elle else "il"
	textes["%s_ILM" % role] = "Elle" if elle else "Il"
	textes["%s_E" % role] = "e" if elle else ""
