class_name OrdreConstruire
extends Ordre
## Lancer un chantier dans la ville (Gouverner, Validé : 1 action, héros principal en ville).
## - Bâtiment de production : sur une case du territoire, du bon biome, libre, sans groupe
##   de monstres (fil [05], 5.1).
## - Palissade : 100 po par case enclose ; sans case donnée, la case de la ville.
## - Logements (maison) : hors des places de chantier ; les autres en prennent une
##   (campement : 1 place).
## Le prix est pris sur le trésor au lancement (Proposé (provisoire) : tout en or en J1).

var batiment: StringName = &""
## La case visée (bâtiment de production ou palissade) ; SANS_CASE sinon.
var case_visee: Vector2i = Ville.SANS_CASE


func _init(id_batiment: StringName = &"", case_axiale: Vector2i = Ville.SANS_CASE) -> void:
	batiment = id_batiment
	case_visee = case_axiale


func type() -> StringName:
	return &"construire"


func parametres() -> Dictionary:
	return {"batiment": String(batiment), "case": [case_visee.x, case_visee.y]}


func charger_parametres(donnees: Dictionary) -> void:
	batiment = StringName(str(donnees.get("batiment", "")))
	var c: Array = donnees.get("case", [Ville.SANS_CASE.x, Ville.SANS_CASE.y])
	case_visee = Vector2i(int(c[0]), int(c[1]))


func prix_pc(partie: Partie) -> int:
	var spec := partie.ville.spec(batiment, partie.reglages)
	if spec.has("prix_po_par_case"):
		return int(spec["prix_po_par_case"]) * 100
	return int(spec.get("prix_po", 0)) * 100


## La case où le chantier va : celle donnée, ou la case de la ville pour la palissade.
func case_du_chantier(partie: Partie) -> Vector2i:
	if batiment == &"batiments-palissade" and case_visee == Ville.SANS_CASE:
		return partie.ville.case_ville
	return case_visee


func verifier(partie: Partie) -> String:
	var raison := partie.peut_gouverner()
	if not raison.is_empty():
		return raison
	var ville := partie.ville
	var spec := ville.spec(batiment, partie.reglages)
	if spec.is_empty() or int(spec.get("jours", 0)) <= 0:
		return "Ce bâtiment ne se construit pas ici : %s." % batiment
	if not spec.get("hors_chantier", false) and ville.places_de_chantier_libres(partie.reglages) <= 0:
		return "Toutes les places de chantier sont prises."
	if spec.has("biomes"):
		if case_visee == Ville.SANS_CASE:
			if ville.meilleure_case_libre(batiment, partie.reglages, partie.monde(), partie.population()) != Ville.SANS_CASE:
				return "Choisissez une case du territoire."
			var terrains: Array[String] = []
			for id: String in spec["biomes"]:
				terrains.append(partie.catalogue.fiche(StringName(id)).nom)
			return "Aucune case libre du territoire ne convient (il faut : %s)." % ", ".join(terrains)
		raison = ville.raison_case(batiment, case_visee, partie.reglages, partie.monde(), partie.population())
		if not raison.is_empty():
			return raison
	if batiment == &"batiments-palissade":
		var c := case_du_chantier(partie)
		if not ville.dans_le_territoire(c, partie.reglages):
			return "La palissade enclôt une case du territoire."
		if ville.enclos.has(c) or ville.chantiers.any(func(ch: Dictionary) -> bool: return ch["id"] == batiment and ch["case"] == c):
			return "Cette case est déjà enclose."
	for r: String in (spec.get("materiaux", {}) as Dictionary):
		if int(ville.stocks.get(r, 0)) < int(spec["materiaux"][r]):
			return "Il faut %d %s dans les réserves (il y en a %d)." % [int(spec["materiaux"][r]), r, int(ville.stocks.get(r, 0))]
	if partie.tresor_pc < prix_pc(partie):
		return "Il faut %d po, le trésor n'en a que %d." % [prix_pc(partie) / 100, partie.tresor_pc / 100]
	return ""


func appliquer(partie: Partie) -> void:
	partie.tresor_pc -= prix_pc(partie)
	var spec := partie.ville.spec(batiment, partie.reglages)
	for r: String in (spec.get("materiaux", {}) as Dictionary):
		partie.ville.stocks[r] = int(partie.ville.stocks.get(r, 0)) - int(spec["materiaux"][r])
	var c := case_du_chantier(partie)
	partie.ville.lancer_chantier(batiment, c, partie.reglages)
	partie.bus.annoncer(&"chantier_lance", {"batiment": String(batiment), "case": [c.x, c.y], "jour": partie.horloge.jour})
	partie.horloge.terminer_actions(1)
