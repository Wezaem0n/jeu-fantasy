class_name Population
extends RefCounted
## Les monstres du monde, posés une fois pour toutes au début de la partie (Règles du jeu,
## « Le monde et les populations de monstres » ; modèle à 5 niveaux de [05]).
##
## - Un groupe est posé sur une case de sa zone : dans un repaire (2 sur 3) ou errant.
##   Une rencontre = un groupe, jamais tiré du néant.
## - Le compteur d'une espèce dans une zone (Validé) = la somme des effectifs de ses groupes.
## - Création (Proposé, [05]) : le stock de groupes de chaque anneau (22, 60, 100, 150,
##   195, 240, 280, 325, 365, 410) se répartit entre ses zones au prorata de leurs cases ;
##   chaque zone reçoit 3 à 8 espèces de son biome, utilisables dans l'anneau ; chaque
##   groupe est une rencontre moyenne ou difficile pour 4 héros au milieu de l'anneau
##   (niveau 10p − 5), 8 créatures au plus (un élite seul se pose normalement : la
##   règle N ≥ 2 porte sur la reproduction, en comptant toute l'espèce dans la zone) ; dès l'anneau 4,
##   communs et élites jusqu'à 2 fois la taille maximale de la fiche ; groupe composé =
##   un chef (FP au moins 2p − 4) et une escorte d'une autre espèce ; plancher FP p − 1.
##   Le plafond d'une espèce dans une zone = ses effectifs de départ ÷ 0,8.
## - Autour de la ville (Proposé, [02] et [05]) : aucun groupe à 1 case ; à 2 ou 3 cases,
##   une seule créature de FP ¼ ou moins ; de 4 à 6 cases, un groupe sur deux reste
##   petit ; pas d'araignée géante à moins de 4 cases.
##
## Proposé (provisoire) (fil [06]) :
## - espèces, tailles de groupe et variantes viennent du champ « rencontres » des fiches
##   Biome de l'app (Proposé, [05]) ; le rang donné par la fiche fait foi ;
## - le moteur de combat joue une variante avec sa propre fiche (fiche_de_combat) ;
##   seul un âge ou un profil sans fiche (le dragon adulte) prend celle de sa famille ;
## - les individus rares et boss (nommés) ne sont pas posés ici : ils viendront avec
##   les histoires ;
## - « petit groupe » près de la ville = 2 ou 3 créatures de FP ¼ ou moins (2 loups,
##   3 gobelins), lecture à confirmer avec [05] ;
## - un site de repaire par tranche de 3 groupes en repaire, au moins un par zone dans
##   les anneaux 1 à 3 ; pas encore de type de structure.
##
## Tout dépend de la seed (domaine « population », un flux par zone) : la même seed
## redonne les mêmes groupes, quel que soit le moment où la population est calculée.

const DOMAINE: String = "population"
const ARAIGNEE_GEANTE: StringName = &"monstres-araignee-geante"

## Les groupes : {id, zone, case: Vector2i, repaire: bool, chef: StringName (ou &""),
## membres: {id du monstre: nombre}}.
var groupes: Array[Dictionary] = []
## zone → {id du monstre: plafond}.
var plafonds: Dictionary = {}
## zone → les espèces de la zone (Array[StringName]).
var especes: Dictionary = {}
## zone → les cases des repaires (Array[Vector2i]).
var sites: Dictionary = {}
## zone → {espèce sans reproduction: lot de départ}, pour les fournées des sources.
var lots_source: Dictionary = {}
## Les mises à jour mensuelles déjà faites (numéro du dernier mois).
var dernier_mois: int = 0
var _par_zone: Dictionary = {}


## Pose toute la population d'une carte.
static func creer(carte: CarteMonde, catalogue: Catalogue, reglages: Reglages) -> Population:
	var population := Population.new()
	var par_biome := especes_des_biomes(catalogue)
	var stocks: Array = reglages.valeur("population.stock_par_anneau", [22, 60, 100, 150, 195, 240, 280, 325, 365, 410])
	var zones_par_anneau: Dictionary = {}
	for zone in carte.zones:
		var p: int = zone["anneau"]
		if not zones_par_anneau.has(p):
			zones_par_anneau[p] = []
		(zones_par_anneau[p] as Array).append(zone)
	var rencontres_possibles: Dictionary = {}
	for p: int in zones_par_anneau.keys():
		# Les zones dont le biome n'a aucune rencontre dans l'anneau restent vides ;
		# le stock de l'anneau va aux autres, toujours au prorata des cases.
		var habitables: Array = []
		for zone: Dictionary in zones_par_anneau[p]:
			var cle := "%s:%d" % [zone["biome"], p]
			if not rencontres_possibles.has(cle):
				rencontres_possibles[cle] = rencontres_de(p, par_biome.get(String(zone["biome"]), {}), reglages)
			if not (rencontres_possibles[cle] as Array).is_empty():
				habitables.append(zone)
		var stock: int = int(stocks[p - 1]) if p - 1 < stocks.size() else int(stocks.back())
		var parts := _repartir(stock, habitables)
		for i in habitables.size():
			var zone: Dictionary = habitables[i]
			population._peupler_zone(carte, zone, parts[i], rencontres_possibles["%s:%d" % [zone["biome"], p]],
				par_biome.get(String(zone["biome"]), {}), reglages)
	population._indexer()
	return population


static var _cache_especes: Dictionary = {}


## Les espèces qu'on peut poser dans chaque biome, lues dans le champ « rencontres » des
## fiches Biome de l'app (Proposé, [05]) : biome → {id → {id, base (fiche Monstre),
## variante, fp, f, xp, gmin, gmax, rang, type}}. Les âges des dragons et les profils de
## PNJ (sous-champs « ages » et « profils ») remplacent leur fiche ; une variante a pour
## id « fiche#variante ».
static func especes_des_biomes(catalogue: Catalogue) -> Dictionary:
	var cle := catalogue.get_instance_id()
	if _cache_especes.has(cle):
		return _cache_especes[cle]
	var par_biome: Dictionary = {}
	for biome in catalogue.categorie(&"biomes"):
		if biome.tri != "v1":
			continue
		var connues: Dictionary = {}
		for r: Dictionary in biome.valeur("rencontres", []):
			var fiche := _fiche_monstre(catalogue, str(r.get("monstre", "")))
			if fiche == null:
				continue
			var gmin := int(r.get("groupe_min", 1))
			var formes: Array = []
			for age: Dictionary in r.get("ages", []):
				formes.append({"nom": str(age["age"]), "fp": age["fp"], "rang": age.get("rang", r.get("rang")), "gmax": age.get("groupe_max", 1)})
			for profil: Dictionary in r.get("profils", []):
				formes.append({"nom": str(profil["profil"]), "fp": profil["fp"], "rang": profil.get("rang", r.get("rang")), "gmax": profil.get("groupe_max", 1)})
			if formes.is_empty():
				formes.append({"nom": "", "fp": str(fiche.valeur("fp", "0")), "rang": r.get("rang", "commun"), "gmax": r.get("groupe_max", 1)})
			for forme: Dictionary in formes:
				var fp := _fp_texte(forme["fp"])
				var id := String(fiche.identifiant) if forme["nom"].is_empty() else "%s#%s" % [fiche.identifiant, forme["nom"]]
				var gmax := maxi(1, int(forme["gmax"]))
				connues[id] = {
					"id": StringName(id), "base": fiche.identifiant, "variante": forme["nom"],
					"fp": fp, "f": DifficulteRencontre.fp_en_nombre(fp), "xp": DifficulteRencontre.xp_du_fp(fp),
					"gmin": clampi(gmin, 1, gmax), "gmax": gmax, "rang": str(forme["rang"]), "type": fiche.sous_categorie,
					"mouvement": fiche.valeur("mouvement", {}),
				}
		par_biome[String(biome.identifiant)] = connues
	_cache_especes[cle] = par_biome
	return par_biome


## « loup » → monstres-loup ; « pnj_combattants » → la fiche dont l'id commence ainsi.
static func _fiche_monstre(catalogue: Catalogue, id_app: String) -> FicheData:
	var id := "monstres-" + id_app.replace("_", "-")
	if catalogue.a(StringName(id)):
		return catalogue.fiche(StringName(id))
	for fiche in catalogue.categorie(&"monstres"):
		if String(fiche.identifiant).begins_with(id + "-"):
			return fiche
	return null


## 0,125 → « 1/8 », 3 → « 3 », « 1/4 » reste « 1/4 ».
static func _fp_texte(fp: Variant) -> String:
	if fp is String:
		return fp
	var f := float(fp)
	if is_equal_approx(f, 0.125):
		return "1/8"
	if is_equal_approx(f, 0.25):
		return "1/4"
	if is_equal_approx(f, 0.5):
		return "1/2"
	return str(int(f))


## La fiche d'une espèce posée (« monstres-dragon-rouge#jeune » → « monstres-dragon-rouge »).
static func fiche_de(id: StringName) -> StringName:
	return StringName(String(id).get_slice("#", 0))


## La variante d'une espèce posée (« jeune »), ou "".
static func variante_de(id: StringName) -> String:
	return String(id).get_slice("#", 1) if "#" in String(id) else ""


## La fiche avec laquelle une espèce posée se bat et se nomme : celle de sa variante
## (donnees/correctifs/variantes_rencontres.json : un bandit a les PV d'un bandit, pas ceux
## du vétéran de la fiche mère), sinon sa fiche.
static func fiche_de_combat(id: StringName, catalogue: Catalogue) -> StringName:
	var mere := fiche_de(id)
	var variante := variante_de(id)
	if variante.is_empty():
		return mere
	var propre := StringName("%s-%s" % [String(mere).trim_suffix("-"), variante.replace(" ", "-")])
	return propre if catalogue.a(propre) else mere


## Le stock d'un anneau réparti au prorata des cases (plus forts restes, ordre fixe).
static func _repartir(stock: int, zones: Array) -> Array[int]:
	var total := 0
	for zone: Dictionary in zones:
		total += (zone["cases"] as Array).size()
	var parts: Array[int] = []
	var restes: Array = []
	var donne := 0
	for i in zones.size():
		var exact := float(stock) * (zones[i]["cases"] as Array).size() / maxf(1.0, total)
		parts.append(floori(exact))
		donne += floori(exact)
		restes.append([exact - floori(exact), -i])
	restes.sort()
	restes.reverse()
	for j in mini(stock - donne, restes.size()):
		parts[-int(restes[j][1])] += 1
	return parts


## Les rencontres moyennes ou difficiles qu'un biome peut fournir dans l'anneau p,
## pour 4 héros au niveau 10p − 5 : [{chef, membres: {id: n}, xp_bruts}].
static func rencontres_de(p: int, habitats: Dictionary, reglages: Reglages) -> Array[Dictionary]:
	var heros := int(reglages.valeur("population.heros_de_reference", 4))
	var seuils := DifficulteRencontre.seuils_du_groupe(10.0 * p - 5.0, heros)
	var plancher := maxf(0.0, p - 1.0)
	var taille_max := int(reglages.valeur("population.taille_max_groupe", 8))
	var bande_des := int(reglages.valeur("population.bande_des_l_anneau", 4))
	var bande_facteur := int(reglages.valeur("population.bande_facteur", 2))
	var pool: Array[Dictionary] = []
	for id: String in habitats.keys():
		var h: Dictionary = habitats[id]
		if not h["rang"] in ["rare", "boss"]:
			pool.append(h)
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) < String(b["id"]))
	var liste: Array[Dictionary] = []
	for m in pool:
		if m["f"] < plancher:
			continue
		var gmax: int = m["gmax"]
		if m["f"] >= 6.0 and m["gmax"] == 1:
			pass
		elif p >= bande_des and m["rang"] in ["commun", "elite"]:
			gmax *= bande_facteur
		for k in range(m["gmin"], mini(gmax, taille_max) + 1):
			var d := DifficulteRencontre.difficulte(m["xp"] * k * DifficulteRencontre.multiplicateur(k, heros), seuils)
			if d == DifficulteRencontre.MOYENNE or d == DifficulteRencontre.DIFFICILE:
				liste.append({"chef": &"", "membres": {m["id"]: k}, "xp_bruts": m["xp"] * k})
	for c in pool:
		if c["f"] < maxf(plancher + 1.0, 2.0 * p - 4.0) or c["f"] < 1.0:
			continue
		for e in pool:
			if e["id"] == c["id"] or e["f"] < plancher or e["f"] >= c["f"]:
				continue
			for k in range(1, taille_max):
				var brut: int = c["xp"] + e["xp"] * k
				var d := DifficulteRencontre.difficulte(brut * DifficulteRencontre.multiplicateur(1 + k, heros), seuils)
				if d == DifficulteRencontre.MOYENNE or d == DifficulteRencontre.DIFFICILE:
					liste.append({"chef": c["id"], "membres": {c["id"]: 1, e["id"]: k}, "xp_bruts": brut})
	return liste


func _peupler_zone(carte: CarteMonde, zone: Dictionary, nombre: int, possibles: Array[Dictionary],
		habitats: Dictionary, reglages: Reglages) -> void:
	var numero: int = zone["numero"]
	var p: int = zone["anneau"]
	var flux := Hasard.flux(carte.seed_partie, DOMAINE, [numero])
	var cases_zone: Array = (zone["cases"] as Array).filter(
		func(c: Vector2i) -> bool: return CarteMonde.distance(c, Vector2i.ZERO) >= 2)
	if cases_zone.is_empty() or possibles.is_empty():
		return
	# Les espèces de la zone : on ajoute celles de rencontres tirées au hasard, jusqu'à 3 à 8.
	var voulues := flux.entier(int(reglages.valeur("population.especes_min", 3)), int(reglages.valeur("population.especes_max", 8)))
	var ordre: Array = range(possibles.size())
	flux.melanger(ordre)
	var choisies: Dictionary = {}
	for i: int in ordre:
		var siennes: Array = (possibles[i]["membres"] as Dictionary).keys()
		var nouvelles := siennes.filter(func(id: StringName) -> bool: return not choisies.has(id))
		if choisies.is_empty() or choisies.size() + nouvelles.size() <= voulues:
			for id: StringName in nouvelles:
				choisies[id] = true
		if choisies.size() >= voulues:
			break
	var liste_especes: Array[StringName] = []
	for id: StringName in choisies:
		liste_especes.append(id)
	liste_especes.sort()
	especes[numero] = liste_especes
	var rencontres := possibles.filter(func(r: Dictionary) -> bool:
		return (r["membres"] as Dictionary).keys().all(func(id: StringName) -> bool: return choisies.has(id)))
	# Les sites des repaires.
	var part_repaire := float(reglages.valeur("population.part_repaires", 2.0 / 3.0))
	var repaires: Array[bool] = []
	var en_repaire := 0
	for i in nombre:
		repaires.append(flux.reel() < part_repaire)
		en_repaire += 1 if repaires[i] else 0
	var nb_sites := ceili(float(en_repaire) / int(reglages.valeur("population.groupes_par_site", 3)))
	if p <= 3:
		nb_sites = maxi(nb_sites, 1)
	var melange := cases_zone.duplicate()
	flux.melanger(melange)
	var sites_zone: Array[Vector2i] = []
	for i in mini(nb_sites, melange.size()):
		sites_zone.append(melange[i])
	sites[numero] = sites_zone
	var petits := 0
	var vus_pres := 0
	var premier := groupes.size()
	for i in nombre:
		var case_groupe: Vector2i = sites_zone[i % sites_zone.size()] if repaires[i] and not sites_zone.is_empty() \
			else cases_zone[flux.entier(0, cases_zone.size() - 1)]
		var distance := CarteMonde.distance(case_groupe, Vector2i.ZERO)
		var tiree: Dictionary = {}
		if distance <= 3:
			tiree = _creature_seule(liste_especes, habitats, flux)
		elif distance <= 6:
			vus_pres += 1
			if petits < ceili(vus_pres / 2.0):
				tiree = _petit_groupe(liste_especes, habitats, flux)
				if not tiree.is_empty():
					petits += 1
		if tiree.is_empty():
			var permises := rencontres.filter(func(r: Dictionary) -> bool:
				return distance >= 4 or not (r["membres"] as Dictionary).has(ARAIGNEE_GEANTE))
			if permises.is_empty():
				continue
			tiree = permises[flux.entier(0, permises.size() - 1)]
		groupes.append({
			"id": groupes.size(),
			"zone": numero,
			"case": case_groupe,
			"repaire": repaires[i],
			"chef": tiree["chef"],
			"membres": (tiree["membres"] as Dictionary).duplicate(),
		})
	_placer_selon_le_terrain(carte, numero, cases_zone, premier, habitats, reglages)
	var part_plafond := float(reglages.valeur("population.part_du_plafond_au_depart", 0.8))
	var comptes: Dictionary = {}
	for groupe in groupes:
		if groupe["zone"] != numero:
			continue
		for id: StringName in groupe["membres"]:
			comptes[id] = int(comptes.get(id, 0)) + int(groupe["membres"][id])
	var plafonds_zone: Dictionary = {}
	for id: StringName in comptes:
		plafonds_zone[id] = ceili(comptes[id] / part_plafond)
	plafonds[numero] = plafonds_zone
	var lots: Dictionary = {}
	for id: StringName in comptes:
		if habitats.has(String(id)) and not se_reproduit(habitats[String(id)]):
			lots[id] = comptes[id]
	if not lots.is_empty():
		lots_source[numero] = lots


## Près de la ville, à 2 ou 3 cases : une seule créature de FP ¼ ou moins.
## Les types de case qui conviennent à un repaire (fil [06], Proposé (provisoire)).
const CASES_EAU: Array[String] = ["Ruisseau", "Eau stagnante", "Marécage", "Berge", "Gué", "Rivière boueuse", "Oasis", "Récif", "Plage"]
const CASES_HAUTES: Array[String] = ["Pic infranchissable", "Falaise", "Col", "Pente rocheuse", "Affleurement rocheux"]
const CASES_TERRIERS: Array[String] = ["Galerie", "Caverne de champignons", "Gouffre", "Dunes", "Colline", "Vallon", "Affleurement rocheux"]
const CASES_MORTS: Array[String] = ["Cimetière", "Tertre funéraire", "Ruines", "Ruines envahies"]
const CASES_ABRIS: Array[String] = ["Forêt dense", "Forêt ancienne", "Jungle dense", "Bosquet", "Vallon", "Affleurement rocheux",
	"Îlot boisé", "Caverne de champignons", "Galerie", "Ruines", "Ruines envahies", "Cercle de champignons", "Faille"]


## La bande de distance à la ville du joueur (les règles « autour de la ville » en dépendent).
static func _bande(c: Vector2i) -> int:
	var d := CarteMonde.distance(c, Vector2i.ZERO)
	return 0 if d <= 3 else (1 if d <= 6 else 2)


## Note d'une case comme repaire d'une espèce : l'eau pour qui nage, les hauteurs pour
## qui vole, les galeries pour qui creuse, les tombes pour les morts-vivants, sinon un abri ;
## loin des routes.
static func note_de_repaire(carte: CarteMonde, c: Vector2i, espece: Dictionary) -> int:
	var info: Dictionary = carte.cases[c]
	var type_case := str(info.get("type", ""))
	var mouvement: Dictionary = espece.get("mouvement", {}) if espece.get("mouvement", {}) is Dictionary else {}
	var note := 0
	if int(mouvement.get("nage", 0)) > 0:
		if carte.riviere(c) >= 0 or CarteMonde.voisines(c).any(func(v: Vector2i) -> bool: return carte.riviere(v) >= 0):
			note += 3
		if CASES_EAU.has(type_case):
			note += 2
	if int(mouvement.get("vol", 0)) > 0:
		if CASES_HAUTES.has(type_case):
			note += 2
		if float(info.get("altitude", 0.0)) >= 0.7:
			note += 1
	if int(mouvement.get("fouissement", 0)) > 0 and CASES_TERRIERS.has(type_case):
		note += 2
	if str(espece.get("type", "")).to_lower().contains("mort") and CASES_MORTS.has(type_case):
		note += 3
	if CASES_ABRIS.has(type_case):
		note += 1
	if bool(info.get("route", false)):
		note -= 3
	return note


## Après le tirage des groupes d'une zone : chaque site de repaire va sur la case de la
## zone qui convient le mieux à l'espèce la plus forte qui y vit, et les errants rôdent à
## « population.errance_max » cases ou moins d'un repaire de leur zone. Ni l'un ni l'autre à
## 3 cases ou moins d'une ville ou d'un village (zone tampon de [05]) ; si la zone n'a pas
## d'autre case, à 2 ou 3 cases, jamais à 1. Le déplacement garde
## la bande de distance à la ville du joueur (2–3, 4–6, plus loin). Flux à part : les
## groupes tirés ne changent pas.
func _placer_selon_le_terrain(carte: CarteMonde, numero: int, cases_zone: Array, premier: int,
		habitats: Dictionary, reglages: Reglages) -> void:
	var flux := Hasard.flux(carte.seed_partie, DOMAINE, [numero, "terrain"])
	var tampon := int(reglages.valeur("population.tampon_lieux", 3))
	var interdites: Dictionary = {}
	var collees: Dictionary = {}
	if carte.etablissements:
		for lieu: Dictionary in carte.etablissements.lieux:
			for c in carte.cases_autour(lieu["case"], tampon):
				interdites[c] = true
			for c in carte.cases_autour(lieu["case"], 1):
				collees[c] = true
	var libres: Array = cases_zone.filter(func(c: Vector2i) -> bool: return not interdites.has(c))
	flux.melanger(libres)
	# Une zone presque toute dans la zone tampon : à défaut, à 2 cases au moins d'un lieu.
	var a_defaut: Array = cases_zone.filter(func(c: Vector2i) -> bool: return interdites.has(c) and not collees.has(c))
	flux.melanger(a_defaut)
	var anciens: Array = sites.get(numero, [])
	var nouveaux: Array[Vector2i] = []
	var pris: Dictionary = {}
	for site: Vector2i in anciens:
		var forte: Dictionary = {}
		for i in range(premier, groupes.size()):
			var g: Dictionary = groupes[i]
			if not bool(g["repaire"]) or g["case"] != site:
				continue
			for id: StringName in g["membres"]:
				var e: Dictionary = habitats.get(String(id), {})
				if not e.is_empty() and (forte.is_empty() or float(e["f"]) > float(forte["f"])):
					forte = e
		var meilleure := site
		var meilleure_note := -999
		for liste: Array in [libres, a_defaut]:
			for c: Vector2i in liste:
				if pris.has(c) or _bande(c) != _bande(site):
					continue
				var note := note_de_repaire(carte, c, forte)
				if note > meilleure_note:
					meilleure_note = note
					meilleure = c
			if meilleure_note > -999:
				break
		pris[meilleure] = true
		nouveaux.append(meilleure)
		for i in range(premier, groupes.size()):
			if bool(groupes[i]["repaire"]) and groupes[i]["case"] == site:
				groupes[i]["case"] = meilleure
	sites[numero] = nouveaux
	var errance := int(reglages.valeur("population.errance_max", 4))
	var par_bande: Dictionary = {}
	for i in range(premier, groupes.size()):
		var g: Dictionary = groupes[i]
		if bool(g["repaire"]):
			continue
		var bande := _bande(g["case"])
		if not par_bande.has(bande):
			var pres := libres.filter(func(c: Vector2i) -> bool:
				return _bande(c) == bande and nouveaux.any(func(s_: Vector2i) -> bool: return CarteMonde.distance(c, s_) <= errance))
			if pres.is_empty():
				pres = libres.filter(func(c: Vector2i) -> bool: return _bande(c) == bande)
			if pres.is_empty():
				pres = a_defaut.filter(func(c: Vector2i) -> bool: return _bande(c) == bande)
			par_bande[bande] = pres
		var choix: Array = par_bande[bande]
		if not choix.is_empty():
			g["case"] = choix[flux.entier(0, choix.size() - 1)]


static func _creature_seule(liste_especes: Array[StringName], habitats: Dictionary, flux: FluxHasard) -> Dictionary:
	var faibles := _faibles(liste_especes, habitats)
	if faibles.is_empty():
		return {}
	return {"chef": &"", "membres": {faibles[flux.entier(0, faibles.size() - 1)]: 1}}


## Près de la ville, de 4 à 6 cases : 2 ou 3 créatures de FP ¼ ou moins (Proposé, provisoire).
static func _petit_groupe(liste_especes: Array[StringName], habitats: Dictionary, flux: FluxHasard) -> Dictionary:
	var faibles := _faibles(liste_especes, habitats).filter(
		func(id: StringName) -> bool: return int(habitats[String(id)]["gmax"]) >= 2)
	if faibles.is_empty():
		return {}
	var id: StringName = faibles[flux.entier(0, faibles.size() - 1)]
	return {"chef": &"", "membres": {id: flux.entier(2, mini(3, int(habitats[String(id)]["gmax"])))}}


## Les espèces de FP ¼ ou moins de la zone, sinon de son biome.
static func _faibles(liste_especes: Array[StringName], habitats: Dictionary) -> Array:
	var est_faible := func(id: StringName) -> bool:
		return habitats.has(String(id)) and id != ARAIGNEE_GEANTE and float(habitats[String(id)]["f"]) <= 0.25
	var dans_la_zone := liste_especes.filter(est_faible)
	if not dans_la_zone.is_empty():
		return dans_la_zone
	var du_biome: Array = []
	for id: String in habitats:
		if habitats[id]["rang"] == "commun" and est_faible.call(StringName(id)):
			du_biome.append(StringName(id))
	du_biome.sort()
	return du_biome


## Ne se reproduisent pas (Proposé) : morts-vivants, élémentaires, créatures
## artificielles, fiélons et célestes ; ils viennent d'une source.
const TYPES_SANS_REPRODUCTION: Array[String] = ["Morts-vivants", "Élémentaires", "Créatures artificielles", "Fiélons", "Célestes"]


static func se_reproduit(espece: Dictionary) -> bool:
	return not TYPES_SANS_REPRODUCTION.has(str(espece.get("type", "")))


## Taux de reproduction par mois (Proposé, provisoire) : 30 % (FP ½ et moins), 15 % (1 à 2),
## 8 % (3 à 5), 4 % (6 à 10), 1 % au-delà et pour les rares et boss (très lent, Validé).
static func taux_mensuel(espece: Dictionary, reglages: Reglages) -> float:
	var taux: Array = reglages.valeur("population.taux_par_mois", [0.30, 0.15, 0.08, 0.04, 0.01])
	var f := float(espece["f"])
	if espece["rang"] in ["rare", "boss"] or f > 10.0:
		return float(taux[4])
	if f <= 0.5:
		return float(taux[0])
	if f <= 2.0:
		return float(taux[1])
	if f <= 5.0:
		return float(taux[2])
	return float(taux[3])


## La fin du mois (Règles du jeu, Validé : calcul d'un coup, à un moment fixe) :
## - reproduction (Proposé) : dans chaque zone, une espèce d'au moins 2 individus a
##   taux × N × (1 − N ÷ plafond) naissances, arrondies par la seed ; elles complètent
##   d'abord les groupes de la zone, puis forment de nouveaux groupes ;
## - sources (Proposé) : une espèce sans reproduction reçoit une fournée de 25 % de son
##   lot de départ, sans le dépasser, tant que son maître vit (Proposé (provisoire) : les maîtres
##   ne sont pas encore posés, ils vivent tous).
## Renvoie {naissances, fournees, nouveaux_groupes}.
## sites_fermes : {case: true} des sites vidés encore fermés à la repousse (lieux à explorer).
func mise_a_jour_du_mois(carte: CarteMonde, catalogue: Catalogue, reglages: Reglages, mois: int,
		sites_fermes: Dictionary = {}) -> Dictionary:
	var bilan := {"naissances": 0, "fournees": 0, "nouveaux_groupes": 0}
	if mois <= dernier_mois:
		return bilan
	dernier_mois = mois
	var par_biome := especes_des_biomes(catalogue)
	var part_fournee := float(reglages.valeur("population.part_fournee_source", 0.25))
	for zone in carte.zones:
		var numero: int = zone["numero"]
		if not _par_zone.has(numero):
			continue
		var habitats: Dictionary = par_biome.get(String(zone["biome"]), {})
		var flux := Hasard.flux(carte.seed_partie, DOMAINE + ".mois", [mois, numero])
		var totaux := compteurs(numero)
		var ids: Array = totaux.keys()
		ids.sort()
		for id: StringName in ids:
			var espece: Dictionary = habitats.get(String(id), {})
			if espece.is_empty():
				continue
			var n: int = totaux[id]
			var ajout := 0
			if se_reproduit(espece):
				if n < 2:
					continue
				var plafond := maxf(1.0, float((plafonds.get(numero, {}) as Dictionary).get(id, ceili(n / 0.8))))
				var exact := taux_mensuel(espece, reglages) * n * (1.0 - n / plafond)
				ajout = floori(maxf(0.0, exact))
				if flux.reel() < maxf(0.0, exact) - ajout:
					ajout += 1
				bilan["naissances"] += ajout
			else:
				var lot := int((lots_source.get(numero, {}) as Dictionary).get(id, 0))
				ajout = mini(ceili(part_fournee * lot), lot - n)
				if ajout <= 0:
					continue
				bilan["fournees"] += ajout
			if ajout > 0:
				bilan["nouveaux_groupes"] += _placer_naissances(carte, zone, espece, ajout, flux, reglages, sites_fermes)
	return bilan


## Les naissances complètent les groupes de l'espèce dans la zone, puis forment de
## nouveaux groupes (taille maximale de la fiche, doublée dès l'anneau 4). Renvoie le
## nombre de nouveaux groupes.
func _placer_naissances(carte: CarteMonde, zone: Dictionary, espece: Dictionary, nombre: int,
		flux: FluxHasard, reglages: Reglages, sites_fermes: Dictionary = {}) -> int:
	var numero: int = zone["numero"]
	var id: StringName = espece["id"]
	var taille_max := int(reglages.valeur("population.taille_max_groupe", 8))
	var gmax: int = espece["gmax"]
	if int(zone["anneau"]) >= int(reglages.valeur("population.bande_des_l_anneau", 4)) and espece["rang"] in ["commun", "elite"] \
			and not (float(espece["f"]) >= 6.0 and gmax == 1):
		gmax *= int(reglages.valeur("population.bande_facteur", 2))
	gmax = mini(gmax, taille_max)
	var reste := nombre
	for groupe: Dictionary in _par_zone.get(numero, []):
		if reste == 0:
			break
		var membres: Dictionary = groupe["membres"]
		if not membres.has(id) or int(membres[id]) == 0:
			continue
		var place := mini(gmax - int(membres[id]), taille_max - effectif(groupe))
		if place > 0:
			var mis := mini(place, reste)
			membres[id] = int(membres[id]) + mis
			reste -= mis
	var nouveaux := 0
	var cases_zone: Array = (zone["cases"] as Array).filter(
		func(c: Vector2i) -> bool: return CarteMonde.distance(c, Vector2i.ZERO) >= 2)
	while reste > 0 and not cases_zone.is_empty():
		var taille := mini(gmax, reste)
		var en_repaire := flux.reel() < float(reglages.valeur("population.part_repaires", 2.0 / 3.0))
		var sites_zone: Array = (sites.get(numero, []) as Array).filter(func(c: Vector2i) -> bool: return not sites_fermes.has(c))
		var case_groupe: Vector2i = sites_zone[flux.entier(0, sites_zone.size() - 1)] if en_repaire and not sites_zone.is_empty() \
			else cases_zone[flux.entier(0, cases_zone.size() - 1)]
		var groupe := {"id": groupes.size(), "zone": numero, "case": case_groupe,
			"repaire": en_repaire and not sites_zone.is_empty(), "chef": &"", "membres": {id: taille}}
		groupes.append(groupe)
		if not _par_zone.has(numero):
			_par_zone[numero] = []
		(_par_zone[numero] as Array).append(groupe)
		reste -= taille
		nouveaux += 1
	return nouveaux


## Le compteur d'une espèce dans une zone (Validé) : la somme des effectifs de ses groupes.
func compteur(zone: int, espece: StringName) -> int:
	var total := 0
	for groupe: Dictionary in _par_zone.get(zone, []):
		total += int((groupe["membres"] as Dictionary).get(espece, 0))
	return total


## Tous les compteurs d'une zone : {espèce: effectif}.
func compteurs(zone: int) -> Dictionary:
	var totaux: Dictionary = {}
	for groupe: Dictionary in _par_zone.get(zone, []):
		for id: StringName in groupe["membres"]:
			totaux[id] = int(totaux.get(id, 0)) + int(groupe["membres"][id])
	return totaux


func groupes_de_la_zone(zone: int) -> Array:
	return _par_zone.get(zone, [])


func groupes_sur(case_axiale: Vector2i) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for groupe in groupes:
		if groupe["case"] == case_axiale and effectif(groupe) > 0:
			liste.append(groupe)
	return liste


static func effectif(groupe: Dictionary) -> int:
	var total := 0
	for id: StringName in groupe["membres"]:
		total += int(groupe["membres"][id])
	return total


## Vrai pour un groupe qui rôde et peut venir aux héros : ni en repaire, ni gardien d'un
## site, ni posé par une histoire (elle le déplace elle-même), ni en embuscade sur la route
## d'une escorte, et pas encore vaincu.
static func est_errant(groupe: Dictionary) -> bool:
	return not groupe.has("site") and not groupe.has("histoire") and not groupe.has("embuscade") and not groupe.has("raid") \
		and not bool(groupe["repaire"]) and effectif(groupe) > 0


## Retire des monstres tués d'un groupe (pas de respawn, Validé).
func retirer(id_groupe: int, espece: StringName, nombre: int) -> void:
	var membres: Dictionary = groupes[id_groupe]["membres"]
	membres[espece] = maxi(0, int(membres.get(espece, 0)) - nombre)
	if membres[espece] == 0:
		membres.erase(espece)


## Pose un groupe à part (salle d'un site de quête) ; renvoie son id. « site » et « salle »
## le rattachent à son site (fil [04]).
func ajouter_groupe(zone: int, case_axiale: Vector2i, membres: Dictionary, chef: StringName = &"",
		site: String = "", salle: int = 0) -> int:
	var groupe := {"id": groupes.size(), "zone": zone, "case": case_axiale, "repaire": true, "chef": chef,
		"membres": membres.duplicate()}
	if not site.is_empty():
		groupe["site"] = site
		groupe["salle"] = salle
	groupes.append(groupe)
	if not _par_zone.has(zone):
		_par_zone[zone] = []
	(_par_zone[zone] as Array).append(groupe)
	return int(groupe["id"])


func _indexer() -> void:
	_par_zone.clear()
	for groupe in groupes:
		if not _par_zone.has(groupe["zone"]):
			_par_zone[groupe["zone"]] = []
		(_par_zone[groupe["zone"]] as Array).append(groupe)


func vers_dict() -> Dictionary:
	var liste: Array = []
	for groupe in groupes:
		var membres: Dictionary = {}
		for id: StringName in groupe["membres"]:
			membres[String(id)] = groupe["membres"][id]
		var texte := {"id": groupe["id"], "zone": groupe["zone"], "case": [groupe["case"].x, groupe["case"].y],
			"repaire": groupe["repaire"], "chef": String(groupe["chef"]), "membres": membres}
		if groupe.has("site"):
			texte["site"] = groupe["site"]
			texte["salle"] = groupe["salle"]
		if groupe.has("histoire"):
			texte["histoire"] = groupe["histoire"]
		if groupe.has("embuscade"):
			texte["embuscade"] = groupe["embuscade"]
		if groupe.has("raid"):
			texte["raid"] = true
		if groupe.has("noms"):
			texte["noms"] = (groupe["noms"] as Dictionary).duplicate()
		liste.append(texte)
	var plafonds_texte: Dictionary = {}
	for zone: int in plafonds:
		var p: Dictionary = {}
		for id: StringName in plafonds[zone]:
			p[String(id)] = plafonds[zone][id]
		plafonds_texte[str(zone)] = p
	var especes_texte: Dictionary = {}
	for zone: int in especes:
		especes_texte[str(zone)] = (especes[zone] as Array).map(func(id: StringName) -> String: return String(id))
	var sites_texte: Dictionary = {}
	for zone: int in sites:
		sites_texte[str(zone)] = (sites[zone] as Array).map(func(c: Vector2i) -> Array: return [c.x, c.y])
	var lots_texte: Dictionary = {}
	for zone: int in lots_source:
		var l: Dictionary = {}
		for id: StringName in lots_source[zone]:
			l[String(id)] = lots_source[zone][id]
		lots_texte[str(zone)] = l
	return {"groupes": liste, "plafonds": plafonds_texte, "especes": especes_texte, "sites": sites_texte,
		"lots_source": lots_texte, "dernier_mois": dernier_mois}


static func depuis_dict(donnees: Dictionary) -> Population:
	var population := Population.new()
	for g: Dictionary in donnees.get("groupes", []):
		var membres: Dictionary = {}
		for id: String in g["membres"]:
			membres[StringName(id)] = int(g["membres"][id])
		var groupe := {"id": int(g["id"]), "zone": int(g["zone"]),
			"case": Vector2i(int(g["case"][0]), int(g["case"][1])), "repaire": bool(g["repaire"]),
			"chef": StringName(str(g["chef"])), "membres": membres}
		if g.has("site"):
			groupe["site"] = str(g["site"])
			groupe["salle"] = int(g["salle"])
		if g.has("histoire"):
			groupe["histoire"] = str(g["histoire"])
		if g.has("embuscade"):
			groupe["embuscade"] = str(g["embuscade"])
		if g.has("raid"):
			groupe["raid"] = true
		if g.has("noms"):
			groupe["noms"] = (g["noms"] as Dictionary).duplicate()
		population.groupes.append(groupe)
	var plafonds_lus: Dictionary = donnees.get("plafonds", {})
	for zone: String in plafonds_lus:
		var p: Dictionary = {}
		for id: String in plafonds_lus[zone]:
			p[StringName(id)] = int(plafonds_lus[zone][id])
		population.plafonds[int(zone)] = p
	var especes_lues: Dictionary = donnees.get("especes", {})
	for zone: String in especes_lues:
		var liste: Array[StringName] = []
		for id: String in especes_lues[zone]:
			liste.append(StringName(id))
		population.especes[int(zone)] = liste
	var sites_lus: Dictionary = donnees.get("sites", {})
	for zone: String in sites_lus:
		var liste: Array[Vector2i] = []
		for c: Array in sites_lus[zone]:
			liste.append(Vector2i(int(c[0]), int(c[1])))
		population.sites[int(zone)] = liste
	var lots_lus: Dictionary = donnees.get("lots_source", {})
	for zone: String in lots_lus:
		var l: Dictionary = {}
		for id: String in lots_lus[zone]:
			l[StringName(id)] = int(lots_lus[zone][id])
		population.lots_source[int(zone)] = l
	population.dernier_mois = int(donnees.get("dernier_mois", 0))
	population._indexer()
	return population
