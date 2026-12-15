class_name DonsPalier
extends RefCounted
## Les dons de palier (fil [03], 9 décembre, Proposé (provisoire)) : aux niveaux 10, 20… 100, le
## personnage choisit 1 don dans la liste de son palier. Chaque don donne +1 à une
## caractéristique (plafond 20 ; 22 pour celle de « Nom immortel ») et un petit effet.
## Un don pris ne se reprend pas. Les données : donnees/reglages/dons_palier.json.
##
## Effets déjà joués (« effet_code ») : Endurci (+1 PV max par rang), Vif et Tacticien
## (initiative), Œil exercé (Perception passive), Pas léger (+1 case), Concentration de
## maître, Insaisissable, Résolution (maîtrise d'une sauvegarde). Les autres sont notés
## sur le personnage en attendant leur système (réputation, moral, pièges…).

const CHEMIN := "res://donnees/reglages/dons_palier.json"

static var _donnees: Dictionary = {}


static func donnees() -> Dictionary:
	if _donnees.is_empty():
		var lu: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHEMIN))
		if lu is Dictionary:
			_donnees = lu
		else:
			push_error("Dons de palier illisibles : %s" % CHEMIN)
	return _donnees


## Le palier (dictionnaire) du niveau 10, 20…, ou {}.
static func palier(niveau_palier: int) -> Dictionary:
	for p: Dictionary in donnees().get("paliers", []):
		if int(p["niveau"]) == niveau_palier:
			return p
	return {}


## Le don et le niveau de son palier : {don, niveau}, ou {} s'il n'existe pas.
static func don(id: String) -> Dictionary:
	for p: Dictionary in donnees().get("paliers", []):
		for d: Dictionary in p["dons"]:
			if d["id"] == id:
				return {"don": d, "niveau": int(p["niveau"])}
	return {}


## Les niveaux de palier atteints dont le don n'est pas encore choisi, du plus bas au plus haut.
## Drapeau options.prog.gains_etapes ([03] point 10) : l'option C retire les dons de palier.
static func paliers_a_choisir(p: Personnage, reglages: Reglages = null) -> Array[int]:
	if reglages and not OptionsV1.dons_de_palier(reglages):
		return []
	var faits := {}
	for pris: Dictionary in p.dons:
		faits[int(pris.get("palier", 0))] = true
	var restants: Array[int] = []
	for pal: Dictionary in donnees().get("paliers", []):
		var n := int(pal["niveau"])
		if n <= p.niveau and not faits.has(n):
			restants.append(n)
	return restants


## Les caractéristiques que le don peut monter pour ce personnage.
static func caracteristiques_possibles(p: Personnage, d: Dictionary, catalogue: Catalogue) -> Array[String]:
	var liste: Array[String] = []
	for c: Variant in d.get("caracteristiques", []):
		if str(c) == "incantation":
			var classe := catalogue.fiche(p.classe) if catalogue and catalogue.a(p.classe) else null
			liste.append(str((classe.valeur("incantation", {}) as Dictionary).get("carac", "intelligence")) if classe else "intelligence")
		else:
			liste.append(str(c))
	return liste


static func plafond(p: Personnage, caracteristique: String) -> int:
	for pris: Dictionary in p.dons:
		if pris.get("id") == "nom-immortel" and pris.get("caracteristique") == caracteristique:
			return int(donnees().get("plafond_nom_immortel", 22))
	return int(donnees().get("plafond", 20))


## "" si p peut prendre ce don avec cette caractéristique (et cette option), sinon la raison.
static func raison_choisir(p: Personnage, id: String, caracteristique: String, option: String, catalogue: Catalogue) -> String:
	var trouve := don(id)
	if trouve.is_empty():
		return "Don inconnu : %s." % id
	var d: Dictionary = trouve["don"]
	var niveau_palier := int(trouve["niveau"])
	if p.niveau < niveau_palier:
		return "%s s'obtient au niveau %d." % [d["nom"], niveau_palier]
	if not paliers_a_choisir(p).has(niveau_palier):
		return "Le don du niveau %d est déjà choisi." % niveau_palier
	if p.a_le_don(id):
		return "Don déjà pris."
	if not caracteristiques_possibles(p, d, catalogue).has(caracteristique):
		return "%s monte : %s." % [d["nom"], d["caracteristique"]]
	var limite := int(donnees().get("plafond_nom_immortel", 22)) if id == "nom-immortel" else plafond(p, caracteristique)
	if int(p.caracteristiques.get(caracteristique, 10)) >= limite:
		return "Cette caractéristique est déjà à %d." % limite
	if d.has("option") and option.is_empty():
		return "Ce don demande un choix (%s)." % d["option"]
	if d.get("option") == "sauvegarde" and not Personnage.CARACTERISTIQUES.has(option):
		return "Sauvegarde inconnue : %s." % option
	return ""


## Prend le don : +1 à la caractéristique, et les PV suivent (Constitution, Endurci).
static func choisir(p: Personnage, id: String, caracteristique: String, option: String, seed_partie: int, catalogue: Catalogue) -> void:
	var trouve := don(id)
	var pv_sans_bonus := Progression.pv_max_au_niveau(p, 0, p.niveau, seed_partie, catalogue)
	var pv_niveau_1 := p.pv_max - pv_sans_bonus
	var ancien_mod := p.modificateur("constitution")
	p.dons.append({"id": id, "palier": int(trouve["niveau"]), "caracteristique": caracteristique}
		.merged({"option": option} if not option.is_empty() else {}))
	p.caracteristiques[caracteristique] = int(p.caracteristiques.get(caracteristique, 10)) + 1
	# Le niveau 1 compte la Constitution une fois ; chaque rang la recompte dans son tirage.
	pv_niveau_1 += p.modificateur("constitution") - ancien_mod
	var nouveau_max := Progression.pv_max_au_niveau(p, pv_niveau_1, p.niveau, seed_partie, catalogue)
	if p.pv > 0:
		p.pv += nouveau_max - p.pv_max
	p.pv_max = nouveau_max


## Les ids des dons de p qui ont cet effet joué (« effet_code »).
static func avec_effet(p: Personnage, effet: String) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for pris: Dictionary in p.dons:
		var trouve := don(str(pris.get("id", "")))
		if not trouve.is_empty() and (trouve["don"] as Dictionary).get("effet_code") == effet:
			liste.append(pris)
	return liste
