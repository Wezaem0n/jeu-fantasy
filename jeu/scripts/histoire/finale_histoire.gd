class_name FinaleHistoire
extends RefCounted
## La finale d'une histoire : annoncée des jours avant avec sa force et ses raisons, puis un
## raid sur la base des héros (la ville, ou le village de quête d'un nomade).
##
## Le raid vient en vagues, posées sur la case de la base à l'aube du jour dit ; le chef mène
## la dernière. Chaque vague est un combat qui prend une action. Gagner la dernière, c'est la
## victoire. Fuir, être vaincu, ou laisser une vague debout à l'aube suivante, c'est la
## défaite : la horde pille la ville du joueur puis repart, et le joueur garde sa ville
## (Alexandre, 22 déc., Validé). Vagues, budget et part pillée : « histoire.finale » (Proposé).

const ID: String = "finale"


static func aube(h: Histoire, partie: Partie, jour: int) -> void:
	var regle: Dictionary = h.contenu["finale"]
	var fin := h.jour_de_la_finale()
	if h.finale["etat"] == "attente" and jour >= fin - int(regle["annonce_jours_avant"]):
		h.finale["etat"] = "annoncee"
		h.roles["jours"] = str(fin - jour)
		h.noter(partie, jour, "finale", ID, h.variante(ID, "annonce", regle["annonce"]), "",
			{"force": h.force(), "raisons": h.raisons()})
	if jour == fin - 1:
		h.noter(partie, jour, "veille", ID, h.variante(ID, "veille", regle["veille"]))
	elif jour == fin and partie:
		_lancer_le_raid(h, partie, jour)
	elif jour > fin:
		finir(h, partie, "defaite", jour)


static func _lancer_le_raid(h: Histoire, partie: Partie, jour: int) -> void:
	var flux := Hasard.flux(h.seed_partie, Histoire.DOMAINE, h.cles([ID, "raid"]))
	var parts := GroupesHistoire.vagues_de_la_finale(partie)
	var budget := GroupesHistoire.budget_de_la_finale(partie, h.force())
	var chefs: Array = h.reglage(partie, "finale.chefs", ["monstres-orc"])
	var lieu: Vector2i = h.lieux.get(h.lieu_de_la_finale(), h.lieux["base"])
	h.finale["etat"] = "raid"
	h.finale["points"] = 0
	h.finale["nb_vagues"] = parts.size()
	for i in parts.size():
		var dernier := i == parts.size() - 1
		var membres := GroupesHistoire.composer(flux, partie, budget * float(parts[i]),
			chefs if dernier else [], true, h.reglage(partie, "monstres", []), str(h.reglage(partie, "monstre_prefere", "")))
		h.finale["points"] += roundi(GroupesHistoire.xp_ajustee(membres, 4, partie.catalogue))
		var numero := h.poser_groupe(partie, lieu, membres, ID)
		(h.finale["vagues"] as Array).append(numero)
		if dernier:
			_nommer_le_chef(h, partie, numero, chefs)
	partie.bus.annoncer(&"histoire_raid", {"jour": jour, "force": h.force(), "raisons": h.raisons(),
		"vagues": parts.size(), "case": [lieu.x, lieu.y], "mechant": h.nom_du_mechant()})
	if partie.position == lieu:
		h.engager(partie, h.finale["vagues"][0])


## Le chef de la dernière vague porte le nom du méchant de l'histoire en combat ([04], 23 déc.).
static func _nommer_le_chef(h: Histoire, partie: Partie, numero: int, chefs: Array) -> void:
	var nom := h.nom_du_mechant()
	var groupe: Dictionary = partie.population().groupes[numero]
	for id: StringName in groupe["membres"]:
		if chefs.has(String(id)) and not nom.is_empty():
			groupe["noms"] = {String(id): nom}


static func apres_combat(h: Histoire, partie: Partie, groupe: Dictionary, issue: String) -> void:
	var jour := partie.horloge.jour
	h.finale["engagee"] = 1
	if ["heros_fuient", "defaite"].has(issue):
		finir(h, partie, "defaite", jour)
	elif ["victoire", "monstres_fuient"].has(issue):
		var vagues: Array = h.finale["vagues"]
		h.retirer_groupe(partie, int(groupe["id"]))
		vagues.erase(int(groupe["id"]))
		if vagues.is_empty():
			finir(h, partie, "victoire", jour)
		else:
			h.engager(partie, vagues[0])


static func finir(h: Histoire, partie: Partie, etat: String, jour: int) -> void:
	h.finale["etat"] = etat
	for numero: int in h.finale["vagues"]:
		h.retirer_groupe(partie, numero)
	(h.finale["vagues"] as Array).clear()
	if etat == "defaite" and _base_est_la_ville(h, partie):
		h.finale["pertes"] = _piller(h, partie)
	h.noter(partie, jour, "fin", ID, h.variante(ID, etat, _textes_de_fin(h, "journal")), "",
		{"etat": etat, "epilogue": epilogue(h), "pertes": h.finale.get("pertes", {})})
	if etat == "victoire":
		h.recompenser(partie, "majeure", int(h.finale.get("points", 0)))


## Faux pour un nomade : le village que la horde pille n'est pas à lui, il ne perd rien.
static func _base_est_la_ville(h: Histoire, partie: Partie) -> bool:
	return partie != null and partie.ville != null and partie.villes.has(Partie.VILLE_DE_DEPART) \
		and partie.ville.case_ville == h.lieux["base"]


## La horde emporte une part de l'or et des réserves et abîme des bâtiments, puis repart.
## Renvoie les pertes, pour les écrans : {or_pc, stocks, batiments, jours}.
static func _piller(h: Histoire, partie: Partie) -> Dictionary:
	var regle: Dictionary = partie.reglages.valeur("histoire.finale.pillage", {})
	var or_pc := floori(maxi(0, partie.tresor_pc) * float(regle.get("part_or", 0.0)))
	partie.tresor_pc -= or_pc
	var pertes := partie.ville.piller(float(regle.get("part_reserves", 0.0)), float(regle.get("part_batiments", 0.0)),
		int(regle.get("jours_arret", 0)), Hasard.flux(h.seed_partie, Histoire.DOMAINE, h.cles([ID, "pillage"])), partie.reglages)
	pertes["or_pc"] = or_pc
	return pertes


## Le texte de l'écran de fin de chapitre, ou "" tant que l'histoire court.
static func epilogue(h: Histoire) -> String:
	if not h.est_finie():
		return ""
	return h.variante(ID, "epilogue", _textes_de_fin(h, "epilogue"))


## Les textes de cette fin (« journal » ou « epilogue »). Une défaite sans « pertes » est celle
## d'un nomade : la base pillée n'était pas à lui, il a ses propres textes.
static func _textes_de_fin(h: Histoire, champ: String) -> Array:
	var fin: Dictionary = h.contenu["finale"]["fins"][h.finale["etat"]]
	var pour_nomade: bool = h.finale["etat"] == "defaite" and not h.finale.has("pertes")
	# Personne n'est venu au repaire ([04], « journal_absent ») : seul le journal change.
	var absent: bool = h.finale["etat"] == "defaite" and not h.finale.has("engagee") and h.lieu_de_la_finale() != "base"
	if absent and fin.has(champ + "_absent"):
		return fin[champ + "_absent"]
	return fin[champ + "_nomade"] if pour_nomade and fin.has(champ + "_nomade") else fin[champ]
