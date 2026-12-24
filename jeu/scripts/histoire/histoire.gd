class_name Histoire
extends RefCounted
## Une histoire en cours : un grand méchant suit son plan, et chaque événement découle de ce
## qui s'est passé avant (Alexandre, 22 déc., Validé : un grand méchant dans chaque partie,
## en commençant par « La horde en 30 jours » ; chiffres et détails Proposés, fil [04]).
##
## Le contenu vient de donnees/histoires/*.json, écrit par [04]. Cette classe en applique les
## règles, sans rien savoir d'une histoire précise :
## - les FAITS sont des mots posés par les issues ; un fait n'est jamais retiré ;
## - un ÉVÉNEMENT arrive à l'aube du premier jour de sa fenêtre où ses conditions sont
##   vraies ; sinon il est sauté ; parmi les variantes d'un même « groupe », la seed n'en
##   garde qu'une ;
## - il ouvre une QUÊTE (QuetesHistoire), pose un CHOIX (OrdreChoixHistoire), ou se règle
##   aussitôt ; son ISSUE, « gagne » ou « perd », pose des faits et a des effets ;
## - un PNJ dit la première ligne de DIALOGUE dont les faits sont vrais : il se souvient ;
## - la FINALE (FinaleHistoire) a une force faite de tout ce qui précède, avec ses raisons.
##
## Sans partie (null), les règles tournent seules : c'est ainsi que les tests jouent des
## centaines de seeds.

const DOMAINE: String = "histoire"
const CHEMINS := {&"la_horde_30j": "res://donnees/histoires/horde_30j.json",
	&"le_dragon_30j": "res://donnees/histoires/dragon_30j.json",
	&"le_diable_30j": "res://donnees/histoires/diable_30j.json",
	&"le_necromancien_30j": "res://donnees/histoires/necro_30j.json"}
## « histoire.des_nouvelles_parties » = AU_HASARD : la seed tire parmi « histoire.au_choix ».
const AU_HASARD: StringName = &"au_hasard"

var id: StringName
var seed_partie: int = 0
## Réglages propres à cette histoire (« histoire.par_histoire.<id> » : lieux, monstres, quêtes,
## finale) ; vide pour la horde, qui garde les réglages communs. Pas sauvegardé.
var config: Dictionary = {}
## Le contenu écrit par [04]. Pas sauvegardé : il vient des fichiers du jeu.
var contenu: Dictionary = {}
## MARQUEUR -> texte (noms du chef, de l'allié, des lieux…).
var roles: Dictionary = {}
## base, village, camp, clan, site -> case axiale.
var lieux: Dictionary = {}
var faits: Array[String] = []
## Les événements arrivés : id -> {jour, issue ("" en cours), jour_issue, echeance (choix)}.
var evenements: Dictionary = {}
## Les quêtes de l'histoire, finies comprises (voir QuetesHistoire).
var quetes: Array[Dictionary] = []
## Ce qui s'est passé, pour la page « L'intrigue » : [{jour, genre, id, cause, texte}].
## Genres : annonce, issue, finale, veille, raid, fin.
var journal: Array[Dictionary] = []
## {etat, vagues: [ids des groupes encore debout], nb_vagues (au départ), points, pertes (pillage)} ; états : attente, annoncee, raid, victoire, defaite.
var finale: Dictionary = {"etat": "attente", "vagues": []}

static var _contenus: Dictionary = {}


static func charger_contenu(id_histoire: StringName) -> Dictionary:
	if not _contenus.has(id_histoire):
		var lu: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHEMINS[id_histoire]))
		_contenus[id_histoire] = lu if lu is Dictionary else {}
	return _contenus[id_histoire]


static func existe(id_histoire: StringName) -> bool:
	return CHEMINS.has(id_histoire)


## L'histoire distribuée sur la carte de cette partie, ou null si la carte ne s'y prête pas
## (la partie se joue alors sans histoire).
static func lancer(id_histoire: StringName, partie: Partie) -> Histoire:
	if id_histoire == AU_HASARD:
		var possibles: Array = partie.reglages.valeur("histoire.au_choix", ["la_horde_30j"])
		id_histoire = StringName(str(Hasard.flux(partie.hasard.seed_partie, DOMAINE, ["tirage"]).choisir(possibles)))
	if not existe(id_histoire):
		return null
	var h := Histoire.new(id_histoire, partie.hasard.seed_partie)
	h.config = partie.reglages.valeur("histoire.par_histoire.%s" % id_histoire, {})
	var distribution := RolesHistoire.distribuer(partie, h.contenu, h.cles(), h.config)
	if distribution.is_empty():
		push_warning("Pas de place pour l'histoire %s sur cette carte." % id_histoire)
		return null
	h.roles = distribution["textes"]
	h.lieux = distribution["lieux"]
	return h


func _init(id_histoire: StringName = &"", seed_de_partie: int = 0) -> void:
	id = id_histoire
	seed_partie = seed_de_partie
	if existe(id):
		contenu = Histoire.charger_contenu(id)


## Le début des clés de hasard de cette histoire.
func cles(suite: Array = []) -> Array:
	return [String(id)] + suite


## Un réglage de cette histoire (« histoire.par_histoire.<id>.<cle> »), sinon le réglage commun
## (« histoire.<cle> »).
func reglage(partie: Partie, cle: String, defaut: Variant) -> Variant:
	var ici: Variant = config
	for morceau in cle.split("."):
		if not (ici is Dictionary and (ici as Dictionary).has(morceau)):
			return partie.reglages.valeur("histoire." + cle, defaut) if partie else defaut
		ici = ici[morceau]
	return ici


## Le rôle du méchant (« CHEF », « DRAGON »…) et le fait qui le fait connaître.
func role_du_mechant() -> String:
	return str(config.get("mechant", "CHEF"))


func nom_du_mechant() -> String:
	return str(roles.get(role_du_mechant(), ""))


## Où la finale a lieu : « base » (raid sur la ville) ou un lieu de l'histoire (repaire).
func lieu_de_la_finale() -> String:
	return str((config.get("finale", {}) as Dictionary).get("lieu", "base"))


# --- Le temps ---------------------------------------------------------------------------

func est_finie() -> bool:
	return ["victoire", "defaite"].has(finale["etat"])


func jour_de_la_finale() -> int:
	return int(contenu["finale"]["jour"])


## Le dernier jour où une quête ou un choix peut encore se régler : la veille de la finale.
func dernier_jour() -> int:
	return jour_de_la_finale() - 1


## L'aube : ce qui a expiré d'abord, puis la finale, puis les nouveaux événements.
func aube(partie: Partie, jour: int) -> void:
	if est_finie():
		return
	QuetesHistoire.aube(self, partie, jour)
	for id_ev: String in evenements.keys():
		var suivi: Dictionary = evenements[id_ev]
		if str(suivi["issue"]).is_empty() and suivi.has("echeance") and jour > int(suivi["echeance"]):
			resoudre(partie, id_ev, "perd", jour)
	FinaleHistoire.aube(self, partie, jour)
	if jour >= jour_de_la_finale():
		return
	for e in _evenements_dans_l_ordre():
		if est_declenchable(e, jour) and QuetesHistoire.est_jouable(partie, self, e):
			_declencher(partie, e, jour)


func _evenements_dans_l_ordre() -> Array:
	var liste: Array = (contenu["evenements"] as Array).duplicate()
	liste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ja := int(a["jours"][0])
		var jb := int(b["jours"][0])
		return ja < jb or (ja == jb and str(a["id"]) < str(b["id"])))
	return liste


func est_declenchable(e: Dictionary, jour: int) -> bool:
	return not evenements.has(str(e["id"])) and est_dans_la_partie(e) and jour >= int(e["jours"][0]) and jour <= int(e["jours"][1]) \
		and (e["requiert"] as Array).all(func(f: String) -> bool: return faits.has(f)) \
		and not (e["interdit"] as Array).any(func(f: String) -> bool: return faits.has(f))


## Faux pour une variante que la seed n'a pas retenue (champ « groupe ») : elle n'arrive jamais.
func est_dans_la_partie(e: Dictionary) -> bool:
	if not e.has("groupe"):
		return true
	var variantes := (contenu["evenements"] as Array).filter(func(v: Dictionary) -> bool: return v.get("groupe") == e["groupe"])
	return Hasard.flux(seed_partie, DOMAINE, cles(["groupe", str(e["groupe"])])).choisir(variantes)["id"] == e["id"]


func evenement(id_ev: String) -> Dictionary:
	for e: Dictionary in contenu["evenements"]:
		if str(e["id"]) == id_ev:
			return e
	return {}


func _declencher(partie: Partie, e: Dictionary, jour: int) -> void:
	var id_ev := str(e["id"])
	var suivi := {"jour": jour, "issue": "", "jour_issue": 0}
	evenements[id_ev] = suivi
	var cause := remplir(str(e["cause"])) if e["cause"] != null else ""
	noter(partie, jour, "annonce", id_ev, variante(id_ev, "annonce", e["annonce"]), cause)
	if e["quete"] != null:
		quetes.append(QuetesHistoire.creer(self, partie, e, jour))
	elif e["choix"] != null:
		var delai := int(partie.reglages.valeur("histoire.delai_choix_jours", 3)) if partie else 3
		suivi["echeance"] = mini(jour + delai, dernier_jour())
	else:
		resoudre(partie, id_ev, "gagne", jour)


## L'issue d'un événement : ses faits, ses effets sur la ville, son texte.
func resoudre(partie: Partie, id_ev: String, issue: String, jour: int) -> void:
	var suivi: Dictionary = evenements[id_ev]
	if not str(suivi["issue"]).is_empty():
		return
	suivi["issue"] = issue
	suivi["jour_issue"] = jour
	var contenu_issue: Dictionary = evenement(id_ev)["issues"][issue]
	for fait: String in contenu_issue["faits"]:
		if not faits.has(fait):
			faits.append(fait)
	var effets: Dictionary = contenu_issue["effets"]
	if partie and partie.ville and partie.villes.has(Partie.VILLE_DE_DEPART):
		var stocks := partie.ville.stocks
		stocks["nourriture"] = maxi(0, int(stocks.get("nourriture", 0)) + int(effets.get("nourriture", 0)))
		partie.ville.habitants = maxi(0, partie.ville.habitants + int(effets.get("habitants", 0)))
	if partie and effets.has("po"):
		partie.tresor_pc = maxi(0, partie.tresor_pc + int(effets["po"]) * 100)
	noter(partie, jour, "issue", id_ev, variante(id_ev, "issue", contenu_issue["textes"]), "", {"issue": issue})


# --- Les choix --------------------------------------------------------------------------

## Les choix qui attendent une réponse : [{id, oui, non, echeance, annonce}].
func choix_en_attente() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for id_ev: String in evenements:
		var suivi: Dictionary = evenements[id_ev]
		if suivi.has("echeance") and str(suivi["issue"]).is_empty():
			var e := evenement(id_ev)
			liste.append({"id": id_ev, "oui": remplir(str(e["choix"]["oui"])), "non": remplir(str(e["choix"]["non"])),
				"echeance": int(suivi["echeance"]), "annonce": variante(id_ev, "annonce", e["annonce"])})
	return liste


# --- La force de la finale --------------------------------------------------------------

## La force de la finale si elle avait lieu maintenant (1,0 = la normale).
func force() -> float:
	var regle: Dictionary = contenu["finale"]
	var total := float(regle["force_base"])
	for id_ev: String in evenements:
		var issue := str(evenements[id_ev]["issue"])
		if not issue.is_empty():
			total += float((evenement(id_ev)["issues"][issue]["effets"] as Dictionary).get("force_finale", 0.0))
	return snappedf(clampf(total, float(regle["force_min"]), float(regle["force_max"])), 0.01)


## Cette force en un mot (« Affaiblie », « Redoutable »…).
func mot_de_la_force() -> String:
	for seuil: Array in contenu["finale"]["mots_force"]["seuils"]:
		if force() < float(seuil[0]):
			return str(seuil[1])
	return ""


## Pourquoi cette force, en phrases courtes.
func raisons() -> Array[String]:
	var liste: Array[String] = []
	var textes: Dictionary = contenu["finale"]["raisons"]
	for fait: String in textes:
		if not faits.has(fait):
			continue
		# L'allié sauvé ou mort a déjà sa raison.
		if fait == "allie_ami" and (faits.has("allie_sauve") or faits.has("allie_mort")):
			continue
		liste.append(remplir(str(textes[fait])))
	return liste


# --- Les textes -------------------------------------------------------------------------

func remplir(texte: String) -> String:
	return TexteHistoire.remplir(texte, roles)


## Une des variantes d'un texte, toujours la même pour cette partie.
func variante(id_texte: String, champ: String, liste: Array) -> String:
	return remplir(str(Hasard.flux(seed_partie, DOMAINE, cles([id_texte, champ])).choisir(liste)))


## Ce que dit un PNJ (« allie », « donneur », « garde », « chef ») ce jour-là, ou "" s'il se
## tait : la première ligne dont tous les faits sont vrais.
func replique(pnj: String, jour: int) -> String:
	for ligne: Array in contenu["dialogues"].get(pnj, []):
		if (ligne[0] as Array).all(func(f: String) -> bool: return faits.has(f)):
			return "" if ligne[1] == null else variante("dialogue", "%s:%d" % [pnj, jour], ligne[1])
	return ""


## Écrit au journal de l'histoire et l'annonce sur le bus (« histoire_<genre> »).
func noter(partie: Partie, jour: int, genre: String, id_ev: String, texte: String, cause: String = "", en_plus: Dictionary = {}) -> void:
	var entree := {"jour": jour, "genre": genre, "id": id_ev, "cause": cause, "texte": texte}
	journal.append(entree)
	if partie:
		partie.bus.annoncer(StringName("histoire_" + genre), entree.merged(en_plus))


## Ce que le joueur sait de l'intrigue, pour les écrans. Le méchant n'est nommé qu'une fois
## découvert ; l'état d'une ressource est « obtenue », « dejouee » ou « inconnue ».
## La « jauge » de la finale (JaugeFinale) regarde les héros : elle est vide sans « partie ».
func intrigue(jour: int, partie: Partie = null) -> Dictionary:
	var connu := faits.has(str(config.get("fait_mechant_connu", "chef_connu")))
	var ressources := {}
	for r: String in contenu["plan_du_mechant"]["ressources"]:
		var etat := "inconnue"
		for fait in faits:
			if fait.begins_with(r + "_obtenu"):
				etat = "obtenue"
			elif fait.begins_with(r + "_dejoue"):
				etat = "dejouee"
		ressources[r] = etat
	var annoncee: bool = finale["etat"] != "attente"
	return {
		"titre": remplir(str(contenu["titre"])) if connu else "",
		"mechant": nom_du_mechant() if connu else "",
		"plan": remplir(str(contenu["plan_du_mechant"]["texte"])) if connu else "",
		"ressources": ressources,
		"camp": lieux.get(str(config.get("repaire", "camp"))) if faits.has(str(config.get("fait_repaire_connu", "camp_connu"))) else null,
		"faiblesse_connue": faits.has("faiblesse_connue"),
		"traitre": str(roles.get("TRAITRE_NOM", "")) if faits.has("traitre_pris") or faits.has("traitre_enfui") else "",
		"finale": finale["etat"],
		"jours_avant_la_finale": maxi(0, jour_de_la_finale() - jour) if annoncee else -1,
		"nb_vagues": int(finale.get("nb_vagues", 0)),
		"vagues_restantes": (finale["vagues"] as Array).size(),
		"pertes": finale.get("pertes", {}),
		"force": force() if annoncee else -1.0,
		"mot_force": mot_de_la_force() if annoncee else "",
		"jauge": JaugeFinale.calculer(self, partie),
		"raisons": raisons() if annoncee else ([] as Array[String]),
		"choix": choix_en_attente(),
		"quetes": quetes.filter(func(q: Dictionary) -> bool: return q["statut"] == "en_cours"),
		"journal": journal,
	}


# --- Le monde ---------------------------------------------------------------------------

## Après un combat contre un groupe posé par l'histoire.
func apres_combat(partie: Partie, groupe: Dictionary, issue: String) -> void:
	if est_finie():
		return
	if str(groupe["histoire"]) == FinaleHistoire.ID:
		FinaleHistoire.apres_combat(self, partie, groupe, issue)
	else:
		QuetesHistoire.apres_combat(self, partie, groupe, issue)


## Pose un groupe de l'histoire sur une case ; il ne rôde pas et n'attaque pas de lui-même.
func poser_groupe(partie: Partie, case_axiale: Vector2i, membres: Dictionary, id_ev: String) -> int:
	var population := partie.population()
	var numero := population.ajouter_groupe(partie.monde().zone_de(case_axiale), case_axiale, membres)
	population.groupes[numero]["repaire"] = false
	population.groupes[numero]["histoire"] = id_ev
	return numero


## Le groupe quitte la carte (parti, dispersé ou arrivé).
func retirer_groupe(partie: Partie, numero: int) -> void:
	if partie == null or numero < 0:
		return
	(partie.population().groupes[numero]["membres"] as Dictionary).clear()
	if partie.rencontre_en_attente == numero:
		partie.rencontre_en_attente = -1
		partie.rencontre_par_approche = false


## Le groupe est au contact des héros : le combat prend l'action suivante.
func engager(partie: Partie, numero: int) -> void:
	var c: Vector2i = partie.population().groupes[numero]["case"]
	partie.rencontre_en_attente = numero
	partie.rencontre_par_approche = true
	partie.groupes_vus[numero] = {"case": [c.x, c.y], "jour": partie.horloge.jour}
	partie.bus.annoncer(&"rencontre", {"groupe": numero, "case": [c.x, c.y]})


## La récompense d'une quête selon sa taille, comme les autres quêtes (« quetes.tailles ») :
## XP pour chaque héros, et l'or des points de menace vaincus.
func recompenser(partie: Partie, taille: String, points: int) -> void:
	if partie == null or partie.groupe.is_empty():
		return
	var regle: Dictionary = partie.reglages.valeur("quetes.tailles.%s" % taille, {})
	var or_po := roundi(points * float(regle.get("or_par_point", 0.0)))
	var xp := QueteJ1.xp_de_recompense({"xp_part": float(regle.get("xp", 0.0))}, partie.niveau_du_groupe(), partie.reglages)
	partie.tresor_pc += or_po * 100
	for p in partie.groupe.duplicate():
		partie.donner_xp(p, xp)
	partie.bus.annoncer(&"histoire_recompense", {"or_po": or_po, "xp": xp})


# --- Sauvegarde -------------------------------------------------------------------------

func vers_dict() -> Dictionary:
	var cases := {}
	for nom: String in lieux:
		cases[nom] = [lieux[nom].x, lieux[nom].y]
	return {"id": String(id), "roles": roles.duplicate(), "lieux": cases, "faits": faits.duplicate(),
		"evenements": evenements.duplicate(true), "quetes": quetes.duplicate(true),
		"journal": journal.duplicate(true), "finale": finale.duplicate(true)}


## L'histoire d'une sauvegarde, ou null (partie sans histoire, ou histoire retirée du jeu).
static func depuis_dict(donnees: Dictionary, seed_de_partie: int, reglages: Reglages = null) -> Histoire:
	var id_lu := StringName(str(donnees.get("id", "")))
	if not existe(id_lu):
		return null
	var h := Histoire.new(id_lu, seed_de_partie)
	if reglages:
		h.config = reglages.valeur("histoire.par_histoire.%s" % id_lu, {})
	var d: Dictionary = _nombres_entiers(donnees)
	h.roles = d["roles"]
	for nom: String in d["lieux"]:
		h.lieux[nom] = Vector2i(d["lieux"][nom][0], d["lieux"][nom][1])
	h.faits.assign(d["faits"])
	h.evenements = d["evenements"]
	h.quetes.assign(d["quetes"])
	h.journal.assign(d["journal"])
	h.finale = d["finale"]
	return h


## Le JSON relit tous les nombres en décimaux ; l'état d'une histoire n'a que des entiers.
static func _nombres_entiers(valeur: Variant) -> Variant:
	if valeur is float:
		return int(valeur)
	if valeur is Array:
		return (valeur as Array).map(func(v: Variant) -> Variant: return _nombres_entiers(v))
	if valeur is Dictionary:
		var propre := {}
		for cle: Variant in valeur:
			propre[cle] = _nombres_entiers(valeur[cle])
		return propre
	return valeur
