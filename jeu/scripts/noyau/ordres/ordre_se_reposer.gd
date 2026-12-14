class_name OrdreSeReposer
extends Ordre
## Se reposer sur place : repos court = 1 action, moyen = 2, long = 4 (règle Validée).
## Effets (Règles du jeu, Validé) : voir Repos (PV, dés de vie, mana, charges).

const DUREES: Dictionary = {&"court": 1, &"moyen": 2, &"long": 4}

var duree: StringName = &"court"
## Repos long : nouvelle préparation des sorts ({id du personnage: [ids de sorts]}) ; les
## personnages absents gardent la leur (Grimoire, [03]).
var preparations: Dictionary = {}
## S'harmoniser avec un objet pendant le repos ({id du personnage: uid}) : un par repos,
## 3 au plus (D&D ; R11 de [03]).
var harmonisations: Dictionary = {}
## Repos court ou moyen : dés de vie à dépenser ({id du personnage: nombre}) ; les
## personnages absents dépensent automatiquement jusqu'à 75 % de leurs PV max.
var des_de_vie: Dictionary = {}


func _init(duree_repos: StringName = &"court", sorts_a_preparer: Dictionary = {}) -> void:
	duree = duree_repos
	preparations = sorts_a_preparer.duplicate(true)


## Ajoute une harmonisation à l'ordre (pour les écrans et les essais).
func avec_harmonisation(id_personnage: String, uid: String) -> OrdreSeReposer:
	harmonisations[id_personnage] = uid
	return self


## Choisit le nombre de dés de vie qu'un personnage dépense (0 = aucun).
func avec_des_de_vie(id_personnage: String, nombre: int) -> OrdreSeReposer:
	des_de_vie[id_personnage] = nombre
	return self


func charger_parametres(donnees: Dictionary) -> void:
	duree = StringName(str(donnees.get("duree", "court")))
	preparations = {}
	harmonisations = {}
	des_de_vie = {}
	var choisis: Dictionary = donnees.get("des_de_vie", {})
	for id: Variant in choisis:
		des_de_vie[str(id)] = int(choisis[id])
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
		.merged({"harmonisations": harmonisations.duplicate()} if not harmonisations.is_empty() else {}) \
		.merged({"des_de_vie": des_de_vie.duplicate()} if not des_de_vie.is_empty() else {})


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
	if not des_de_vie.is_empty() and duree == &"long":
		return "Le repos long rend tous les PV : pas de dés de vie à dépenser."
	for id: Variant in des_de_vie:
		var p := partie.membre(str(id))
		if p == null:
			return "Personnage inconnu : %s." % id
		if int(des_de_vie[id]) < 0 or int(des_de_vie[id]) > Repos.des_de_vie_restants(p):
			return "%s n'a que %d dé(s) de vie." % [p.nom, Repos.des_de_vie_restants(p)]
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


## Le repos se joue action par action (E7 de [01]) : si un groupe s'approche après une
## action, le repos s'arrête et donne la durée déjà faite (1 action = court, 2 ou 3 =
## moyen ; Validé le 10 décembre). Les effets complets passent avant la dernière action,
## pour précéder le crépuscule.
func appliquer(partie: Partie) -> void:
	var total := actions()
	for faites in range(1, total + 1):
		if faites == total:
			_reposer(partie, duree, true)
			partie.horloge.terminer_actions(1)
			return
		partie.horloge.terminer_actions(1)
		if partie.rencontre_par_approche and partie.rencontre_en_attente >= 0:
			var faite := Repos.duree_des_actions_libres(faites)
			_reposer(partie, faite, false)
			partie.bus.annoncer(&"repos_interrompu", {"duree_prevue": String(duree), "duree_faite": String(faite),
				"actions": faites, "groupe": partie.rencontre_en_attente})
			return


func _reposer(partie: Partie, duree_faite: StringName, complet: bool) -> void:
	var effets := {}
	for p in partie.groupe:
		var flux := Hasard.flux(partie.hasard.seed_partie, Repos.DOMAINE, [partie.horloge.jour, partie.horloge.action_en_cours(), p.identifiant])
		effets[p.identifiant] = Repos.appliquer(p, duree_faite, flux, partie.catalogue, partie.reglages,
			int(des_de_vie.get(p.identifiant, -1)) if duree_faite != &"long" else -1)
		if complet and preparations.has(p.identifiant):
			p.sorts_prepares.assign((preparations[p.identifiant] as Array).map(func(x: Variant) -> String: return str(x)))
		if complet and harmonisations.has(p.identifiant):
			p.harmonises.append(str(harmonisations[p.identifiant]))
	partie.bus.annoncer(&"repos", {"duree": String(duree_faite), "jour": partie.horloge.jour, "effets": effets})
	# Veillée : un repos long complet rapproche le groupe (+1, 1 fois par jour, [03]).
	if complet and duree_faite == &"long":
		partie.evenement_affinite("veillee", partie.groupe)
