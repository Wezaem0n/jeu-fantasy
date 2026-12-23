class_name TableauQuetes
extends RefCounted
## Le tableau des quêtes de la capitale (fil [04], quetes_v1.json du 22 déc., Proposé ;
## réglages « quetes.tableau » de regles.json).
##
## À l'aube du 1er jour de chaque semaine (jours 1, 8, 15…), 3 à 5 offres neuves ; une
## offre reste 7 jours puis disparaît. Une offre vise toujours des groupes réels de la
## Population, jamais deux fois le même. Elle a la forme d'une quête du jour 1 (QueteJ1) :
## on la discute, l'accepte et la rend par OrdreParlerQuete, en ville.
## Types codés : Nettoyer (tous les groupes d'un repaire, 2 au moins), Chasser (un groupe
## errant), Explorer (une case jamais vue), Parler (OrdreConvaincre), Sauver (un captif
## gardé par un groupe en repaire), Escorter (un PNJ jusqu'à un village amical, embuscade
## à mi-route) et Livrer (une ressource des réserves de la ville à un village amical). La
## quête garde ses cibles dans « cibles » (ids de groupes) ; une quête de combat est remplie
## quand plus aucune n'a de monstre (Partie.noter_combat), une quête de voyage à l'arrivée.
##
## Tout tirage : flux « quete », [« tableau », jour, « capitale », n° de l'offre].

const DOMAINE := "quete"
## Les quêtes de voyage : la destination est un village, la quête se remplit à l'arrivée.
const VOYAGES: Array[String] = ["escorter", "livrer"]
const GARDIENS_DE_CAPTIF: Array[String] = ["humanoide", "geant", "fee", "mort_vivant"]
const INTELLIGENTS: Array[String] = ["humanoide", "geant", "fee"]
const SEUIL_I := {"facile": 0, "moyen": 1, "difficile": 2, "mortel": 3}
const FEMININS: Array[String] = ["araignée", "harpie", "chimère", "banshee", "gargouille", "armure", "dryade",
	"guenaude", "goule", "ombre", "licorne", "vouivre", "mimique", "hyène", "manticore", "cocatrix", "brindilles"]
## Les familles de PNJ de l'app, nommées par ce qu'on en voit ([04]).
const NOMS_PNJ := {"PNJ combattants": "bandit", "PNJ discrets": "éclaireur", "PNJ religieux": "cultiste",
	"PNJ mages": "mage", "PNJ civils": "brigand"}
const CHEMIN_TEXTES := "res://donnees/textes/tableau_textes.json"

static var _textes: Dictionary = {}


static func textes() -> Dictionary:
	if _textes.is_empty():
		var f := FileAccess.open(CHEMIN_TEXTES, FileAccess.READ)
		if f:
			var lu: Variant = JSON.parse_string(f.get_as_text())
			if lu is Dictionary:
				_textes = lu
	return _textes


static func _r(partie: Partie, cle: String, defaut: Variant) -> Variant:
	return partie.reglages.valeur("quetes.tableau." + cle, defaut)


static func est_du_tableau(q: Dictionary) -> bool:
	return q.has("cibles")


## Le jour est-il un premier jour de semaine (1, 8, 15…) ?
static func jour_du_tableau(partie: Partie, jour: int) -> bool:
	return (jour - 1) % int(_r(partie, "jours_par_semaine", 7)) == 0


## L'aube d'un premier jour de semaine : les offres passées partent, de nouvelles arrivent.
static func nouvelle_semaine(partie: Partie, jour: int) -> void:
	if partie.ville == null or not partie.villes.has(Partie.VILLE_DE_DEPART) or not jour_du_tableau(partie, jour):
		return
	for q in partie.quetes.duplicate():
		if est_du_tableau(q) and q["statut"] == "offerte" and jour > int(q["accepter_avant"]):
			partie.quetes.erase(q)
	var nombre: Array = _r(partie, "offres_capitale", [3, 5])
	var n := Hasard.flux(partie.hasard.seed_partie, DOMAINE, ["tableau", jour, "nombre"]).entier(int(nombre[0]), int(nombre[1]))
	var pris := cibles_prises(partie)
	var offertes := 0
	for num in n:
		var q := generer_offre(partie, jour, num, pris)
		if q.is_empty():
			continue
		partie.quetes.append(q)
		for g: int in q["cibles"]:
			pris[g] = true
		offertes += 1
	partie.bus.annoncer(&"tableau_neuf", {"jour": jour, "offres": offertes})


## Les groupes déjà visés par une quête en cours ou offerte.
static func cibles_prises(partie: Partie) -> Dictionary:
	var pris := {}
	for q in partie.quetes:
		if est_du_tableau(q) and q["statut"] in ["offerte", "acceptee", "objectif_rempli"]:
			for g: Variant in q["cibles"]:
				pris[int(g)] = true
	return pris


## Les quêtes du tableau en cours (acceptées, objectif rempli).
static func actives(partie: Partie) -> int:
	return partie.quetes.filter(func(q: Dictionary) -> bool:
		return q["statut"] in ["acceptee", "objectif_rempli"]).size()


## Points de menace d'un groupe ([04]) : XP × nombre, × 1 seul, × 1,5 à deux, × 2 au-delà.
static func points_du_groupe(g: Dictionary, catalogue: Catalogue) -> float:
	var xp := 0.0
	var nombre := 0
	for id: StringName in g["membres"]:
		var k := int(g["membres"][id])
		nombre += k
		var id_fiche := Population.fiche_de_combat(id, catalogue)
		var fiche := catalogue.fiche(id_fiche) if catalogue.a(id_fiche) else null
		xp += k * (float(fiche.valeur("xp_donnee", 0)) if fiche else 0.0)
	return xp * (1.0 if nombre <= 1 else 1.5 if nombre == 2 else 2.0)


static func _seuil(seuils: Array[float], regle: Array) -> float:
	return seuils[int(SEUIL_I.get(str(regle[0]), 1))] * float(regle[1])


## facteur : le poids du risque (× 1,5 pour l'embuscade d'une escorte).
static func _dans_la_bande(partie: Partie, groupes: Array, taille: String, seuils: Array[float], facteur := 1.0) -> bool:
	var points := 0.0
	var plus_fort := 0.0
	for g: Dictionary in groupes:
		var p := points_du_groupe(g, partie.catalogue) * facteur
		points += p
		plus_fort = maxf(plus_fort, p)
	var bande: Array = (_r(partie, "bande", {}) as Dictionary).get(taille, [["facile", 1], ["moyen", 1]])
	if points < _seuil(seuils, bande[0]) or points > _seuil(seuils, bande[1]):
		return false
	return plus_fort <= _seuil(seuils, (_r(partie, "groupe_max", {}) as Dictionary).get(taille, ["mortel", 1]))


## Les cibles possibles d'un type : des listes de groupes.
static func candidats(partie: Partie, type: String, taille: String, seuils: Array[float], pris: Dictionary) -> Array:
	var dmax := int((_r(partie, "distance_max", {}) as Dictionary).get(taille, 16))
	var ville_case: Vector2i = partie.ville.case_ville
	var liste: Array = []
	var pop := partie.population()
	if type == "chasser":
		for g in pop.groupes:
			if Population.est_errant(g) and not _civils(g) and not pris.has(int(g["id"])) and CarteMonde.distance(g["case"], ville_case) <= dmax \
					and _dans_la_bande(partie, [g], taille, seuils):
				liste.append([g])
	elif type == "parler":
		for g in pop.groupes:
			if not g.has("site") and not g.has("histoire") and Population.effectif(g) > 0 and not _civils(g) \
					and not pris.has(int(g["id"])) and _intelligent(partie, g) \
					and CarteMonde.distance(g["case"], ville_case) <= dmax and _dans_la_bande(partie, [g], taille, seuils):
				liste.append([g])
	elif type == "sauver":
		for g in pop.groupes:
			if bool(g["repaire"]) and not g.has("site") and not g.has("histoire") and Population.effectif(g) > 0 and not _civils(g) \
					and not pris.has(int(g["id"])) and _gardien(partie, g) \
					and CarteMonde.distance(g["case"], ville_case) <= dmax and _dans_la_bande(partie, [g], taille, seuils):
				liste.append([g])
	elif type == "escorter":
		# L'embuscade : un groupe errant, plus faible qu'une quête de combat (points × 1,5).
		for g in pop.groupes:
			if Population.est_errant(g) and not _civils(g) and not pris.has(int(g["id"])) and CarteMonde.distance(g["case"], ville_case) <= dmax \
					and _dans_la_bande(partie, [g], taille, seuils, 1.5):
				liste.append([g])
	elif type == "nettoyer":
		var par_case := {}
		for g in pop.groupes:
			if bool(g["repaire"]) and not g.has("site") and not g.has("histoire") and Population.effectif(g) > 0 and not _civils(g) \
					and CarteMonde.distance(g["case"], ville_case) <= dmax:
				if not par_case.has(g["case"]):
					par_case[g["case"]] = []
				(par_case[g["case"]] as Array).append(g)
		for c: Vector2i in par_case:
			var gs: Array = par_case[c]
			if gs.size() >= 2 and not gs.any(func(g: Dictionary) -> bool: return pris.has(int(g["id"]))) \
					and _dans_la_bande(partie, gs, taille, seuils):
				liste.append(gs)
	return liste


## Un groupe qui garde un captif : humanoïde, géant, fée ou mort-vivant ([04]).
static func _gardien(partie: Partie, g: Dictionary) -> bool:
	var id := Population.fiche_de_combat(_espece_principale(g), partie.catalogue)
	return partie.catalogue.a(id) and GARDIENS_DE_CAPTIF.has(str(partie.catalogue.fiche(id).valeur("type_creature", "")))


## Les villages amicaux (non hostiles) à la distance de la taille, de 4 cases au moins :
## [{id, nom, case}], dans l'ordre de la carte.
static func villages_amicaux(partie: Partie, taille: String) -> Array:
	var dmax := int((_r(partie, "distance_max", {}) as Dictionary).get(taille, 16))
	var liste: Array = []
	var etab := partie.monde().etablissements
	if etab == null:
		return liste
	for l: Dictionary in etab.lieux:
		if str(l["genre"]) in ["village", "plaque_tournante"] and not bool(l.get("hostile", false)):
			var d := CarteMonde.distance(l["case"], partie.ville.case_ville)
			if d >= 4 and d <= dmax:
				liste.append({"id": str(l["id"]), "nom": str(l["nom"]), "case": l["case"]})
	return liste


## Un groupe qui peut parlementer : humanoïde, géant ou fée ([04]).
static func _intelligent(partie: Partie, g: Dictionary) -> bool:
	var id := Population.fiche_de_combat(_espece_principale(g), partie.catalogue)
	return partie.catalogue.a(id) and INTELLIGENTS.has(str(partie.catalogue.fiche(id).valeur("type_creature", "")))


## Une case jamais vue pour Explorer, à la distance de la taille ; Vector2i(9999, 9999) si aucune.
static func case_a_explorer(partie: Partie, flux: FluxHasard, taille: String) -> Vector2i:
	var bornes: Array = (_r(partie, "explorer_distance", {}) as Dictionary).get(taille, [6, 12])
	var carte := partie.monde()
	var possibles: Array[Vector2i] = []
	for c: Vector2i in carte.cases:
		var d := CarteMonde.distance(c, partie.ville.case_ville)
		if d >= int(bornes[0]) and d <= int(bornes[1]) and not partie.cases_connues.has(c) \
				and carte.cout(c) < CarteMonde.POINTS_PAR_JOUR:
			possibles.append(c)
	if possibles.is_empty():
		return Vector2i(9999, 9999)
	possibles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	return possibles[flux.entier(0, possibles.size() - 1)]


## Des civils (nobles, roturiers) : on ne met pas leur tête à prix.
static func _civils(g: Dictionary) -> bool:
	return (g["membres"] as Dictionary).keys().all(func(id: StringName) -> bool: return String(id).contains("pnj-civils"))


static func _choix_pondere(flux: FluxHasard, poids: Dictionary) -> String:
	var total := 0.0
	for k: String in poids:
		total += float(poids[k])
	var x := flux.reel() * total
	var dernier := ""
	for k: String in poids:
		dernier = k
		x -= float(poids[k])
		if x <= 0.0:
			return k
	return dernier


## Une offre, ou {} si aucune cible ne convient.
static func generer_offre(partie: Partie, jour: int, num: int, pris: Dictionary) -> Dictionary:
	var flux := Hasard.flux(partie.hasard.seed_partie, DOMAINE, ["tableau", jour, "capitale", num])
	var vivants := partie.groupe.filter(func(p: Personnage) -> bool: return p.est_vivant())
	if vivants.is_empty():
		return {}
	var niveau := 0.0
	for p: Personnage in vivants:
		niveau += p.niveau
	niveau /= vivants.size()
	var seuils := DifficulteRencontre.seuils_du_groupe(niveau, vivants.size())
	var donneur: Dictionary = (flux.choisir(_r(partie, "donneurs", [{}])) as Dictionary).duplicate(true)
	var codes: Array = _r(partie, "types_codes", ["nettoyer", "chasser"])
	var poids_type := {}
	for t: String in (_r(partie, "poids_type", {}) as Dictionary):
		if codes.has(t):
			poids_type[t] = float(_r(partie, "poids_type", {})[t]) * (3.0 if (donneur.get("preferes", []) as Array).has(t) else 1.0)
	var taille0 := _choix_pondere(flux, _r(partie, "poids_taille", {"petite": 40, "moyenne": 45, "majeure": 15}))
	var ordre: Array = {"majeure": ["majeure", "moyenne", "petite"], "moyenne": ["moyenne", "petite", "majeure"],
		"petite": ["petite", "moyenne", "majeure"]}.get(taille0, ["petite", "moyenne", "majeure"])
	while not poids_type.is_empty():
		var type := _choix_pondere(flux, poids_type)
		for taille: String in ordre:
			if type == "explorer":
				var c := case_a_explorer(partie, flux, taille)
				if c != Vector2i(9999, 9999):
					return _construire(partie, flux, jour, num, type, taille, donneur, [], niveau, c, seuils)
				continue
			if VOYAGES.has(type):
				var villages := villages_amicaux(partie, taille)
				if villages.is_empty():
					continue
				var dest: Dictionary = villages[flux.entier(0, villages.size() - 1)]
				var embuscade: Array = []
				if type == "escorter":
					var cands_e := candidats(partie, type, taille, seuils, pris)
					if cands_e.is_empty():
						continue
					embuscade = cands_e[flux.entier(0, cands_e.size() - 1)]
				return _construire(partie, flux, jour, num, type, taille, donneur, embuscade, niveau, dest["case"], seuils, dest)
			var cands := candidats(partie, type, taille, seuils, pris)
			if not cands.is_empty():
				return _construire(partie, flux, jour, num, type, taille, donneur, cands[flux.entier(0, cands.size() - 1)], niveau)
		poids_type.erase(type)
	return {}


static func _construire(partie: Partie, flux: FluxHasard, jour: int, num: int, type: String, taille: String,
		donneur: Dictionary, groupes: Array, niveau: float, case_exploree := Vector2i.ZERO,
		seuils: Array[float] = [], destination: Dictionary = {}) -> Dictionary:
	var id := "tab-%d-capitale-%d" % [jour, num]
	var chiffres: Dictionary = (partie.reglages.valeur("quetes.tailles", {}) as Dictionary).get(taille, {})
	var g0: Dictionary = groupes[0] if not groupes.is_empty() else {}
	var case_cible: Vector2i = case_exploree if VOYAGES.has(type) or groupes.is_empty() else g0["case"]
	var distance := CarteMonde.distance(case_cible, partie.ville.case_ville)
	var points := 0.0
	var salles: Array = []
	var cibles: Array = []
	for i in groupes.size():
		var g: Dictionary = groupes[i]
		points += points_du_groupe(g, partie.catalogue)
		var lignes: Array = []
		for m: StringName in g["membres"]:
			lignes.append([String(m), int(g["membres"][m])])
		salles.append({"salle": i + 1, "contenu": "chef" if g["chef"] != &"" else "groupe", "groupe": lignes, "groupe_id": int(g["id"])})
		cibles.append(int(g["id"]))
	if groupes.is_empty():
		# Sans combat (Explorer, Livrer) : les points de référence de la taille ([04]).
		points = _seuil(seuils, (_r(partie, "reference", {}) as Dictionary).get(taille, ["moyen", 1]))
	elif type == "escorter":
		# Le risque de perdre le PNJ compte ([04]) ; l'embuscade n'est pas une salle.
		points *= 1.5
		salles = []
	var variation := float(partie.reglages.valeur("quetes.variation_or", 0.1))
	var or_po := maxi(1, roundi(points * float(chiffres.get("or_par_point", 0.5)) * lerpf(1.0 - variation, 1.0 + variation, flux.reel())))
	var carte := partie.monde()
	var terrain := float(carte.cout(case_cible)) if carte.contient(case_cible) else 1.0
	var jours_objectif := maxi(1, roundi(groupes.size() / 4.0)) if type == "nettoyer" else 0 if VOYAGES.has(type) else 1
	var aller_retour := 2 * ceili(distance * terrain / float(CarteMonde.POINTS_PAR_JOUR))
	var delai := clampi(2 * (aller_retour + jours_objectif), int(partie.reglages.valeur("quetes.delai_min_jours", 7)),
		int(partie.reglages.valeur("quetes.delai_max_jours", 60)))
	var noms: Array = _r(partie, "noms_de_lieux", ["la combe noire"])
	# Un nom de lieu tiré de la case, pas déjà pris par une autre offre en cours.
	var pris_noms := partie.quetes.filter(func(q: Dictionary) -> bool: return q["statut"] in ["offerte", "acceptee", "objectif_rempli"]) \
		.map(func(q: Dictionary) -> String: return str(q["site"].get("nom", "")))
	var depart := absi(case_cible.x * 31 + case_cible.y * 17)
	var nom_lieu := str(noms[depart % noms.size()])
	for k in (0 if VOYAGES.has(type) else noms.size()):
		if not pris_noms.has(str(noms[(depart + k) % noms.size()])):
			nom_lieu = str(noms[(depart + k) % noms.size()])
			break
	if VOYAGES.has(type):
		nom_lieu = str(destination.get("nom", nom_lieu))
	var extra := {}
	if type == "parler":
		extra = {"parler_dd": int((_r(partie, "parler_dd", {}) as Dictionary).get(taille, 13)), "payer_po": maxi(1, roundi(points * 0.5))}
	elif type == "sauver":
		extra = {"captif": str(flux.choisir(_r(partie, "captifs", ["un pèlerin"]))),
			"compagnon": flux.reel() < float(_r(partie, "chance_compagnon_sauver", 0.5)), "captif_libere": false}
	elif type == "escorter":
		extra = {"pnj": str(flux.choisir(_r(partie, "pnj_escorte", ["un colporteur"]))), "destination": str(destination.get("id", "")),
			"embuscade": int(g0["id"]), "arrive": false}
	elif type == "livrer":
		var prix: Dictionary = _r(partie, "prix_ressource_po", {"bois": 1})
		var ressources: Array = prix.keys()
		ressources.sort()
		var ressource := str(flux.choisir(ressources))
		var quantite := int((_r(partie, "livrer_quantite", {}) as Dictionary).get(taille, 20))
		extra = {"ressource": ressource, "quantite": quantite, "remboursement_po": roundi(quantite * float(prix[ressource])),
			"destination": str(destination.get("id", "")), "arrive": false, "charge": false}
	var marqueurs := {"donneur": "le " + str(donneur.get("role", "donneur")), "lieu": "la capitale",
		"lieu_cible": nom_lieu, "de_lieu_cible": _de(nom_lieu), "a_lieu_cible": _a(nom_lieu),
		"espece": "" if groupes.is_empty() else ("des " + _pluriel(_nom_espece(partie, g0))) if type == "nettoyer" else _nom_du_groupe(partie, g0),
		"jours": delai, "or": or_po, "captif": str(extra.get("captif", "")), "pnj": str(extra.get("pnj", "")),
		"destination": nom_lieu, "ressource": str(extra.get("ressource", "")), "quantite": int(extra.get("quantite", 0))}
	var forme := 2 if groupes.is_empty() or VOYAGES.has(type) else _forme_accord(partie, type, groupes)
	var variantes: Array = (((textes().get("types", {}) as Dictionary).get(type, {}) as Dictionary).get(taille, []) as Array)
	var vus := {}
	if not variantes.is_empty():
		var variante: Dictionary = Hasard.flux(partie.hasard.seed_partie, DOMAINE, [id, "texte"]).choisir(variantes)
		for cle: String in variante:
			if variante[cle] != null:
				vus[cle] = remplir(str(variante[cle]), marqueurs, forme)
	var titre := str(vus.get("titre", "Une quête %s" % _de(nom_lieu)))
	donneur.erase("preferes")
	donneur["attitude"] = "amical"
	return extra.merged({
		"id": id, "titre": titre, "type": type, "taille": taille, "donneur": donneur,
		"site": {"id": "site-" + id, "nom": nom_lieu, "case": [case_cible.x, case_cible.y], "distance": distance,
			"terrain": terrain, "salles": salles},
		"cibles": cibles, "textes": vus,
		"points_menace": roundi(points), "offerte_le": jour,
		"accepter_avant": jour + int(_r(partie, "duree_offre_jours", 7)) - 1,
		"delai_jours": delai, "or_base_po": or_po, "or_po": or_po, "xp_part": float(chiffres.get("xp", 0.25)),
		"renommee": int(chiffres.get("renommee", 2)), "conseille": "",
		"statut": "offerte", "echeance": -1, "cause_echec": "", "salles_faites": [], "chef_enfui": false,
		"revele": [], "tests": {}, "pillage_a_venir": false,
	})


## Après un combat contre un des groupes visés : la quête est remplie quand plus aucune
## cible n'a de monstre. Des monstres en fuite comptent comme partis, mais font une
## réussite partielle (moitié de l'or, [04]).
static func apres_combat(partie: Partie, q: Dictionary, groupe: Dictionary, issue: String) -> void:
	if q["statut"] not in ["offerte", "acceptee"]:
		return
	if q["type"] == "escorter":
		# L'embuscade : perdue ou fuie, le PNJ y reste ([04] : le PNJ meurt).
		if q["statut"] == "acceptee" and issue in ["heros_fuient", "defaite"]:
			partie.echouer_quete(q, "PNJ escorté mort")
		return
	if issue == "heros_fuient":
		if q["statut"] == "acceptee" and q["type"] in ["nettoyer", "sauver"]:
			partie.echouer_quete(q, "fuite du site")
		return
	if issue != "victoire" and issue != "monstres_fuient":
		return
	if issue == "monstres_fuient" or q["type"] == "parler":
		# Parler : combattre le groupe au lieu de le convaincre fait réussir, à moitié prix ([04]).
		q["chef_enfui"] = true
	var id := int(groupe["id"])
	if not (q["salles_faites"] as Array).has(id):
		(q["salles_faites"] as Array).append(id)
	var restants := 0
	for g: Variant in q["cibles"]:
		var gid := int(g)
		if gid < partie.population().groupes.size() and Population.effectif(partie.population().groupes[gid]) > 0 \
				and not (q["salles_faites"] as Array).has(gid):
			restants += 1
	if restants == 0 and q["type"] == "sauver":
		liberer_le_captif(partie, q)
	if restants == 0:
		partie.bus.annoncer(&"site_nettoye", {"quete": q["id"], "site": q["site"]["id"]})
		if q["statut"] == "acceptee":
			q["statut"] = "objectif_rempli"


## Vrai si plus aucune cible n'a de monstre (la quête peut être remplie avant d'être acceptée).
static func objectif_rempli(partie: Partie, q: Dictionary) -> bool:
	if q["type"] == "explorer":
		return bool(q.get("explore", false))
	if VOYAGES.has(str(q["type"])):
		return bool(q.get("arrive", false))
	if q["type"] == "parler" and bool(q.get("convaincu", false)):
		return true
	for g: Variant in q["cibles"]:
		var gid := int(g)
		if gid < partie.population().groupes.size() and Population.effectif(partie.population().groupes[gid]) > 0 \
				and not (q["salles_faites"] as Array).has(gid):
			return false
	return true


## Sauver : le gardien vaincu, le captif est libre ; une fois sur deux (tiré à l'offre), il
## rejoint l'auberge comme candidat compagnon ([04]). Il reste à le ramener au donneur.
static func liberer_le_captif(partie: Partie, q: Dictionary) -> void:
	if bool(q.get("captif_libere", false)):
		return
	q["captif_libere"] = true
	if bool(q.get("compagnon", false)):
		var flux := Hasard.flux(partie.hasard.seed_partie, DOMAINE, [str(q["id"]), "captif"])
		var captif := Auberge.creer_compagnon(flux, "captif-%s" % q["id"], 1, partie.hasard.seed_partie, partie.catalogue, partie.reglages)
		partie.candidats_auberge.append({"personnage": captif.vers_dict(), "prime_po": 0})
	partie.bus.annoncer(&"captif_libere", {"quete": q["id"], "nom": str(q.get("captif", "")), "compagnon": bool(q.get("compagnon", false))})


## "" si la quête peut être acceptée maintenant ; sinon la raison (Livrer : la ressource doit
## être dans les réserves de la ville).
static func raison_d_accepter(partie: Partie, q: Dictionary) -> String:
	if not est_du_tableau(q) or q["type"] != "livrer":
		return ""
	if partie.ville == null:
		return "Il faut une ville pour livrer."
	var r := str(q["ressource"])
	if int(partie.ville.stocks.get(r, 0)) < int(q["quantite"]):
		return "Il faut %d unités de %s dans les réserves de la ville (il y en a %d)." % [int(q["quantite"]), r, int(partie.ville.stocks.get(r, 0))]
	return ""


## Au moment d'accepter : Livrer charge la ressource ; Escorter pose l'embuscade à mi-route.
static func au_depart(partie: Partie, q: Dictionary) -> void:
	if not est_du_tableau(q):
		return
	if q["type"] == "livrer" and not bool(q.get("charge", false)):
		var r := str(q["ressource"])
		partie.ville.stocks[r] = int(partie.ville.stocks.get(r, 0)) - int(q["quantite"])
		q["charge"] = true
	elif q["type"] == "escorter":
		var gid := int(q["embuscade"])
		var g: Dictionary = partie.population().groupes[gid]
		g["case"] = case_a_mi_route(partie, partie.ville.case_ville, QueteJ1.case_du_site(q))
		g["embuscade"] = str(q["id"])


## La case franchissable à mi-chemin (la plus proche de la destination parmi celles à la
## moitié de la distance du départ).
static func case_a_mi_route(partie: Partie, depart: Vector2i, arrivee: Vector2i) -> Vector2i:
	var moitie := CarteMonde.distance(depart, arrivee) / 2
	var meilleure := arrivee
	var meilleure_d := 1 << 30
	for c in partie.monde().cases_autour(depart, moitie):
		if CarteMonde.distance(c, depart) != moitie or not OrdreMarcher.case_franchissable(partie, c):
			continue
		var d := CarteMonde.distance(c, arrivee)
		if d < meilleure_d or (d == meilleure_d and (c.x < meilleure.x or (c.x == meilleure.x and c.y < meilleure.y))):
			meilleure_d = d
			meilleure = c
	return meilleure


## À la fin d'une quête du tableau (réussie ou échouée) : l'embuscade redevient un groupe
## qui rôde.
static func liberer_l_embuscade(partie: Partie, q: Dictionary) -> void:
	if q.get("type", "") != "escorter":
		return
	var gid := int(q.get("embuscade", -1))
	if gid >= 0 and gid < partie.population().groupes.size():
		partie.population().groupes[gid].erase("embuscade")


## Après une marche : une case à explorer atteinte remplit sa quête (il reste à revenir).
static func apres_deplacement(partie: Partie) -> void:
	for q in partie.quetes:
		if est_du_tableau(q) and VOYAGES.has(str(q["type"])) and q["statut"] == "acceptee" \
				and not bool(q.get("arrive", false)) and QueteJ1.case_du_site(q) == partie.position:
			q["arrive"] = true
			q["statut"] = "objectif_rempli"
			liberer_l_embuscade(partie, q)
			partie.bus.annoncer(&"voyage_arrive", {"quete": q["id"], "type": q["type"], "nom": str(q["site"]["nom"])})
	for q in partie.quetes:
		if est_du_tableau(q) and q["type"] == "explorer" and q["statut"] in ["offerte", "acceptee"] \
				and not bool(q.get("explore", false)) and QueteJ1.case_du_site(q) == partie.position:
			q["explore"] = true
			partie.bus.annoncer(&"lieu_explore", {"quete": q["id"], "nom": str(q["site"]["nom"])})
			if q["statut"] == "acceptee":
				q["statut"] = "objectif_rempli"


## Le groupe d'une quête Parler accepte de partir (convaincu ou payé) : il quitte la carte.
static func groupe_convaincu(partie: Partie, q: Dictionary) -> void:
	var gid := int(q["cibles"][0])
	var g: Dictionary = partie.population().groupes[gid]
	for m: StringName in (g["membres"] as Dictionary).keys():
		partie.population().retirer(gid, m, int(g["membres"][m]))
	q["convaincu"] = true
	if q["statut"] == "acceptee":
		q["statut"] = "objectif_rempli"
	partie.bus.annoncer(&"groupe_convaincu", {"quete": q["id"]})


## La quête Parler dont le groupe est sur cette case, ou {}.
static func a_convaincre_ici(partie: Partie) -> Dictionary:
	for q in partie.quetes:
		if est_du_tableau(q) and q["type"] == "parler" and q["statut"] == "acceptee":
			var gid := int(q["cibles"][0])
			var g: Dictionary = partie.population().groupes[gid]
			if g["case"] == partie.position and Population.effectif(g) > 0:
				return q
	return {}


## Où est la cible maintenant (un groupe errant bouge).
static func suivre_les_cibles(partie: Partie) -> void:
	for q in partie.quetes:
		if est_du_tableau(q) and q["type"] in ["chasser", "parler"] and q["statut"] in ["offerte", "acceptee"]:
			var gid := int(q["cibles"][0])
			if gid < partie.population().groupes.size():
				var c: Vector2i = partie.population().groupes[gid]["case"]
				q["site"]["case"] = [c.x, c.y]


# --- Textes --------------------------------------------------------------------------------

## Remplit les accords « [a|b] » ou « [a|b|c] » puis les marqueurs, et met une majuscule
## en début de phrase (tableau_textes.json de [04]).
static func remplir(texte: String, marqueurs: Dictionary, forme: int) -> String:
	var re := RegEx.create_from_string("\\[([^\\[\\]]*)\\]")
	var sortie := ""
	var debut := 0
	for m in re.search_all(texte):
		sortie += texte.substr(debut, m.get_start() - debut)
		var o := m.get_string(1).split("|")
		sortie += (o[0] if forme < 2 else o[1]) if o.size() == 2 else o[mini(forme, o.size() - 1)]
		debut = m.get_end()
	sortie += texte.substr(debut)
	for k: String in marqueurs:
		sortie = sortie.replace("{" + k + "}", str(marqueurs[k]))
	var maj := RegEx.create_from_string("(^|[.!?]\\s+)([a-zàâçéèêëîïôûùüÿ])")
	var fini := ""
	debut = 0
	for m in maj.search_all(sortie):
		fini += sortie.substr(debut, m.get_start(2) - debut) + m.get_string(2).to_upper()
		debut = m.get_end()
	return fini + sortie.substr(debut)


## 0 masculin singulier, 1 féminin singulier, 2 pluriel.
static func _forme_accord(partie: Partie, type: String, groupes: Array) -> int:
	if type == "nettoyer" or groupes.size() > 1 or Population.effectif(groupes[0]) > 1:
		return 2
	return 1 if FEMININS.has(_nom_espece(partie, groupes[0]).split(" ")[0]) else 0


static func _espece_principale(g: Dictionary) -> StringName:
	if g["chef"] != &"" and (g["membres"] as Dictionary).size() > 1:
		for id: StringName in g["membres"]:
			if id != g["chef"]:
				return id
	for id: StringName in g["membres"]:
		return id
	return &""


static func _nom_espece(partie: Partie, g: Dictionary) -> String:
	var id := Population.fiche_de_combat(_espece_principale(g), partie.catalogue)
	var nom := partie.catalogue.fiche(id).nom if partie.catalogue.a(id) else String(id)
	nom = nom.split(" (")[0]
	return str(NOMS_PNJ.get(nom, nom)).to_lower()


static func _nom_du_groupe(partie: Partie, g: Dictionary) -> String:
	var nom := _nom_espece(partie, g)
	var k := Population.effectif(g)
	if k > 1:
		return "%d %s" % [k, _pluriel(nom)]
	return ("une " if FEMININS.has(nom.split(" ")[0]) else "un ") + nom


static func _pluriel(nom: String) -> String:
	if " de " in nom:
		var parts := nom.split(" de ", true, 1)
		return _pluriel(parts[0]) + " de " + parts[1]
	var mots: Array[String] = []
	for w in nom.split(" "):
		if w.ends_with("s") or w.ends_with("x") or w in ["de", "des", "du"]:
			mots.append(w)
		else:
			mots.append(w + ("x" if w.ends_with("eau") else "s"))
	return " ".join(mots)


static func _de(lieu: String) -> String:
	if lieu.begins_with("le "):
		return "du " + lieu.substr(3)
	if lieu.begins_with("les "):
		return "des " + lieu.substr(4)
	return "de " + lieu


static func _a(lieu: String) -> String:
	if lieu.begins_with("le "):
		return "au " + lieu.substr(3)
	if lieu.begins_with("les "):
		return "aux " + lieu.substr(4)
	return "à " + lieu
