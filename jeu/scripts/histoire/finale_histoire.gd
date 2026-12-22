class_name FinaleHistoire
extends RefCounted
## La finale d'une histoire : annoncée des jours avant avec sa force et ses raisons, puis un
## raid sur la base des héros (la ville, ou le village de quête d'un nomade).
##
## Le raid vient en vagues, posées sur la case de la base à l'aube du jour dit ; le chef mène
## la dernière. Chaque vague est un combat qui prend une action. Gagner la dernière, c'est la
## victoire. Fuir, être vaincu, ou laisser une vague debout à l'aube suivante, c'est la
## défaite : la ville du joueur tombe (Partie.perdre_ville), mais la partie continue tant
## qu'un héros vit. Vagues et part de chacune : « histoire.finale » (Proposé, à caler avec [02]).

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
	var parts: Array = partie.reglages.valeur("histoire.finale.vagues", [1.0])
	var chefs: Array = partie.reglages.valeur("histoire.finale.chefs", ["monstres-orc"])
	h.finale["etat"] = "raid"
	h.finale["points"] = 0
	for i in parts.size():
		var cible := GroupesHistoire.xp_cible(partie, float(parts[i]) * h.force())
		var membres := GroupesHistoire.composer(flux, partie, cible, chefs if i == parts.size() - 1 else [])
		h.finale["points"] += roundi(GroupesHistoire.xp_ajustee(membres, 4, partie.catalogue))
		(h.finale["vagues"] as Array).append(h.poser_groupe(partie, h.lieux["base"], membres, ID))
	partie.bus.annoncer(&"histoire_raid", {"jour": jour, "force": h.force(), "raisons": h.raisons(),
		"vagues": parts.size(), "case": [h.lieux["base"].x, h.lieux["base"].y]})
	if partie.position == h.lieux["base"]:
		h.engager(partie, h.finale["vagues"][0])


static func apres_combat(h: Histoire, partie: Partie, groupe: Dictionary, issue: String) -> void:
	var jour := partie.horloge.jour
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
	var textes: Dictionary = h.contenu["finale"]["fins"][etat]
	h.noter(partie, jour, "fin", ID, h.variante(ID, etat, textes["journal"]), "",
		{"etat": etat, "epilogue": epilogue(h)})
	if partie == null:
		return
	if etat == "victoire":
		h.recompenser(partie, "majeure", int(h.finale.get("points", 0)))
	else:
		partie.perdre_ville(Partie.VILLE_DE_DEPART)


## Le texte de l'écran de fin de chapitre, ou "" tant que l'histoire court.
static func epilogue(h: Histoire) -> String:
	if not h.est_finie():
		return ""
	return h.variante(ID, "epilogue", h.contenu["finale"]["fins"][h.finale["etat"]]["epilogue"])
