class_name ModelePartie
extends RefCounted
## Ce que montre l'écran de partie (B1), sans fenêtre : la partie en cours, ce que le
## joueur peut faire là où il est, et le journal de ce qui arrive. L'écran ne fait
## qu'afficher ce modèle et lui transmettre les clics ; chaque clic devient un ordre
## donné à Partie.executer(), jamais une modification directe de la partie.
##
## Les actions sont rangées par sections : [{titre, actions: [{texte, ordre | ecran, raison}]}].
## « ordre » est un Ordre à donner ; « ecran » le nom d'un écran à ouvrir (combat,
## inventaire, repos_long, dons, bilan). « raison » non vide : l'action est montrée grisée.

signal modifie

const LIGNES_DE_JOURNAL: int = 60
## Le fichier qui retient la dernière partie jouée, pour « Continuer ».
const CHEMIN_DERNIERE: String = "user://parties/derniere.txt"

var partie: Partie
var catalogue: Catalogue
## Le chemin de la sauvegarde continue ("" : pas de sauvegarde, parties d'essai).
var chemin_sauvegarde: String = ""
## Ce qui vient d'arriver, du plus ancien au plus récent.
var journal: Array[String] = []
## Les écrans de l'histoire à montrer, dans l'ordre : {genre, id…} (EcranHistoire).
var histoire_a_montrer: Array[Dictionary] = []
## Les nouvelles à annoncer sur une feuille, dans l'ordre : {titre, icone, textes: [String],
## cible: case à montrer ou null, humeur} (quête avancée ou finie, mort, combat calculé).
var nouvelles: Array[Dictionary] = []
## Les morts et la prime annoncés pendant l'ordre en cours.
var _morts_du_jour: Array[Dictionary] = []
var _gains_de_quete: Dictionary = {}
## Le dernier trajet calculé, avec ce dont il dépend (la souris redemande souvent le même).
var _dernier_trajet: Array = []
## Le dernier refus (raison d'un ordre refusé), effacé au clic suivant.
var message: String = ""


static func depuis_partie(partie_en_cours: Partie, chemin: String = "") -> ModelePartie:
	var m := ModelePartie.new()
	m.partie = partie_en_cours
	m.catalogue = partie_en_cours.catalogue
	m.chemin_sauvegarde = chemin
	if not chemin.is_empty():
		if partie_en_cours.sauvegarde_continue == null:
			SauvegardeContinue.brancher(partie_en_cours, chemin)
		(partie_en_cours.sauvegarde_continue as SauvegardeContinue).sauvegarder_maintenant()
		ModelePartie.retenir_derniere(chemin)
	partie_en_cours.bus.evenement.connect(m._sur_evenement)
	m.journal.append("Jour %d. %s" % [partie_en_cours.horloge.jour, m.lieu_ici_texte()])
	return m


## Une nouvelle partie, sauvegardée en continu à l'endroit de sa seed.
static func nouvelle(partie_lancee: Partie) -> ModelePartie:
	return depuis_partie(partie_lancee, Sauvegarde.chemin_pour(partie_lancee))


## Recharge une partie sauvegardée, ou null.
static func charger(chemin: String, catalogue_du_jeu: Catalogue) -> ModelePartie:
	var lue := Sauvegarde.lire(chemin, catalogue_du_jeu)
	if lue == null:
		return null
	return depuis_partie(lue, chemin)


static func retenir_derniere(chemin: String) -> void:
	DirAccess.make_dir_recursive_absolute(CHEMIN_DERNIERE.get_base_dir())
	var f := FileAccess.open(CHEMIN_DERNIERE, FileAccess.WRITE)
	if f:
		f.store_string(chemin)


## Le chemin de la dernière partie jouée si elle existe encore, sinon "".
static func derniere_partie() -> String:
	if not FileAccess.file_exists(CHEMIN_DERNIERE):
		return ""
	var chemin := FileAccess.get_file_as_string(CHEMIN_DERNIERE).strip_edges()
	return chemin if Sauvegarde.existe(chemin) else ""


# --- Donner des ordres ---------------------------------------------------------------

## Donne un ordre à la partie ; "" ou la raison du refus (gardée dans « message »).
func donner(ordre: Ordre) -> String:
	var quetes_avant := {}
	for q in partie.quetes:
		quetes_avant[str(q["id"])] = str(q["statut"])
	_gains_de_quete = {}
	_morts_du_jour = []
	message = partie.executer(ordre)
	if message.is_empty():
		_noter_les_nouvelles(ordre, quetes_avant)
	modifie.emit()
	return message


## Ce que cet ordre a changé d'important et que le joueur doit voir, pas seulement le journal.
func _noter_les_nouvelles(ordre: Ordre, quetes_avant: Dictionary) -> void:
	var combat := ordre as OrdreCombattre
	# Un combat joué sur le plan a déjà montré sa fin.
	if combat and not combat.joue:
		nouvelles.append(_nouvelle_du_combat(combat))
	elif combat == null:
		for d in _morts_du_jour:
			nouvelles.append({"titre": "%s est mort" % _nom_de(d.get("identifiant")), "icone": "onglet_groupe", "humeur": "inquiet",
				"textes": [str(d.get("cause", "")) + ".", apres_une_mort()], "cible": null})
	for q in partie.quetes:
		var statut := str(q["statut"])
		if quetes_avant.get(str(q["id"]), "") != statut:
			var n := _nouvelle_de_la_quete(q, statut)
			if not n.is_empty():
				nouvelles.append(n)


func _nouvelle_de_la_quete(q: Dictionary, statut: String) -> Dictionary:
	var donneur := str(q["lieu_donneur"]) if q.has("lieu_donneur") else "ta ville"
	var n := {"icone": "onglet_journal", "humeur": "accueillant", "cible": null}
	match statut:
		"acceptee":
			n["titre"] = "Quête acceptée"
			n["textes"] = ["« %s »" % str(q["titre"]), "À faire avant le jour %d. Prime : %d po." % [int(q["echeance"]), int(q["or_po"])],
				"L'objectif reste affiché en haut à gauche de la carte."]
			if partie.lieux_trouves.has(str(q["site"]["id"])):
				n["cible"] = QueteJ1.case_du_site(q)
		"objectif_rempli":
			n["titre"] = "Objectif accompli !"
			n["humeur"] = "hilare"
			n["textes"] = ["« %s » : tu as fait le plus dur." % str(q["titre"]),
				"Il reste une étape : retourne %s et choisis « rendre la quête » pour toucher tes %d po." % [
					"voir le donneur (%s)" % donneur if q.has("lieu_donneur") else "en ville, chez le marchand", int(q["or_po"])]]
			if not q.has("lieu_donneur") and partie.ville:
				n["cible"] = partie.ville.case_ville
		"reussie":
			n["titre"] = "Quête terminée !"
			n["humeur"] = "hilare"
			n["textes"] = ["« %s » est finie." % str(q["titre"]),
				"Tu gagnes %d po et %d XP." % [int(_gains_de_quete.get("or_po", q["or_po"])), int(_gains_de_quete.get("xp", 0))]]
		"echouee":
			n["titre"] = "Quête échouée"
			n["humeur"] = "inquiet"
			n["textes"] = ["« %s » est perdue : pas de prime cette fois." % str(q["titre"])]
		_:
			return {}
	return n


## La fin d'un combat laissé à l'ordinateur : l'issue, l'XP, les tombés et les morts.
func _nouvelle_du_combat(combat: OrdreCombattre) -> Dictionary:
	var issue := str(combat.bilan.get("issue", ""))
	var textes: Array[String] = ["%d XP pour le groupe." % combat.xp_du_combat]
	for d in _morts_du_jour:
		textes.append("%s est mort (%s)." % [_nom_de(d.get("identifiant")), str(d.get("cause", ""))])
	if not _morts_du_jour.is_empty():
		textes.append(apres_une_mort())
	for p in partie.groupe:
		if p.pv <= 0:
			textes.append("%s est à terre, à 0 PV : il survit, mais il doit se reposer." % p.nom)
	if issue == "defaite" and not partie.groupe.is_empty():
		textes.append("La défaite épuise les survivants d'un niveau.")
	return {"titre": EcranCombat.ISSUES.get(issue, issue), "icone": "action_combat", "cible": null, "textes": textes,
		"humeur": "inquiet" if issue == "defaite" or not _morts_du_jour.is_empty() else "accueillant"}


## Ce qu'on peut encore faire pour un mort, en une phrase (règle de la mort, Validé le 15 déc.).
func apres_une_mort() -> String:
	if Religions.esprit_libre(partie):
		return "Ton groupe n'a pas de religion : cette mort est définitive."
	if partie.groupe.all(func(p: Personnage) -> bool: return p.mort):
		return "C'était le dernier héros : l'aventure s'arrête là."
	return "Un temple peut le ramener contre de l'or. Le prix grimpe après %d jours." \
		% int(partie.reglages.valeur("resurrection.delai_rappel_a_la_vie_jours", 10))


## Marche vers une case (coordonnées axiales) : le groupe avance d'une action le long du
## chemin le moins cher ; il faut recliquer pour continuer.
func marcher_vers(cible: Vector2i) -> String:
	if cible == partie.position:
		return ""
	var chemin := OrdreMarcher.chemin_vers(partie, cible)
	if chemin.is_empty():
		message = "On ne peut pas aller là à pied."
		modifie.emit()
		return message
	return donner(OrdreMarcher.new(chemin))


## Le trajet jusqu'à une case : {chemin: cases, actions: nombre d'actions pour arriver}, ou {}.
func trajet_vers(cible: Vector2i) -> Dictionary:
	var cle := [cible, partie.position, partie.points_de_marche, partie.horloge.jour]
	if _dernier_trajet.is_empty() or _dernier_trajet[0] != cle:
		_dernier_trajet = [cle, _calculer_le_trajet(cible)]
	return _dernier_trajet[1]


func _calculer_le_trajet(cible: Vector2i) -> Dictionary:
	var chemin := OrdreMarcher.chemin_vers(partie, cible)
	if chemin.is_empty():
		return {}
	var par_action := maxi(1, OrdreMarcher.points_par_action(partie))
	var actions := 1
	var reste := OrdreMarcher.budget_de_l_action(partie)
	for c in chemin:
		var cout := partie.monde().cout(c)
		# Ce qui reste d'une action passe à la suivante.
		while reste < cout:
			reste += par_action
			actions += 1
		reste -= cout
	return {"chemin": chemin, "actions": actions}


func finir_journee() -> String:
	return donner(OrdreFinirJournee.new())


## Les cases atteignables pendant la prochaine action (surbrillance de la carte).
func atteignables() -> Dictionary:
	if partie.horloge.actions_restantes() < 1 or combat_a_jouer() != null or partie.est_terminee():
		return {}
	return OrdreMarcher.cases_atteignables(partie, OrdreMarcher.budget_de_l_action(partie))


## Le combat à jouer maintenant (rencontre en attente), ou null.
func combat_a_jouer() -> OrdreCombattre:
	if partie.rencontre_en_attente < 0 or partie.est_terminee():
		return null
	return OrdreCombattre.contre_groupe(partie.rencontre_en_attente)


## Le combat que le joueur peut engager sur sa case (salle d'un site trouvé, groupe
## visible), ou null.
func combat_possible_ici() -> OrdreCombattre:
	if partie.lancement == null or partie.est_terminee():
		return null
	for g in OrdreMarcher.groupes_visibles_sur(partie, partie.position):
		var ordre := OrdreCombattre.contre_groupe(int(g["id"]))
		if ordre.verifier(partie).is_empty():
			return ordre
	return null


## Rend le combat joué à l'écran de combat à la partie.
func combat_termine(ordre: OrdreCombattre) -> String:
	return donner(ordre)


# --- Ce qu'on voit ---------------------------------------------------------------------

func lieu_ici() -> Dictionary:
	return ServicesDesLieux.lieu_ici(partie)


func lieu_ici_texte() -> String:
	if partie.en_ville():
		return "Le groupe est dans sa ville."
	var lieu := lieu_ici()
	if not lieu.is_empty():
		return "Le groupe est à %s." % str(lieu.get("nom", "un lieu"))
	for q in partie.quetes:
		if QueteJ1.case_du_site(q) == partie.position and partie.lieux_trouves.has(str(q["site"]["id"])):
			return "Le groupe est devant %s." % str(q["site"].get("nom", "le site"))
	var site := LieuxAExplorer.site_trouve_ici(partie)
	if not site.is_empty():
		return "Le groupe est devant : %s." % LieuxAExplorer.infobulle(partie, site)
	return "Le groupe est en pleine nature."


## La ligne du haut : jour, moment, actions, marche, trésor.
func ligne_d_etat() -> String:
	var h := partie.horloge
	var moments := ["matin", "midi", "après-midi", "soir"]
	var moment: String = moments[mini(h.actions_jouees, moments.size() - 1)] if h.actions_restantes() > 0 else "nuit"
	return "Jour %d (%s)  ·  Actions : %d / %d  ·  Marche en réserve : %d  ·  Trésor : %s  ·  Camp : %s" % [
		h.jour, moment, h.actions_restantes(), Horloge.ACTIONS_PAR_JOUR, partie.points_de_marche,
		Marchand.en_pieces(partie.tresor_pc), "avec feu" if partie.camp == &"feu" else "caché"]


## Une ligne par membre du groupe : nom, classe, niveau, PV, état.
func lignes_du_groupe() -> Array[String]:
	var lignes: Array[String] = []
	for p in partie.groupe:
		var etat := ""
		if p.mort:
			etat = " (mort)"
		elif p.pv <= 0:
			etat = " (à terre)"
		elif p.epuisement > 0:
			etat = " (épuisement %d)" % p.epuisement
		var classe := catalogue.fiche(p.classe).nom if catalogue and catalogue.a(p.classe) else String(p.classe)
		lignes.append("%s, %s niv. %d : %d / %d PV%s" % [p.nom, classe, p.niveau, p.pv, p.pv_max, etat])
	return lignes


## Ce qu'on sait d'une case (survol de la carte).
func description_case(c: Vector2i) -> String:
	var monde := partie.monde()
	if not monde.contient(c):
		return ""
	if not partie.cases_connues.has(c):
		return "Case inconnue  ·  à %d cases" % CarteMonde.distance(c, partie.position)
	var infos: Dictionary = monde.cases[c]
	var biome := catalogue.fiche(infos["biome"]).nom if catalogue.a(infos["biome"]) else str(infos["biome"])
	var texte := "%s, %s  ·  coût %d  ·  à %d cases" % [biome, str(infos.get("type", "")), monde.cout(c),
		CarteMonde.distance(c, partie.position)]
	if not OrdreMarcher.case_franchissable(partie, c):
		texte += "  ·  infranchissable"
	for lieu: Dictionary in monde.etablissements.lieux:
		if lieu["case"] == c:
			texte += "  ·  %s%s" % [str(lieu["nom"]), " (hostile)" if lieu["hostile"] else ""]
	if partie.ville and c == partie.ville.case_ville:
		texte += "  ·  votre ville"
	var site := LieuxAExplorer.site_sur(partie, c) if LieuxAExplorer.actif(partie) else {}
	if not site.is_empty() and LieuxAExplorer.trouve(partie, site):
		texte += "  ·  " + LieuxAExplorer.infobulle(partie, site)
	for g in groupes_visibles():
		if g["case"] == c:
			texte += "  ·  " + nom_du_groupe(g)
	return texte


## Les groupes de monstres que le groupe voit en ce moment.
func groupes_visibles() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	if partie.lancement == null:
		return liste
	var visibles := {}
	for c in Vision.cases_visibles(partie):
		visibles[c] = true
	for g in partie.population().groupes:
		# La case d'abord : presque tous les groupes de la carte sont hors de vue.
		if visibles.has(g["case"]) and Population.effectif(g) > 0 and not Vision.groupe_cache(partie, g):
			liste.append(g)
	return liste


func nom_du_groupe(g: Dictionary) -> String:
	var morceaux: Array[String] = []
	var ids: Array = g["membres"].keys()
	ids.sort()
	for id: StringName in ids:
		var fiche := Population.fiche_de_combat(id, catalogue)
		var nom := catalogue.fiche(fiche).nom if catalogue.a(fiche) else String(fiche)
		morceaux.append("%d %s" % [int(g["membres"][id]), nom])
	return ", ".join(morceaux)


## Les cases des sites trouvés (pour la carte).
func sites_trouves() -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for q in partie.quetes:
		if partie.lieux_trouves.has(str(q["site"]["id"])):
			liste.append(QueteJ1.case_du_site(q))
	liste.append_array(LieuxAExplorer.cases_trouvees(partie))
	return liste


## Le bandeau du haut : jour, moment, actions restantes, or, vivres portées, camp.
func etat_du_jour() -> Dictionary:
	var h := partie.horloge
	var moments := ["matin", "midi", "après-midi", "soir"]
	var moment: String = moments[mini(h.actions_jouees, moments.size() - 1)] if h.actions_restantes() > 0 else "nuit"
	return {"jour": h.jour, "moment": moment, "actions": h.actions_restantes(), "actions_max": Horloge.ACTIONS_PAR_JOUR,
		"or": Marchand.en_pieces(partie.tresor_pc), "vivres": Vivres.rations(partie.groupe), "camp": partie.camp,
		"marche": partie.points_de_marche}


## Ce qu'on sait d'une case, pour l'info-bulle près de la souris :
## {titre, lignes: [[intitulé, valeur, mauvais?]], note}. {} hors de la carte.
func infos_case(c: Vector2i) -> Dictionary:
	var monde := partie.monde()
	if not monde.contient(c):
		return {}
	var distance := CarteMonde.distance(c, partie.position)
	if not partie.cases_connues.has(c):
		return {"titre": "Case inconnue", "lignes": [["Distance", _cases(distance), false]],
			"note": "Personne ne sait ce qu'il y a là."}
	var infos: Dictionary = monde.cases[c]
	var titre := catalogue.fiche(infos["biome"]).nom if catalogue.a(infos["biome"]) else str(infos["biome"])
	var lignes: Array = []
	var note := ""
	for lieu: Dictionary in monde.etablissements.lieux:
		if lieu["case"] == c:
			titre = str(lieu["nom"])
			if lieu["hostile"]:
				lignes.append(["Habitants", "hostiles", true])
	if partie.ville and c == partie.ville.case_ville:
		titre = "Ta ville"
	for q in partie.quetes:
		if QueteJ1.case_du_site(q) == c and partie.lieux_trouves.has(str(q["site"]["id"])):
			titre = _majuscule(str(q["site"].get("nom", titre)))
	var atteignables := atteignables()
	if c == partie.position:
		note = "Le groupe est ici."
	elif not OrdreMarcher.case_franchissable(partie, c):
		note = "On ne peut pas y aller."
	elif atteignables.has(c):
		var pas := OrdreMarcher.chemin_dans(atteignables, c).size()
		note = "Le groupe y va en une action." if pas <= 1 else "Le groupe y va en une action (%d cases)." % pas
		lignes.append(["Coût", "1 action", false])
	else:
		var trajet := trajet_vers(c)
		if trajet.is_empty():
			note = "Aucun chemin connu ne mène là."
		else:
			var n := int(trajet["actions"])
			var restantes := partie.horloge.actions_restantes()
			note = "Clique : le groupe y va tout seul." if n <= restantes \
				else "Trop loin pour aujourd'hui : clique, le groupe avance jusqu'au soir."
			lignes.append(["Coût", "environ %d actions" % n if n > 1 else "1 action", n > restantes])
	lignes.append(["Distance", _cases(distance), false])
	for g in groupes_visibles():
		if g["case"] == c:
			lignes.append(["Monstres", nom_du_groupe(g), true])
	return {"titre": titre, "lignes": lignes, "note": note}


static func _cases(n: int) -> String:
	return "ici" if n == 0 else "1 case" if n == 1 else "%d cases" % n


## Les actions de tous les jours, en haut à droite de la carte :
## [{texte, detail, icone, ordre ou ecran, raison}].
func actions_rapides() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	var ici := combat_possible_ici()
	var site := LieuxAExplorer.site_trouve_ici(partie)
	if not site.is_empty() and LieuxAExplorer.raison_d_entrer(partie, site).is_empty():
		liste.append(_rapide(_action("Entrer : " + LieuxAExplorer.nom(partie, site), OrdreEntrerLieu.new(str(site["id"]))),
			"Sans action ; gare aux pièges", "action_combat"))
	if ici:
		var g := _groupe(ici.groupe)
		var salle := salle_du_lieu(g)
		if not salle.is_empty():
			liste.append(_rapide({"texte": "Explorer : salle %d sur %d" % [int(salle["numero"]), int(salle["total"])], "ecran": "attaquer", "raison": ""},
				"%s, 1 action" % nom_du_groupe(g), "action_combat"))
		else:
			liste.append(_rapide({"texte": "Attaquer", "ecran": "attaquer", "raison": ""},
				nom_du_groupe(g) if not g.is_empty() else "des monstres", "action_combat"))
	var parler := ModeleHistoire.a_parler(partie)
	if not parler.is_empty():
		liste.append(_rapide({"texte": "Parler", "ecran": "histoire_parler", "raison": ""},
			str(QuetesHistoire.de(partie.histoire, str(parler["quete"]))["titre"]) + ", sans action", "action_echanger"))
	var choix := ModeleHistoire.choix(partie)
	if not choix.is_empty():
		liste.append(_rapide({"texte": "Répondre", "ecran": "histoire_choix", "raison": ""},
			"%s, avant le jour %d" % [str(choix[0]["titre"]), int(choix[0]["echeance"])], "action_don"))
	var a_convaincre := TableauQuetes.a_convaincre_ici(partie)
	if not a_convaincre.is_empty():
		var id_q := str(a_convaincre["id"])
		liste.append(_rapide(_action("Convaincre", OrdreConvaincre.new(id_q)),
			"%d %% de chances, sans action" % OrdreConvaincre.chance(partie, a_convaincre), "action_echanger"))
		liste.append(_rapide(_action("Payer pour qu'ils partent", OrdreConvaincre.new(id_q, true)),
			"%d po, sans action" % int(a_convaincre["payer_po"]), "action_echanger"))
	if not partie.raid.is_empty() and not bool(partie.raid.get("en_ville", false)):
		var tribut := _action("Payer le tribut : %d po" % Raids.tribut_po(partie), OrdrePayerTribut.new())
		liste.append(_rapide(tribut, "Le raid de %s (%d points) repart" % [str(partie.raid["source"]), int(partie.raid["points"])], "action_echanger"))
	liste.append(_rapide(_action("Explorer ici", OrdreExplorer.new()), "1 action, cherche des lieux", "action_explorer"))
	liste.append(_rapide(_action("Repos court", OrdreSeReposer.new(&"court")), "1 action, soigne un peu", "action_repos_court"))
	liste.append(_rapide(_ecran("Repos long", "repos_long"), "La journée entière, rend tout", "action_repos_long"))
	var cache := partie.camp != &"feu"
	liste.append(_rapide(_action("Camp de nuit : " + ("caché" if cache else "avec feu"),
		OrdreChoisirCamp.new(&"feu" if cache else &"cache")),
		"Les monstres doivent le trouver" if cache else "Vu de loin, mais il éclaire", "action_camp"))
	return liste


## {numero, total} de la salle d'un lieu à explorer pour ce groupe, ou {}.
func salle_du_lieu(g: Dictionary) -> Dictionary:
	if g.is_empty() or not LieuxAExplorer.actif(partie) or not LieuxAExplorer.est_du_lieu(g):
		return {}
	var site := LieuxAExplorer.site_du_groupe(partie, g)
	return {} if site.is_empty() else LieuxAExplorer.numero_de_salle(partie, site)


func _rapide(action: Dictionary, detail: String, icone: String) -> Dictionary:
	action["detail"] = detail
	action["icone"] = icone
	return action


## L'action « Finir la journée ».
func action_finir_journee() -> Dictionary:
	return _action("Finir la journée", OrdreFinirJournee.new())


## Les deux façons d'attaquer le groupe de monstres d'ici (sur le plan, ou calculé).
func section_attaquer() -> Dictionary:
	var ici := combat_possible_ici()
	if ici == null:
		return {"id": "attaquer", "titre": "Attaquer", "actions": []}
	var g := _groupe(ici.groupe)
	var salle := salle_du_lieu(g)
	var titre := "Attaquer : " + (nom_du_groupe(g) if not g.is_empty() else "des monstres")
	if not salle.is_empty():
		titre = "Salle %d sur %d : %s" % [int(salle["numero"]), int(salle["total"]), nom_du_groupe(g)]
	return {"id": "attaquer", "titre": titre,
		"actions": [{"texte": "Combattre sur le plan", "ecran": "combat_ici", "raison": ""},
			_action("Laisser l'IA résoudre le combat", ici)]}


## La quête à suivre : {titre, etape, echeance, recompense, cible (case à montrer ou null)}, ou {}.
func quete_en_cours() -> Dictionary:
	var choisie := {}
	for statut in ["objectif_rempli", "acceptee", "offerte"]:
		for q in partie.quetes:
			if str(q["statut"]) == statut:
				choisie = q
				break
		if not choisie.is_empty():
			break
	if choisie.is_empty():
		return ModeleHistoire.quete_en_cours(partie)
	var q := choisie
	var site := _majuscule(str(q["site"].get("nom", "le site")))
	var donneur := str(q["lieu_donneur"]) if q.has("lieu_donneur") else "ta ville"
	var resultat := {"titre": str(q["titre"]), "recompense": "%d po" % int(q["or_po"]), "cible": null}
	match str(q["statut"]):
		"offerte":
			resultat["etape"] = "Parle au donneur (%s) pour l'accepter." % donneur
			resultat["echeance"] = "À accepter avant le jour %d." % int(q["accepter_avant"])
		"acceptee":
			var trouve := partie.lieux_trouves.has(str(q["site"]["id"]))
			resultat["etape"] = "%s : à %s d'ici." % [site, _cases(CarteMonde.distance(QueteJ1.case_du_site(q), partie.position))] \
				if trouve else "Trouve %s, à %d cases de %s : explore les cases." % [site.to_lower(), int(q["site"].get("distance", 0)), donneur]
			resultat["echeance"] = "Avant le jour %d." % int(q["echeance"])
			if trouve:
				resultat["cible"] = QueteJ1.case_du_site(q)
		"objectif_rempli":
			resultat["etape"] = "C'est fait : retourne voir le donneur (%s) pour la prime." % donneur
			resultat["echeance"] = ""
			if not q.has("lieu_donneur") and partie.ville:
				resultat["cible"] = partie.ville.case_ville
	return resultat


## Où en est le joueur dans les premiers pas en ville (0 : voir le marchand, 1 : recruter,
## 2 : partir), et ce qui est déjà fait.
func premiers_pas() -> Dictionary:
	var quete_prise := partie.quetes.any(func(q: Dictionary) -> bool: return str(q["statut"]) != "offerte")
	var recrue := partie.groupe.size() > 1
	return {"faits": [quete_prise, recrue, false], "etape": 0 if not quete_prise else 1 if not recrue else 2}


# --- Ce qu'on peut faire ici ------------------------------------------------------------

func _action(texte: String, ordre: Ordre) -> Dictionary:
	var raison := ""
	if partie.chef_a_choisir and not ordre.possible_pendant_la_succession():
		raison = "Choisis d'abord qui prend la tête."
	else:
		raison = ordre.verifier(partie)
	return {"texte": texte, "ordre": ordre, "raison": raison}


func _ecran(texte: String, ecran: String, raison: String = "") -> Dictionary:
	return {"texte": texte, "ecran": ecran, "raison": raison}


## Les sections d'actions possibles là où est le groupe : {id, titre, actions}. L'« id »
## (journee, marchand, vendre, gouverner, auberge, lieu, quetes, nomade, rencontre, chef,
## fin) dit à l'écran où ranger la section (lieu de la ville, dialogue…).
func sections() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	if partie.est_terminee():
		liste.append({"id": "fin", "titre": "Fin de la partie", "actions": [_ecran("Voir le bilan", "bilan")]})
		return liste
	if partie.chef_a_choisir:
		var chefs: Array = []
		for p in partie.groupe:
			if not p.mort:
				chefs.append(_action("%s prend la tête" % p.nom, OrdreChoisirChef.new(p.identifiant)))
		liste.append({"id": "chef", "titre": "Le héros principal est mort", "actions": chefs})
		return liste
	if not partie.heritage_a_choisir.is_empty():
		liste.append(section_heritage())
		return liste
	var combat := combat_a_jouer()
	if combat:
		var g := _groupe(partie.rencontre_en_attente)
		liste.append({"id": "rencontre", "titre": "Rencontre : " + (nom_du_groupe(g) if not g.is_empty() else "des monstres"),
			"actions": [_ecran("Combattre sur le plan", "combat"),
				_action("Laisser l'IA résoudre le combat", combat)]})
		return liste
	var journee: Array = [_action("Finir la journée", OrdreFinirJournee.new()),
		_action("Explorer la case (1 action)", OrdreExplorer.new()),
		_action("Repos court (1 action)", OrdreSeReposer.new(&"court")),
		_ecran("Repos long…", "repos_long"),
		_ecran("Inventaire…", "inventaire"),
		_action("Camp caché" if partie.camp == &"feu" else "Camp avec feu",
			OrdreChoisirCamp.new(&"cache" if partie.camp == &"feu" else &"feu"))]
	var ici := combat_possible_ici()
	if ici:
		var g := _groupe(ici.groupe)
		journee.push_front(_action("Attaquer : %s (calculé)" % nom_du_groupe(g), ici))
		journee.push_front({"texte": "Attaquer : %s (sur le plan)" % nom_du_groupe(g), "ecran": "combat_ici", "raison": ""})
	if partie.groupe.any(func(p: Personnage) -> bool: return not DonsPalier.paliers_a_choisir(p, partie.reglages).is_empty()):
		journee.append(_ecran("Choisir un don…", "dons"))
	liste.append({"id": "journee", "titre": "Journée", "actions": journee})
	if partie.en_ville():
		liste.append_array(_sections_de_la_ville())
	else:
		var lieu := lieu_ici()
		if not lieu.is_empty():
			liste.append(_section_du_lieu(lieu))
		if partie.est_nomade():
			liste.append({"id": "nomade", "titre": "Sans ville", "actions": [_action("Fonder sa ville ici (feu de camp)", OrdreFonderVille.new())]})
	var quetes := _section_des_quetes()
	if not (quetes["actions"] as Array).is_empty():
		liste.append(quetes)
	return liste


func _groupe(id: int) -> Dictionary:
	for g in partie.population().groupes:
		if int(g["id"]) == id:
			return g
	return {}


func _sections_de_la_ville() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	var achats: Array = []
	if partie.marchand:
		for ligne: Dictionary in partie.marchand.stock:
			if int(ligne["nombre"]) <= 0:
				continue
			var objet := str(ligne["objet"])
			var prix := partie.marchand.prix_de_vente_pc(objet, str(ligne["etat"]), partie.reglages)
			achats.append(_action("Acheter %s (%s, %s) · reste %d" % [nom_objet(objet), str(ligne["etat"]),
				Marchand.en_pieces(prix), int(ligne["nombre"])], OrdreAcheter.new(objet, str(ligne["etat"]), 1)))
	liste.append({"id": "marchand", "titre": "Marchand (bourse : %s)" % Marchand.en_pieces(partie.marchand.bourse_pc if partie.marchand else 0),
		"actions": achats})
	# On vend ce qui est au coffre de la ville (l'inventaire y range les objets du sac).
	var ventes: Array = []
	for o: Dictionary in partie.coffre:
		if o.has("uid"):
			ventes.append(_action("Vendre %s" % nom_objet(str(o.get("objet", ""))), OrdreVendre.unique(str(o["uid"]))))
		else:
			ventes.append(_action("Vendre %s (%s) · %d au coffre" % [nom_objet(str(o.get("objet", ""))), str(o.get("etat", "neuf")),
				int(o.get("nombre", 1))], OrdreVendre.new(str(o.get("objet", "")), str(o.get("etat", "neuf")), 1)))
	if not ventes.is_empty():
		liste.append({"id": "vendre", "titre": "Vendre", "actions": ventes})
	var ville: Array = []
	var batiments: Dictionary = partie.reglages.valeur("ville.batiments", {})
	var ids := batiments.keys()
	ids.sort()
	for id: String in ids:
		var spec: Dictionary = batiments[id]
		if int(spec.get("prix_po", 0)) <= 0:
			continue
		var case_visee := Ville.SANS_CASE
		if spec.has("biomes"):
			case_visee = partie.ville.meilleure_case_libre(StringName(id), partie.reglages, partie.monde(), partie.population())
		var materiaux := ""
		for r: String in (spec.get("materiaux", {}) as Dictionary):
			materiaux += ", %d %s" % [int(spec["materiaux"][r]), r]
		ville.append(_action("Construire %s (%d po%s, 1 action)" % [str(spec.get("nom", nom_objet(id))), int(spec.get("prix_po", 0)), materiaux],
			OrdreConstruire.new(StringName(id), case_visee)))
	for taux: StringName in [&"bas", &"moyen", &"haut"]:
		if partie.ville.taux_impots != taux:
			ville.append(_action("Impôts %s (1 action)" % taux, OrdreChangerImpots.new(taux)))
	var titre_gouverner := "Gouverner (%d habitants)" % partie.ville.habitants
	if partie.ville.gardes > 0:
		titre_gouverner = "Gouverner (%d habitants, dont %d gardes)" % [partie.ville.habitants, partie.ville.gardes]
	liste.append({"id": "gouverner", "titre": titre_gouverner, "actions": ville})
	var auberge: Array = []
	for i in partie.candidats_auberge.size():
		var c: Dictionary = partie.candidats_auberge[i]
		auberge.append(_action("Recruter %s (niv. %d, prime %d po)" % [str(c["personnage"].get("nom", "?")),
			int(c["personnage"].get("niveau", 1)), int(c.get("prime_po", 0))], OrdreRecruterCompagnon.new(i)))
	if not auberge.is_empty():
		liste.append({"id": "auberge", "titre": "Auberge de la ville", "actions": auberge})
	return liste


func _section_du_lieu(lieu: Dictionary) -> Dictionary:
	var actions: Array = []
	var ici := PoolPnj.presents(partie.pnj_pool, partie.monde(), partie.position)
	for i in ici.size():
		var c: Dictionary = ici[i]
		actions.append(_action("Recruter %s (niv. %d, prime %d po)" % [str(c["personnage"].get("nom", "?")),
			int(c["personnage"].get("niveau", 1)), int(c.get("prime_po", 0))], OrdreRecruterCompagnon.new(i, true)))
	if ServicesDesLieux.a_une_auberge(lieu):
		actions.append(_action("Dormir à l'auberge (%s)" % Marchand.en_pieces(ServicesDesLieux.prix_nuit_pc(partie)),
			OrdreDormirALAuberge.new()))
	if ServicesDesLieux.a_un_temple(lieu):
		var sorts := ServicesDesLieux.sorts_du_temple(partie.reglages)
		for id: String in sorts:
			actions.append(_action("Temple : %s (%d po)" % [id.replace("_", " ").capitalize(), int(sorts[id]["prix_po"])],
				OrdreSoignerAuTemple.new(id)))
	actions.append_array(actions_de_religion())
	return {"id": "lieu", "titre": str(lieu.get("nom", "Lieu")), "actions": actions}


## Héritage (sans religion) : léguer un objet que portait le mort à un héros vivant.
func section_heritage() -> Dictionary:
	var actions: Array = []
	var mort: Personnage = null
	for p in partie.morts:
		if p.identifiant == str(partie.heritage_a_choisir.get("mort", "")):
			mort = p
	if mort:
		for emplacement: String in Inventaire.EMPLACEMENTS:
			var o := Inventaire.porte(mort, emplacement)
			if not (partie.heritage_a_choisir.get("objets", []) as Array).has(str(o.get("uid", ""))):
				continue
			for p in partie.groupe:
				if p.est_vivant():
					actions.append(_action("%s pour %s" % [nom_objet(str(o["objet"])), p.nom], OrdreLeguer.new(str(o["uid"]), p.identifiant)))
	actions.append(_action("Ne rien prendre", OrdreLeguer.new()))
	return {"id": "heritage", "titre": "%s lègue un objet" % (mort.nom if mort else "Le mort"), "actions": actions}


## Au grand temple : ressusciter un mort, ou choisir sa religion (nomade). En ville : la
## religion au premier Petit temple bâti.
func actions_de_religion() -> Array:
	var actions: Array = []
	if not Religions.temple_ici(partie).has("raison"):
		for mort in partie.morts:
			if partie.morts_definitives.has(mort.identifiant):
				continue
			actions.append(_action("Ressusciter %s (%d po, 1 action)" % [mort.nom, OrdreRessusciter.prix_ici(mort, partie)],
				OrdreRessusciter.new(mort.identifiant)))
	if Religions.raison_de_choisir(partie).is_empty():
		for religion in Religions.choix_possibles(partie):
			var nom := Religions.nom(partie, religion)
			var culte := ""
			if religion == Religions.CULTE:
				var chef := partie.heros_principal()
				culte = "Culte de %s" % (chef.nom if chef else "la ville")
				nom = "Fonder ton culte (%s)" % culte
			actions.append(_action("Suivre : %s%s" % [nom, "" if Religions.au_petit_temple(partie) else " (1 action)"],
				OrdreChoisirReligion.new(religion, culte)))
	return actions


func _section_des_quetes() -> Dictionary:
	var actions: Array = []
	for q in partie.quetes:
		var id := str(q["id"])
		match str(q["statut"]):
			"offerte":
				actions.append(_action("« %s » : demander des détails" % q["titre"], OrdreParlerQuete.new("details", id)))
				actions.append(_action("« %s » : négocier la prime" % q["titre"], OrdreParlerQuete.new("negocier", id)))
				actions.append(_action("« %s » : accepter" % q["titre"], OrdreParlerQuete.new("accepter", id)))
			"acceptee":
				actions.append(_action("« %s » : abandonner" % q["titre"], OrdreParlerQuete.new("abandonner", id)))
			"objectif_rempli":
				actions.append(_action("« %s » : rendre la quête" % q["titre"], OrdreParlerQuete.new("rendre", id)))
	return {"id": "quetes", "titre": "Quêtes", "actions": actions}


## Ce que dit la quête (pour le panneau) : une ligne par quête.
func lignes_des_quetes() -> Array[String]:
	var lignes: Array[String] = []
	var statuts := {"offerte": "offerte", "acceptee": "acceptée", "objectif_rempli": "objectif rempli",
		"reussie": "réussie", "echouee": "échouée"}
	for q in partie.quetes:
		var texte := "%s : %s, prime %d po" % [q["titre"], statuts.get(str(q["statut"]), str(q["statut"])), int(q["or_po"])]
		if str(q["statut"]) == "acceptee":
			texte += ", avant le jour %d. %s : à %d cases %s." % [int(q["echeance"]),
				_majuscule(str(q["site"].get("nom", "le site"))), int(q["site"].get("distance", 0)),
				"de " + str(q["lieu_donneur"]) if q.has("lieu_donneur") else "de la ville"]
		if q.has("lieu_donneur") and ["offerte", "objectif_rempli"].has(str(q["statut"])):
			texte += " Donneur : %s." % str(q["lieu_donneur"])
		if str(q["statut"]) == "offerte":
			texte += " (à accepter avant le jour %d)" % int(q["accepter_avant"])
			if q.has("textes") and not str(q["textes"].get("offre", "")).is_empty():
				texte += " « %s »" % str(q["textes"]["offre"])
		lignes.append(texte)
	return lignes


func nom_objet(id: String) -> String:
	return catalogue.fiche(StringName(id)).nom if catalogue and catalogue.a(StringName(id)) else id


# --- Journal ----------------------------------------------------------------------------

func _sur_evenement(nom: StringName, d: Dictionary) -> void:
	if nom == &"mort":
		_morts_du_jour.append(d)
	elif nom == &"quete_reussie":
		_gains_de_quete = d
	_noter_pour_l_histoire(nom, d)
	var texte := texte_evenement(nom, d)
	if texte.is_empty():
		return
	journal.append(texte)
	if journal.size() > LIGNES_DE_JOURNAL:
		journal = journal.slice(journal.size() - LIGNES_DE_JOURNAL)


## Les écrans de l'histoire qui attendent d'être montrés : {genre, id…} (EcranHistoire).
func _noter_pour_l_histoire(nom: StringName, d: Dictionary) -> void:
	if partie == null or partie.histoire == null:
		return
	match nom:
		&"histoire_annonce":
			var id := str(d.get("id", ""))
			var avec_choix: bool = partie.histoire.evenement(id).get("choix") != null
			histoire_a_montrer.append({"genre": "evenement" if avec_choix else "annonce", "id": id})
		&"histoire_finale":
			histoire_a_montrer.append({"genre": "finale"})
		&"histoire_raid":
			histoire_a_montrer.append({"genre": "vague"})
		&"histoire_fin":
			histoire_a_montrer.append({"genre": "fin", "etat": str(d.get("etat", "")), "epilogue": str(d.get("epilogue", "")),
				"pertes": d.get("pertes", {})})


func _nom_de(identifiant: Variant) -> String:
	for p in partie.groupe + partie.morts:
		if p.identifiant == str(identifiant):
			return p.nom
	return "un héros"


## Le texte du journal pour une annonce du bus, ou "" si elle ne se montre pas.
func texte_evenement(nom: StringName, d: Dictionary) -> String:
	match nom:
		&"aube":
			return "— Jour %d —" % int(d.get("jour", 0))
		&"rencontre":
			var g := _groupe(int(d.get("groupe", -1)))
			return "Rencontre : %s." % (nom_du_groupe(g) if not g.is_empty() else "des monstres")
		&"approche":
			return "Des monstres s'approchent du groupe."
		&"rencontre_de_nuit":
			return "La nuit, des monstres trouvent le camp." if bool(d.get("repere", false)) else "La nuit, des monstres rôdent sans trouver le camp."
		&"combat_fini":
			var issues := {"victoire": "Victoire", "defaite": "Défaite", "fuite": "Les monstres fuient"}
			return "%s (XP %d)." % [issues.get(str(d.get("issue", "")), str(d.get("issue", ""))), int(d.get("xp", 0))]
		&"butin":
			return "Butin : %s et %d objet(s)." % [Marchand.en_pieces(int(d.get("or_pc", 0))), (d.get("objets", []) as Array).size()]
		&"niveau_gagne":
			return "%s passe niveau %d." % [_nom_de(d.get("identifiant")), int(d.get("niveau", 0))]
		&"mort":
			return "%s est mort (%s)." % [_nom_de(d.get("identifiant")), str(d.get("cause", ""))]
		&"exploration":
			return str(d.get("message", "Exploration."))
		&"lieu_decouvert":
			return "Lieu découvert (XP %d)." % int(d.get("xp", 0))
		&"quete_acceptee":
			return "Quête acceptée."
		&"test_de_dialogue":
			return "%s : %s." % [str(d.get("sujet", "")).capitalize(), "réussi" if bool(d.get("reussi", false)) else "raté"]
		&"site_nettoye":
			return "Le site est nettoyé : il reste à rendre la quête au donneur."
		&"quete_reussie":
			return "Quête réussie : %d po, %d XP." % [int(d.get("or_po", 0)), int(d.get("xp", 0))]
		&"quete_echouee":
			return "Quête échouée."
		&"captif_libere":
			if str(d.get("nom", "")) == "":
				return "Un captif est libéré : il rejoint l'auberge."
			return "%s est libre%s. Il reste à le ramener." % [_majuscule(str(d["nom"])), " et rejoindra l'auberge" if bool(d.get("compagnon", false)) else ""]
		&"raid_annonce":
			return "Un raid de %s approche : %d points, aux portes de la ville à l'aube du jour %d. Défense : %d %% de chances de le repousser. Interceptez-le, payez le tribut (%d po) ou laissez faire." % [
				str(d.get("source", "monstres")), int(d.get("points", 0)), int(d.get("arrivee", 0)), int(d.get("chance", 0)), int(d.get("tribut_po", 0))]
		&"ville_perdue":
			return "La ville est perdue. Tant qu'un héros vit, l'aventure continue : un feu de camp peut fonder une ville ailleurs."
		&"raid_arrive":
			return "Le raid entre dans la ville : défendez-la !"
		&"raid_fini":
			match str(d.get("issue", "")):
				"tribut":
					return "Tribut payé (%d po) : le raid repart." % int(d.get("or_po", 0))
				"repousse":
					return "Le raid est intercepté et défait." if bool(d.get("intercepte", false)) else "Le raid est repoussé."
				"perdu":
					var texte := "La ville a été pillée : %d po, 10 %% des réserves, %d habitant%s ; prospérité réduite pendant 30 jours." % [
						int(d.get("or_po", 0)), int(d.get("habitants", 0)), "s" if int(d.get("habitants", 0)) > 1 else ""]
					return texte + (" La ville est rasée." if bool(d.get("rasee", false)) else "")
			return "Raid terminé."
		&"voyage_arrive":
			return "Arrivée à %s. Il reste à rentrer se faire payer." % str(d.get("nom", "destination"))
		&"achat":
			return "Achat : %s × %d (%s)." % [nom_objet(str(d.get("objet", ""))), int(d.get("nombre", 1)), Marchand.en_pieces(int(d.get("prix_pc", 0)))]
		&"vente":
			return "Vente : %s (%s)." % [nom_objet(str(d.get("objet", ""))), Marchand.en_pieces(int(d.get("gain_pc", 0)))]
		&"chantier_lance":
			return "Chantier lancé."
		&"repos":
			return "Repos %s." % str(d.get("duree", ""))
		&"faim":
			return "%s a faim." % _nom_de(d.get("identifiant"))
		&"compagnon_arrive":
			return "Un compagnon rejoint le groupe."
		&"compagnon_parti":
			return "Un compagnon quitte le groupe."
		&"chef_a_choisir":
			return "Le héros principal est mort : choisis qui prend la tête."
		&"nouveau_chef":
			return "Un nouveau chef prend la tête du groupe."
		&"nuit_a_l_auberge":
			return "Chambre payée à l'auberge : la nuit sera sûre."
		&"soins_au_temple":
			return "Soins au temple."
		&"ville_fondee":
			return "La ville est fondée."
		&"dernier_heros":
			return "Il ne reste qu'un héros."
		&"lieu_explore":
			return "%s : exploré. Il reste à rentrer." % _majuscule(str(d.get("nom", "Le lieu")))
		&"lieu_entre":
			var piege: Dictionary = d.get("piege", {})
			var texte := "Vous entrez : %s (%d salle%s)." % [str(d.get("nom", "le lieu")), int(d.get("salles", 0)), "s" if int(d.get("salles", 0)) > 1 else ""]
			if bool(piege.get("evite", false)):
				texte += " Un piège ! Vous le repérez à temps."
			elif bool(piege.get("declenche", false)) and str(piege.get("heros", "")) != "":
				texte += " Un piège ! %s perd %d PV%s." % [str(piege["heros"]), int(piege.get("degats", 0)), " (à moitié esquivé)" if bool(piege.get("sauve", false)) else ""]
			return texte
		&"lieu_vide":
			return "%s est vidé : l'amas est à vous." % str(d.get("nom", "Le lieu"))
		&"groupe_convaincu":
			return "Le groupe accepte de partir."
		&"tableau_neuf":
			return "Nouvelle semaine : %d offre%s au tableau de la ville." % [int(d.get("offres", 0)), "s" if int(d.get("offres", 0)) > 1 else ""]
		&"heritage":
			return "Héritage : chaque survivant reçoit %d XP du mort." % int(d.get("xp", 0))
		&"objet_legue":
			return "%s reçoit %s en héritage." % [_nom_de(d.get("receveur")), nom_objet(str(d.get("objet", "")))]
		&"grand_temple_vu":
			return "Un grand temple en vue : %s." % Religions.nom(partie, str(d.get("religion", "")))
		&"religion_choisie":
			return "Ton groupe suit désormais : %s." % str(d.get("nom", ""))
		&"histoire_annonce", &"histoire_issue", &"histoire_finale", &"histoire_veille", &"histoire_fin":
			return str(d.get("texte", ""))
		&"histoire_raid":
			var vagues := "%d vague%s" % [int(d.get("vagues", 1)), "s" if int(d.get("vagues", 1)) > 1 else ""]
			if partie.histoire and partie.histoire.id != &"la_horde_30j":
				var gabarit := "%s attaque la ville : %s." if partie.histoire.lieu_de_la_finale() == "base" else "%s t'attend dans son repaire : %s."
				return gabarit % [str(d.get("mechant", "Le méchant")), vagues]
			return "La horde attaque : %s." % vagues
		&"histoire_indice":
			return str(d.get("texte", ""))
		&"histoire_recompense":
			return "%s : %d po, %d XP." % ["La horde recule" if partie.histoire == null or partie.histoire.id == &"la_horde_30j" \
				else "Récompense", int(d.get("or_po", 0)), int(d.get("xp", 0))]
		&"fin_de_partie":
			return "La partie est finie : %s" % str(d.get("cause", ""))
	return ""


static func _majuscule(texte: String) -> String:
	return texte.substr(0, 1).to_upper() + texte.substr(1)
