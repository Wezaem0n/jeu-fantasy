class_name Ville
extends RefCounted
## La ville du joueur (fil [05], 5.1 et 5.4 ; étapes 6 et 7 de l'ordre de codage de J1).
##
## Territoire : la case de la ville et les cases à « rayon » de distance (campement : 1,
## soit 7 cases), toujours visibles. Les bâtiments de production (ferme, cabane, camp de
## bûcherons) se posent sur une case du territoire du bon biome, un par case, jamais sur
## une case où vit un groupe de monstres. Rendement × (0,5 + 0,25 × valeur de la case),
## la valeur étant la nourriture ou la production du type de case dans sa fiche Biome.
## Les autres bâtiments prennent une parcelle du plan (J1 : sans effet de voisinage).
## La palissade se paie par case enclose.
##
## Aube de la ville (Proposé, dans l'ordre) : production, consommation, arrivées et
## départs, chantiers, entretien, impôts. L'or est le trésor de la partie (Partie.tresor_pc).
##
## Les chiffres sont dans regles.json, section « ville » (Proposé (provisoire) sauf mention).

const RESSOURCES: Array[String] = ["nourriture", "bois", "pierre", "fer", "cuir"]
## Un bâtiment sans case de la carte (parcelle du plan).
const SANS_CASE := Vector2i(-9999, -9999)

var niveau: StringName = &"campement"
var case_ville: Vector2i = Vector2i.ZERO
var habitants: int = 0
## Les fractions d'arrivées s'additionnent d'un jour à l'autre.
var arrivees_en_attente: float = 0.0
var taux_impots: StringName = &"moyen"
var prosperite: float = 1.0
## Aubes qui restent à la prospérité réduite de moitié après un raid perdu (Raids).
var pillage_jours: int = 0
## Les gardes de la garnison (soldats_v1 de [05], Proposé) : ils ne travaillent plus mais
## mangent comme des habitants (ils en font partie).
var gardes: int = 0
var stocks: Dictionary = {}
## Les bâtiments finis : [{id, case}], case = SANS_CASE pour une parcelle.
var batiments: Array[Dictionary] = []
## Les chantiers : [{id, case, jours_restants}].
var chantiers: Array[Dictionary] = []
## Les cases encloses par la palissade.
var enclos: Array[Vector2i] = []
## Le dernier bilan de l'aube, pour l'écran : production, consommation, travailleurs…
var dernier_bilan: Dictionary = {}


static func de_depart(reglages: Reglages, carte: CarteMonde, case_de_la_ville: Vector2i = Vector2i.ZERO) -> Ville:
	var ville := Ville.new()
	ville.case_ville = case_de_la_ville
	ville.habitants = int(reglages.valeur("ville.habitants_depart", 10))
	var depart: Dictionary = reglages.valeur("ville.stocks_depart", {})
	for r in RESSOURCES:
		ville.stocks[r] = int(depart.get(r, 0))
	for id: String in reglages.valeur("ville.batiments_depart", []):
		var spec := ville.spec(StringName(id), reglages)
		var case_batiment := SANS_CASE
		if spec.has("biomes"):
			case_batiment = ville._meilleure_case_libre(StringName(id), reglages, carte, null)
			if case_batiment == SANS_CASE:
				# Sans case du bon biome autour de la ville, le bâtiment de départ prend la
				# première case voisine libre, jamais sur l'eau ni sur un pic (fil [05], Proposé).
				var exclus: Array = reglages.valeur("ville.types_de_case_exclus_du_repli", [])
				for voisine in CarteMonde.voisines(ville.case_ville):
					if carte.cases.has(voisine) and not ville.case_occupee(voisine) \
							and not exclus.has(carte.cases[voisine]["type"]):
						case_batiment = voisine
						break
		ville.batiments.append({"id": StringName(id), "case": case_batiment})
	return ville


## Arrête tous les bâtiments de ce type pendant quelques aubes (ferme pillée, fil [04]).
func arreter(id: StringName, jours: int) -> void:
	for b in batiments:
		if b["id"] == id:
			b["arret"] = maxi(int(b.get("arret", 0)), jours)


## Un pillage : une part de chaque réserve disparaît, et une part des bâtiments de production
## (un au moins) s'arrête pendant « jours » aubes. Renvoie {stocks, batiments, jours}.
func piller(part_reserves: float, part_batiments: float, jours: int, flux: FluxHasard, reglages: Reglages) -> Dictionary:
	var voles := {}
	for r in RESSOURCES:
		var vole := floori(int(stocks.get(r, 0)) * part_reserves)
		if vole > 0:
			stocks[r] = int(stocks[r]) - vole
			voles[r] = vole
	var intacts := batiments.filter(func(b: Dictionary) -> bool: return spec(b["id"], reglages).has("produit"))
	var abimes: Array[String] = []
	for i in ceili(intacts.size() * part_batiments):
		var b: Dictionary = flux.choisir(intacts)
		intacts.erase(b)
		b["arret"] = maxi(int(b.get("arret", 0)), jours)
		abimes.append(String(b["id"]))
	return {"stocks": voles, "batiments": abimes, "jours": jours}


func spec(id: StringName, reglages: Reglages) -> Dictionary:
	return reglages.valeur("ville.batiments", {}).get(String(id), {})


func rayon(reglages: Reglages) -> int:
	return int(reglages.valeur("ville.rayon_du_territoire", {}).get(String(niveau), 1))


func dans_le_territoire(case_axiale: Vector2i, reglages: Reglages) -> bool:
	return CarteMonde.distance(case_axiale, case_ville) <= rayon(reglages)


func nombre(id: StringName) -> int:
	return batiments.filter(func(b: Dictionary) -> bool: return b["id"] == id).size()


func case_occupee(case_axiale: Vector2i) -> bool:
	return batiments.any(func(b: Dictionary) -> bool: return b["case"] == case_axiale) \
		or chantiers.any(func(c: Dictionary) -> bool: return c["case"] == case_axiale)


## "" si le bâtiment peut aller sur cette case, sinon la raison.
func raison_case(id: StringName, case_axiale: Vector2i, reglages: Reglages, carte: CarteMonde, population: Population) -> String:
	var biomes: Array = spec(id, reglages).get("biomes", [])
	if biomes.is_empty():
		return ""
	if not dans_le_territoire(case_axiale, reglages) or case_axiale == case_ville:
		return "Cette case n'est pas dans le territoire de la ville."
	if not biomes.has(String(carte.biome(case_axiale))):
		return "Il faut une case de : %s." % ", ".join(biomes.map(func(b: String) -> String: return b.trim_prefix("biomes-")))
	if case_occupee(case_axiale):
		return "Il y a déjà un bâtiment sur cette case."
	if population and not population.groupes_sur(case_axiale).is_empty():
		return "Un groupe de monstres vit sur cette case : il faut d'abord le chasser."
	return ""


## La valeur d'une case pour un bâtiment (nourriture ou production du type de case),
## et le multiplicateur de rendement 0,5 + 0,25 × valeur.
static func multiplicateur(case_axiale: Vector2i, cle_valeur: String, carte: CarteMonde, catalogue: Catalogue) -> float:
	var fiche := catalogue.fiche(carte.biome(case_axiale))
	var valeur := 2
	if fiche:
		for t: Dictionary in fiche.valeur("cases", []):
			if str(t.get("nom", "")) == carte.cases[case_axiale]["type"]:
				valeur = int(t.get(cle_valeur, 2))
	return 0.5 + 0.25 * valeur


## La meilleure case libre du territoire pour ce bâtiment (celle que l'écran propose).
func meilleure_case_libre(id: StringName, reglages: Reglages, carte: CarteMonde, population: Population) -> Vector2i:
	return _meilleure_case_libre(id, reglages, carte, population)


func _meilleure_case_libre(id: StringName, reglages: Reglages, carte: CarteMonde, population: Population) -> Vector2i:
	var meilleure := SANS_CASE
	var meilleur_mult := -1.0
	var cle: String = spec(id, reglages).get("valeur", "production")
	for c in CarteMonde.cases_de_l_hexagone(rayon(reglages)):
		var case_axiale := c + case_ville
		if not carte.contient(case_axiale) or not raison_case(id, case_axiale, reglages, carte, population).is_empty():
			continue
		var m := multiplicateur(case_axiale, cle, carte, carte.catalogue)
		if m > meilleur_mult:
			meilleur_mult = m
			meilleure = case_axiale
	return meilleure


func logements(reglages: Reglages) -> int:
	var total := 0
	for b in batiments:
		total += int(spec(b["id"], reglages).get("loge", 0))
	return total


func plafond_stock(ressource: String, reglages: Reglages) -> int:
	var total := 0
	for b in batiments:
		var s := spec(b["id"], reglages)
		total += int(s.get("stock_nourriture", 0)) if ressource == "nourriture" else int(s.get("stock", 0))
	return total


func places_de_chantier_libres(reglages: Reglages) -> int:
	var places := int(reglages.valeur("ville.places_de_chantier", {}).get(String(niveau), 1))
	var occupees := chantiers.filter(func(c: Dictionary) -> bool: return not spec(c["id"], reglages).get("hors_chantier", false)).size()
	return places - occupees


func lancer_chantier(id: StringName, case_axiale: Vector2i, reglages: Reglages) -> void:
	chantiers.append({"id": id, "case": case_axiale, "jours_restants": int(spec(id, reglages).get("jours", 1))})


## L'aube de la ville. « tresor » est le trésor de la partie en pc ; renvoie le nouveau trésor.
func aube(tresor: int, reglages: Reglages, carte: CarteMonde, catalogue: Catalogue) -> int:
	var bilan := {"production": {}, "consommation": 0, "arrivees": 0, "departs": 0, "chantiers_finis": [],
		"entretien_pc": 0, "impots_pc": 0, "travailleurs": 0}
	# 1. Production : nourriture d'abord, jusqu'à 10 % de surplus, puis les autres bâtiments.
	var travail := _repartir_le_travail(reglages, carte, catalogue)
	var produit: Dictionary = travail["produit"]
	bilan["travailleurs"] = travail["travailleurs"]
	for r: String in produit:
		var gain := floori(produit[r])
		stocks[r] = mini(int(stocks.get(r, 0)) + gain, maxi(plafond_stock(r, reglages), int(stocks.get(r, 0))))
		bilan["production"][r] = gain
	# 2. Consommation : 1 nourriture par habitant (Validé) ; famine 1 sur 10 par jour.
	var mangeurs := habitants
	var manque := maxi(0, mangeurs - int(stocks["nourriture"]))
	stocks["nourriture"] = maxi(0, int(stocks["nourriture"]) - mangeurs)
	bilan["consommation"] = mangeurs
	if manque > 0:
		var partis := ceili(manque * float(reglages.valeur("ville.part_famine", 0.1)))
		habitants -= partis
		bilan["departs"] = partis
	# 3. Arrivées : attraction × prospérité, avec un surplus de nourriture et des logements libres.
	var production_nourriture := float(produit.get("nourriture", 0.0))
	prosperite = _prosperite(production_nourriture, mangeurs, reglages)
	if pillage_jours > 0:
		prosperite *= float(reglages.valeur("raids.perdu_prosperite_x", 0.5))
		pillage_jours -= 1
	var libres := logements(reglages) - habitants
	if production_nourriture > mangeurs and libres > 0 and manque == 0:
		arrivees_en_attente += float(reglages.valeur("ville.attraction_par_jour", {}).get(String(niveau), 2)) * prosperite
		var venus := mini(floori(arrivees_en_attente), libres)
		arrivees_en_attente -= venus
		habitants += venus
		bilan["arrivees"] = venus
	else:
		arrivees_en_attente = 0.0
	# 4. Chantiers.
	for chantier in chantiers.duplicate():
		chantier["jours_restants"] = int(chantier["jours_restants"]) - 1
		if chantier["jours_restants"] <= 0:
			chantiers.erase(chantier)
			if chantier["id"] == &"batiments-palissade":
				if not enclos.has(chantier["case"]):
					enclos.append(chantier["case"])
			batiments.append({"id": chantier["id"], "case": chantier["case"] if spec(chantier["id"], reglages).has("biomes") else SANS_CASE})
			bilan["chantiers_finis"].append(String(chantier["id"]))
	# 5. Entretien, 6. impôts des habitants sans travail.
	var entretien := 0
	for b in batiments:
		entretien += int(spec(b["id"], reglages).get("entretien_pc", 0))
	var impots := (habitants - int(travail["travailleurs"])) * int(reglages.valeur("ville.impots_pc", {}).get(String(taux_impots), 10))
	bilan["entretien_pc"] = entretien
	bilan["impots_pc"] = impots
	# Les bâtiments arrêtés (ferme pillée) reprennent après leurs jours d'arrêt.
	for b in batiments:
		if int(b.get("arret", 0)) > 0:
			b["arret"] = int(b["arret"]) - 1
			if b["arret"] == 0:
				b.erase("arret")
	dernier_bilan = bilan
	return tresor - entretien + maxi(0, impots)


## Les travailleurs vont d'abord à la nourriture, jusqu'à 10 % de surplus, puis aux autres
## bâtiments de production dans l'ordre où ils ont été construits. {produit, travailleurs}.
func _repartir_le_travail(reglages: Reglages, carte: CarteMonde, catalogue: Catalogue) -> Dictionary:
	var dispo := maxi(0, habitants - gardes)
	var produit: Dictionary = {}
	var cible := ceilf(habitants * (1.0 + float(reglages.valeur("ville.surplus_de_nourriture_vise", 0.1))))
	var producteurs := batiments.filter(func(b: Dictionary) -> bool:
		return spec(b["id"], reglages).has("produit") and int(b.get("arret", 0)) <= 0)
	var nourriciers := producteurs.filter(func(b: Dictionary) -> bool: return (spec(b["id"], reglages)["produit"] as Dictionary).has("nourriture"))
	var autres := producteurs.filter(func(b: Dictionary) -> bool: return not (spec(b["id"], reglages)["produit"] as Dictionary).has("nourriture"))
	var travailleurs := 0
	for b: Dictionary in nourriciers:
		var s := spec(b["id"], reglages)
		var m := multiplicateur(b["case"], str(s.get("valeur", "nourriture")), carte, catalogue)
		var par_travailleur := float(s["produit"]["nourriture"]) * m
		var faits := 0
		while faits < int(s.get("travailleurs", 0)) and dispo > 0 and float(produit.get("nourriture", 0.0)) < cible:
			faits += 1
			dispo -= 1
			for r: String in s["produit"]:
				produit[r] = float(produit.get(r, 0.0)) + float(s["produit"][r]) * m
		travailleurs += faits
		if par_travailleur <= 0.0:
			break
	for b: Dictionary in autres:
		var s := spec(b["id"], reglages)
		var m := multiplicateur(b["case"], str(s.get("valeur", "production")), carte, catalogue)
		var faits := mini(int(s.get("travailleurs", 0)), dispo)
		dispo -= faits
		travailleurs += faits
		for r: String in s["produit"]:
			produit[r] = float(produit.get(r, 0.0)) + float(s["produit"][r]) * m * faits
	return {"produit": produit, "travailleurs": travailleurs}


## Prospérité de 0 à 1,5 (Proposé, provisoire) : 1 ; impôts bas ×1,25, hauts ×0,5 ; surplus de
## nourriture sous 10 % ×0,5, déficit ×0 ; +0,1 par service (marché, auberge, temple, muraille).
func _prosperite(production: float, consommation: int, reglages: Reglages) -> float:
	var p := float(reglages.valeur("ville.prosperite_impots", {}).get(String(taux_impots), 1.0))
	if production < consommation:
		p = 0.0
	elif production < consommation * 1.1:
		p *= 0.5
	for b in batiments:
		if spec(b["id"], reglages).get("service", false):
			p += 0.1
	return clampf(p, 0.0, 1.5)


func vers_dict() -> Dictionary:
	return {
		"niveau": String(niveau), "case": [case_ville.x, case_ville.y], "habitants": habitants,
		"arrivees_en_attente": arrivees_en_attente, "taux_impots": String(taux_impots), "prosperite": prosperite,
		"pillage_jours": pillage_jours,
		"gardes": gardes,
		"stocks": stocks.duplicate(),
		"batiments": batiments.map(func(b: Dictionary) -> Dictionary:
			var texte := {"id": String(b["id"]), "case": [b["case"].x, b["case"].y]}
			if b.has("arret"):
				texte["arret"] = b["arret"]
			return texte),
		"chantiers": chantiers.map(func(c: Dictionary) -> Dictionary: return {"id": String(c["id"]), "case": [c["case"].x, c["case"].y], "jours_restants": c["jours_restants"]}),
		"enclos": enclos.map(func(c: Vector2i) -> Array: return [c.x, c.y]),
	}


static func depuis_dict(donnees: Dictionary) -> Ville:
	var ville := Ville.new()
	ville.niveau = StringName(str(donnees.get("niveau", "campement")))
	var c: Array = donnees.get("case", [0, 0])
	ville.case_ville = Vector2i(int(c[0]), int(c[1]))
	ville.habitants = int(donnees.get("habitants", 0))
	ville.arrivees_en_attente = float(donnees.get("arrivees_en_attente", 0.0))
	ville.taux_impots = StringName(str(donnees.get("taux_impots", "moyen")))
	ville.prosperite = float(donnees.get("prosperite", 1.0))
	ville.pillage_jours = int(donnees.get("pillage_jours", 0))
	ville.gardes = int(donnees.get("gardes", 0))
	var stocks_lus: Dictionary = donnees.get("stocks", {})
	for r in RESSOURCES:
		ville.stocks[r] = int(stocks_lus.get(r, 0))
	for b: Dictionary in donnees.get("batiments", []):
		var batiment := {"id": StringName(str(b["id"])), "case": Vector2i(int(b["case"][0]), int(b["case"][1]))}
		if b.has("arret"):
			batiment["arret"] = int(b["arret"])
		ville.batiments.append(batiment)
	for ch: Dictionary in donnees.get("chantiers", []):
		ville.chantiers.append({"id": StringName(str(ch["id"])), "case": Vector2i(int(ch["case"][0]), int(ch["case"][1])),
			"jours_restants": int(ch["jours_restants"])})
	for e: Array in donnees.get("enclos", []):
		ville.enclos.append(Vector2i(int(e[0]), int(e[1])))
	return ville
