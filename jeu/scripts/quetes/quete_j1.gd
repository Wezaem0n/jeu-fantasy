class_name QueteJ1
extends RefCounted
## La quête de J1 de [04] (4.1 et 4.2) : « Les gobelins du tertre aux ronces ».
##
## Un donjon de 3 à 6 salles posé à 4 à 6 cases de la ville, offert au jour 1 par un PNJ
## de la ville (marchand de passage ou gardien du sanctuaire). Chaque salle habitée est un
## groupe de la Population, sur la case du site, à combattre dans l'ordre (1 action par
## salle, Proposé (provisoire)). Le reste (dialogue, échéance, récompense, échec) passe par les ordres
## de quête et par l'aube. Les chiffres sont dans regles.json, section « quetes ».
##
## La quête est un dictionnaire sauvegardé tel quel dans la partie :
## {id, titre, type, taille, donneur{…}, site{id, nom, case, distance, terrain, salles[…]},
##  points_menace, offerte_le, accepter_avant, delai_jours, or_base_po, or_po, xp_part,
##  renommee, conseille, statut, echeance, cause_echec, salles_faites, chef_enfui, revele,
##  tests{}, pillage_a_venir}.
## Statuts : offerte, acceptee, objectif_rempli, reussie, echouee.

const DOMAINE: String = "quete"
const DOMAINE_DONJON: String = "donjon"
const ID: String = "quete-j1-1"
const ID_SITE: String = "site-j1-donjon"
const SUJETS: Array[String] = ["details", "negocier"]


## La quête de J1 tirée de la seed (flux « donjon » pour le site, « quete » pour le reste).
static func generer(seed_partie: int, carte: CarteMonde, case_ville: Vector2i, reglages: Reglages) -> Dictionary:
	var reglage: Dictionary = reglages.valeur("quetes.donjon_j1", {})
	var r := Hasard.flux(seed_partie, DOMAINE_DONJON, ["j1"])
	var n := r.entier(int(reglage.get("salles_min", 3)), int(reglage.get("salles_max", 6)))
	var premiere: Array = reglage.get("premiere_salle", ["monstres-gobelin", 1])
	var salles: Array = [{"salle": 1, "contenu": "gobelins", "groupe": [[str(premiere[0]), int(premiere[1])]]}]
	var groupes_possibles: Dictionary = reglage.get("groupes", {})
	for i in range(2, n):
		var contenu := str(r.choisir(reglage.get("contenus", ["vide"])))
		var groupe: Array = []
		if groupes_possibles.has(contenu):
			var g: Array = groupes_possibles[contenu]
			groupe.append([str(g[0]), r.entier(int(g[1]), int(g[2]))])
		salles.append({"salle": i, "contenu": contenu, "groupe": groupe})
	var captif := r.reel() < float(reglage.get("chance_captif", 0.5))
	salles.append({"salle": n, "contenu": "chef", "groupe": [[str(reglage.get("chef", "")), 1]], "captif": captif})
	var nom := str(r.choisir(reglage.get("noms", ["le donjon"])))
	var distance := r.entier(int(reglage.get("distance_min", 4)), int(reglage.get("distance_max", 6)))
	var case_site := _case_du_site(r, carte, case_ville, distance, reglage)
	var terrain := float(carte.cout(case_site)) if carte.contient(case_site) else 1.0
	# Le reste de la quête : son propre flux (4.1).
	var q := Hasard.flux(seed_partie, DOMAINE, ["j1-1"])
	var donneur: Dictionary = (q.choisir(reglages.valeur("quetes.donneurs_j1", [{}])) as Dictionary).duplicate(true)
	var taille := str(reglages.valeur("quetes.taille_j1", "moyenne"))
	var chiffres: Dictionary = reglages.valeur("quetes.tailles", {}).get(taille, {})
	var points := points_de_menace(salles)
	var variation := float(reglages.valeur("quetes.variation_or", 0.1))
	var or_po := roundi(points * float(chiffres.get("or_par_point", 0.5)) * lerpf(1.0 - variation, 1.0 + variation, q.reel()))
	var jours_objectif := maxi(1, roundi(float(n) / float(reglages.valeur("quetes.salles_par_jour", 4))))
	var aller_retour := 2 * ceili(distance * terrain / float(CarteMonde.POINTS_PAR_JOUR))
	var delai := clampi(2 * (aller_retour + jours_objectif), int(reglages.valeur("quetes.delai_min_jours", 7)),
		int(reglages.valeur("quetes.delai_max_jours", 60)))
	var titre := "Les gobelins " + ("du " + nom.substr(3) if nom.begins_with("le ") else "de " + nom)
	return {
		"id": ID, "titre": titre, "type": "nettoyer", "taille": taille, "donneur": donneur,
		"site": {"id": ID_SITE, "nom": nom, "case": [case_site.x, case_site.y], "distance": distance,
			"terrain": terrain, "salles": salles},
		"points_menace": points, "offerte_le": 1,
		"accepter_avant": 1 + int(reglages.valeur("quetes.accepter_sous_jours", 7)),
		"delai_jours": delai, "or_base_po": or_po, "or_po": or_po, "xp_part": float(chiffres.get("xp", 0.25)),
		"renommee": int(chiffres.get("renommee", 2)), "conseille": "2 personnages",
		"statut": "offerte", "echeance": -1, "cause_echec": "", "salles_faites": [], "chef_enfui": false,
		"revele": [], "tests": {}, "pillage_a_venir": false,
	}


## Points de menace du site ([04]) : XP des monstres × nombre × multiplicateur de nombre
## (1 seul ×1, 2 ×1,5, plus ×2).
static func points_de_menace(salles: Array, catalogue: Catalogue = null) -> int:
	var xp_par_fiche := {"monstres-gobelin": 50, "monstres-loup": 50, "monstres-chef-de-bande-gobelin-leger": 100}
	var total := 0.0
	for salle: Dictionary in salles:
		for ligne: Array in salle.get("groupe", []):
			var k := int(ligne[1])
			var xp := int(xp_par_fiche.get(str(ligne[0]), 0))
			if catalogue and catalogue.a(StringName(str(ligne[0]))):
				xp = int(catalogue.fiche(StringName(str(ligne[0]))).valeur("xp_donnee", xp))
			total += xp * k * (1.0 if k <= 1 else 1.5 if k == 2 else 2.0)
	return roundi(total)


## Une case à la bonne distance de la ville : le biome des tertres si possible, jamais
## l'eau ni un pic.
static func _case_du_site(r: FluxHasard, carte: CarteMonde, case_ville: Vector2i, distance: int, reglage: Dictionary) -> Vector2i:
	var exclues: Array = reglage.get("cases_exclues", [])
	var preferees: Array[Vector2i] = []
	var possibles: Array[Vector2i] = []
	for decalage in CarteMonde.cases_de_l_hexagone(distance):
		var c := case_ville + decalage
		if CarteMonde.distance(c, case_ville) != distance or not carte.contient(c):
			continue
		if exclues.has(carte.cases[c]["type"]):
			continue
		possibles.append(c)
		if carte.cases[c]["biome"] == StringName(str(reglage.get("biome_prefere", ""))):
			preferees.append(c)
	var liste := preferees if not preferees.is_empty() else possibles
	if liste.is_empty():
		return case_ville + Vector2i(distance, 0)
	return liste[r.entier(0, liste.size() - 1)]


## La case où se tient le donneur : la ville du joueur, ou pour un nomade le village PNJ
## le plus proche du départ (Alexandre, 22 déc., Validé). ville = null : pas de ville.
static func case_du_donneur(quete: Dictionary, ville: Ville) -> Variant:
	if quete.has("case_donneur"):
		var c: Array = quete["case_donneur"]
		return Vector2i(int(c[0]), int(c[1]))
	return ville.case_ville if ville else null


## Le lieu PNJ non hostile (village ou plaque tournante) le plus proche de la case, ou {}.
static func village_le_plus_proche(carte: CarteMonde, depuis: Vector2i) -> Dictionary:
	var meilleur: Dictionary = {}
	for lieu: Dictionary in carte.etablissements.lieux:
		if bool(lieu["hostile"]) or not ["village", "plaque_tournante"].has(str(lieu["genre"])):
			continue
		if meilleur.is_empty() or CarteMonde.distance(lieu["case"], depuis) < CarteMonde.distance(meilleur["case"], depuis):
			meilleur = lieu
	return meilleur


static func case_du_site(quete: Dictionary) -> Vector2i:
	var c: Array = quete["site"]["case"]
	return Vector2i(int(c[0]), int(c[1]))


## Pose les salles habitées dans la Population (à sa création).
static func placer_le_site(quete: Dictionary, population: Population, carte: CarteMonde) -> void:
	var case_site := case_du_site(quete)
	var zone := carte.zone_de(case_site) if carte.contient(case_site) else -1
	for salle: Dictionary in quete["site"]["salles"]:
		var membres: Dictionary = {}
		for ligne: Array in salle.get("groupe", []):
			membres[StringName(str(ligne[0]))] = int(membres.get(StringName(str(ligne[0])), 0)) + int(ligne[1])
		if membres.is_empty():
			continue
		var chef := StringName(str(salle["groupe"][0][0])) if salle.get("contenu", "") == "chef" else &""
		population.ajouter_groupe(zone, case_site, membres, chef, str(quete["site"]["id"]), int(salle["salle"]))


static func derniere_salle(quete: Dictionary) -> int:
	return int((quete["site"]["salles"] as Array).back()["salle"])


## Les salles habitées du site, dans l'ordre.
static func salles_habitees(quete: Dictionary) -> Array[int]:
	var liste: Array[int] = []
	for salle: Dictionary in quete["site"]["salles"]:
		if not (salle.get("groupe", []) as Array).is_empty():
			liste.append(int(salle["salle"]))
	return liste


## "" si ce groupe peut être combattu maintenant ; sinon la raison (les salles dans l'ordre).
static func raison_combat(quete: Dictionary, groupe: Dictionary) -> String:
	if str(groupe.get("site", "")) != str(quete["site"]["id"]):
		return ""
	var salle := int(groupe["salle"])
	var faites: Array = quete["salles_faites"]
	if faites.has(salle):
		return "Cette salle est déjà nettoyée."
	for s in salles_habitees(quete):
		if s < salle and not faites.has(s):
			return "Il faut d'abord passer la salle %d." % s
	return ""


## Le bonus d'un test du héros (Proposé (provisoire) : le modificateur, sans maîtrise de compétence).
static func chance_du_test(quete: Dictionary, sujet: String, heros: Personnage, reglages: Reglages) -> int:
	var test: Dictionary = reglages.valeur("quetes.test_" + sujet, {})
	var bonus := heros.modificateur(str(test.get("caracteristique", "sagesse")))
	var avantage := 0
	if sujet == "negocier":
		var attitude := str(quete["donneur"].get("attitude", "amical"))
		avantage = 1 if attitude == "amical" else -1 if attitude == "hostile" else 0
	return RegleReussite.chance(bonus, int(test.get("dd", 10)), avantage)


## L'XP d'une quête réussie, pour chaque héros : part × XP du niveau du héros principal,
## × la part des quêtes de l'option choisie face à l'option A ([03] 3b et 2, drapeaux).
static func xp_de_recompense(quete: Dictionary, niveau_principal: int, reglages: Reglages = null) -> int:
	var xp_du_niveau := Progression.xp_pour_niveau(niveau_principal + 1) - Progression.xp_pour_niveau(niveau_principal)
	return roundi(float(quete["xp_part"]) * xp_du_niveau * OptionsV1.mult_xp_source(reglages, "quetes"))


## Remet les nombres d'une quête relue du JSON dans leur type.
static func depuis_dict(d: Dictionary) -> Dictionary:
	var q := d.duplicate(true)
	for cle in ["points_menace", "offerte_le", "accepter_avant", "delai_jours", "or_base_po", "or_po", "renommee", "echeance"]:
		q[cle] = int(q.get(cle, 0))
	q["xp_part"] = float(q.get("xp_part", 0.25))
	q["chef_enfui"] = bool(q.get("chef_enfui", false))
	q["pillage_a_venir"] = bool(q.get("pillage_a_venir", false))
	q["salles_faites"] = (q.get("salles_faites", []) as Array).map(func(s: Variant) -> int: return int(s))
	if q.has("case_donneur"):
		q["case_donneur"] = [int(q["case_donneur"][0]), int(q["case_donneur"][1])]
	if q.has("cibles"):
		q["cibles"] = (q["cibles"] as Array).map(func(g: Variant) -> int: return int(g))
	for cle in ["parler_dd", "payer_po", "embuscade", "quantite", "remboursement_po"]:
		if q.has(cle):
			q[cle] = int(q[cle])
	var site: Dictionary = q["site"]
	site["case"] = [int(site["case"][0]), int(site["case"][1])]
	site["distance"] = int(site["distance"])
	site["terrain"] = float(site["terrain"])
	var salles: Array = []
	for salle: Dictionary in site["salles"]:
		var s := salle.duplicate(true)
		s["salle"] = int(s["salle"])
		s["groupe"] = (s.get("groupe", []) as Array).map(func(l: Array) -> Array: return [str(l[0]), int(l[1])])
		if s.has("groupe_id"):
			s["groupe_id"] = int(s["groupe_id"])
		salles.append(s)
	site["salles"] = salles
	return q
