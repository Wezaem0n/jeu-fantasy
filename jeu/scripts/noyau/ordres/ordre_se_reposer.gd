class_name OrdreSeReposer
extends Ordre
## Se reposer sur place : repos court = 1 action, moyen = 2, long = 4 (règle Validée).
## Mana (Validé) : repos long = tout, moyen = la moitié, court = magie de pacte seulement.
## Les autres effets du repos (PV, charges) viendront avec les fiches de personnage ([03]).

const DUREES: Dictionary = {&"court": 1, &"moyen": 2, &"long": 4}

var duree: StringName = &"court"
## Repos long : nouvelle préparation des sorts ({id du personnage: [ids de sorts]}) ; les
## personnages absents gardent la leur (Grimoire, [03]).
var preparations: Dictionary = {}
## S'harmoniser avec un objet pendant le repos ({id du personnage: uid}) : un par repos,
## 3 au plus (D&D ; R11 de [03]).
var harmonisations: Dictionary = {}


func _init(duree_repos: StringName = &"court", sorts_a_preparer: Dictionary = {}) -> void:
	duree = duree_repos
	preparations = sorts_a_preparer.duplicate(true)


## Ajoute une harmonisation à l'ordre (pour les écrans et les essais).
func avec_harmonisation(id_personnage: String, uid: String) -> OrdreSeReposer:
	harmonisations[id_personnage] = uid
	return self


func charger_parametres(donnees: Dictionary) -> void:
	duree = StringName(str(donnees.get("duree", "court")))
	preparations = {}
	harmonisations = {}
	var harmonies: Dictionary = donnees.get("harmonisations", {})
	for id: Variant in harmonies:
		harmonisations[str(id)] = str(harmonies[id])
	var lues: Dictionary = donnees.get("preparations", {})
	for id: Variant in lues:
		preparations[str(id)] = (lues[id] as Array).map(func(x: Variant) -> String: return str(x))


func type() -> StringName:
	return &"se_reposer"


func parametres() -> Dictionary:
	return {"duree": String(duree)}.merged({"preparations": preparations.duplicate(true)} if not preparations.is_empty() else {}) \
		.merged({"harmonisations": harmonisations.duplicate()} if not harmonisations.is_empty() else {})


func actions() -> int:
	return DUREES.get(duree, 0)


func verifier(partie: Partie) -> String:
	if not DUREES.has(duree):
		return "Repos inconnu : %s." % duree
	if actions() > partie.horloge.actions_restantes():
		return "Il ne reste que %d action(s) aujourd'hui." % partie.horloge.actions_restantes()
	if not preparations.is_empty() and duree != &"long":
		return "On ne prépare ses sorts qu'au repos long."
	for id: Variant in preparations:
		var p := partie.membre(str(id))
		if p == null:
			return "Personnage inconnu : %s." % id
		var raison := Grimoire.raison_preparation(p, preparations[id], partie.reglages)
		if not raison.is_empty():
			return raison
	for id: Variant in harmonisations:
		var p := partie.membre(str(id))
		if p == null:
			return "Personnage inconnu : %s." % id
		var raison := OrdreSeReposer.raison_harmoniser(p, str(harmonisations[id]))
		if not raison.is_empty():
			return raison
	return ""


static func raison_harmoniser(p: Personnage, uid: String) -> String:
	var objet := {}
	for o: Variant in p.sac + p.equipe.values():
		if o is Dictionary and (o as Dictionary).get("uid") == uid:
			objet = o
	if objet.is_empty():
		return "%s n'a pas cet objet." % p.nom
	if not bool(objet.get("harmonisation", false)):
		return "Cet objet ne demande pas d'harmonisation."
	if p.harmonises.has(uid):
		return "Déjà harmonisé."
	if p.harmonises.size() >= Inventaire.MAX_HARMONISES:
		return "%s est déjà harmonisé avec %d objets." % [p.nom, Inventaire.MAX_HARMONISES]
	return ""


func appliquer(partie: Partie) -> void:
	for p in partie.groupe:
		Mana.recuperer(p, duree, partie.catalogue, partie.reglages)
		if preparations.has(p.identifiant):
			p.sorts_prepares.assign((preparations[p.identifiant] as Array).map(func(x: Variant) -> String: return str(x)))
		if harmonisations.has(p.identifiant):
			p.harmonises.append(str(harmonisations[p.identifiant]))
	partie.bus.annoncer(&"repos", {"duree": String(duree), "jour": partie.horloge.jour})
	partie.horloge.terminer_actions(actions())
