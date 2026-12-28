class_name CombatJoue
extends RefCounted
## Le combat joué au clic (D2 : dès qu'un héros est là, le combat se joue sur le plan).
##
## L'écran de combat ne change jamais la partie lui-même : il joue un aperçu du combat
## (même plan, mêmes dés que l'ordre), note chaque décision du joueur, puis rend un
## OrdreCombattre « joué » qui porte ces décisions. Partie.executer() rejoue alors le
## combat à l'identique et l'applique : le journal garde les décisions, le rejeu redonne
## le même combat.

var partie: Partie
var ordre_de_base: OrdreCombattre
var combat: Combat
## Les décisions jouées, dans l'ordre (Combat.appliquer_decision).
var decisions: Array = []


## Ouvre le combat de cet ordre, sans rien changer à la partie. null si l'ordre est refusé.
static func ouvrir(partie_en_cours: Partie, ordre: OrdreCombattre) -> CombatJoue:
	if not ordre.verifier(partie_en_cours).is_empty():
		return null
	var joue := CombatJoue.new()
	joue.partie = partie_en_cours
	joue.ordre_de_base = ordre
	joue.combat = ordre.preparer_combat(partie_en_cours)
	joue.combat.avancer_jusqu_au_joueur()
	return joue


## Le héros dont c'est le tour, ou null (combat fini).
func heros_actif() -> Combattant:
	var c := combat.acteur()
	return c if combat.controle_par_joueur(c) else null


## Joue une décision pour le héros actif, puis laisse l'IA jouer les monstres jusqu'au
## prochain tour d'un héros. "" si elle est jouée, sinon la raison.
func decider(decision: Dictionary) -> String:
	if combat.est_fini():
		return "Le combat est fini."
	var propre := OrdreCombattre.decision_normalisee(decision)
	var raison := combat.appliquer_decision(propre)
	if not raison.is_empty():
		return raison
	decisions.append(propre)
	combat.avancer_jusqu_au_joueur()
	return ""


func deplacer(case_visee: Vector2i) -> String:
	return decider({"type": "deplacer", "case": [case_visee.x, case_visee.y]})


func attaquer(cible: Combattant, index_attaque: int = -1) -> String:
	var c := heros_actif()
	if c == null:
		return "Ce n'est pas le tour d'un héros."
	if index_attaque < 0:
		index_attaque = meilleure_attaque_contre(c, cible)
		if index_attaque < 0:
			return "Cible hors de portée ou hors de vue."
	return decider({"type": "attaquer", "cible": cible.id, "attaque": index_attaque})


## La case où aller pour attaquer cette cible hors d'atteinte avec cette attaque (-1 : la
## première qui porte de là), la moins chère : {case, attaque}, ou {} s'il n'y en a pas.
func approche_vers(cible: Combattant, index_attaque: int = -1) -> Dictionary:
	var c := heros_actif()
	if c == null or cible == null or not combat.voit(c, cible):
		return {}
	var accessibles := combat.cases_accessibles(c)
	var choix := {}
	var cout_min := 0
	var depart := c.case
	for case_possible: Vector2i in accessibles:
		var cout := int(accessibles[case_possible].get("cout", 0))
		if case_possible == depart or (not choix.is_empty() and cout >= cout_min):
			continue
		# On essaie la case le temps de demander si l'attaque porte, puis on revient.
		c.case = case_possible
		for i in c.attaques.size():
			if (index_attaque < 0 or i == index_attaque) and combat._peut_viser(c, cible, c.attaques[i]):
				choix = {"case": case_possible, "attaque": i}
				cout_min = cout
				break
		c.case = depart
	return choix


## Vrai si quitter sa case donnerait un coup gratuit à un ennemi au contact.
func risque_en_partant() -> bool:
	var c := heros_actif()
	return c != null and not c.a_modificateur("opportunite", "aucune_contre_moi") \
		and combat.ennemis_debout_au_contact(c).any(func(e: Combattant) -> bool: return e.reaction and not e.attaques_au_contact().is_empty())


func finir_tour() -> String:
	return decider({"type": "finir"})


## L'IA joue le tour du héros actif.
func laisser_l_ia() -> String:
	return decider({"type": "ia"})


## L'IA joue tous les tours restants (le joueur abandonne la main).
func finir_avec_l_ia() -> void:
	while not combat.est_fini():
		if laisser_l_ia() != "":
			combat.jouer_jusqu_a_la_fin()


## Les actions courantes qu'on joue sans viser personne (fiches Capacité « commune »).
## Aider, Agripper et Bousculer, qui visent quelqu'un, viendront ensuite (Proposé, provisoire).
const ACTIONS_COMMUNES: Array[StringName] = [&"capacites-esquiver", &"capacites-se-desengager", &"capacites-foncer",
	&"capacites-se-cacher"]


## Les capacités que le héros actif peut utiliser maintenant (les siennes, puis les actions
## courantes) : [{id, nom, cout}], cout = « action », « action_bonus » ou « gratuit ».
func capacites_jouables() -> Array[Dictionary]:
	var c := heros_actif()
	var liste: Array[Dictionary] = []
	if c == null:
		return liste
	var fiches: Array[FicheData] = []
	for fiche in c.capacites:
		# Le Conduit divin se joue par Étincelle divine, sur une cible (manoeuvres_jouables).
		if str(fiche.valeur("type", "")) in ["action", "action_bonus"] and fiche.identifiant != Combat.CONDUIT_DIVIN:
			fiches.append(fiche)
	for id in ACTIONS_COMMUNES:
		if combat.catalogue.a(id) and c.capacite(id) == null:
			fiches.append(combat.catalogue.fiche(id))
	for fiche in fiches:
		var cle := String(fiche.identifiant)
		if c.ressources.has(cle) and int(c.ressources[cle]) <= 0:
			continue
		if fiche.identifiant == &"capacites-se-cacher" and not combat.raison_cachette(c).is_empty():
			continue
		if fiche.identifiant == Combat.VISEE_APPLIQUEE and c.deja_ce_tour.has("a_bouge"):
			continue
		var effets: Array = fiche.valeur("effets", [])
		var cout := str(fiche.valeur("type", "action"))
		if effets.any(func(e: Dictionary) -> bool: return e.get("brique") == "ressource" and e.get("ressource") == "action"):
			cout = "gratuit"
		if (cout == "action" and c.actions <= 0) or (cout == "action_bonus" and c.actions_bonus <= 0):
			continue
		liste.append({"id": cle, "nom": fiche.nom, "cout": cout})
	return liste


func utiliser(id_capacite: String) -> String:
	return decider({"type": "capacite", "id": id_capacite})


## Les sorts à mana du héros actif : [{id, nom, cout, possible}].
func sorts_jouables() -> Array[Dictionary]:
	var c := heros_actif()
	var liste: Array[Dictionary] = []
	if c == null:
		return liste
	for fiche in c.sorts:
		if str(fiche.valeur("type_action", "")) == "reaction":
			continue
		var niveau := int(fiche.valeur("niveau", 1))
		var cout := Mana.cout(niveau, combat.reglages)
		liste.append({"id": String(fiche.identifiant), "nom": fiche.nom, "cout": cout,
			"possible": c.actions > 0 and c.mana >= cout and niveau <= c.sort_max})
	return liste


func lancer_sort(id_sort: String, case_visee: Vector2i) -> String:
	return decider({"type": "sort", "id": id_sort, "case": [case_visee.x, case_visee.y]})


## Les manœuvres visées du héros actif (Aider, Agripper, Bousculer) : [{id, nom, option}].
func manoeuvres_jouables() -> Array[Dictionary]:
	var c := heros_actif()
	var liste: Array[Dictionary] = []
	if c == null or c.actions <= 0:
		return liste
	if combat.peut_etinceler(c):
		liste.append({"id": String(Combat.CONDUIT_DIVIN), "nom": "Étincelle divine (%d)" % int(c.ressources[String(Combat.CONDUIT_DIVIN)]),
			"option": "etincelle_divine"})
	for id in Combat.MANOEUVRES:
		if not combat.catalogue.a(id):
			continue
		var nom := combat.catalogue.fiche(id).nom
		if id == &"capacites-bousculer":
			liste.append({"id": String(id), "nom": nom + " (repousser)", "option": "pousser"})
			liste.append({"id": String(id), "nom": nom + " (à terre)", "option": "a_terre"})
		else:
			liste.append({"id": String(id), "nom": nom, "option": ""})
	return liste


## Les alliés endormis que le héros actif peut réveiller (au contact, avec son action).
func allies_a_reveiller() -> Array[Combattant]:
	var c := heros_actif()
	var liste: Array[Combattant] = []
	if c == null:
		return liste
	for allie in combat.allies_de(c):
		if combat.raison_reveiller(c, allie).is_empty():
			liste.append(allie)
	return liste


func reveiller(cible: Combattant) -> String:
	return decider({"type": "reveiller", "cible": cible.id if cible else ""})


func utiliser_contre(id_capacite: String, cible: Combattant, option: String = "") -> String:
	var decision := {"type": "capacite", "id": id_capacite, "cible": cible.id if cible else ""}
	if not option.is_empty():
		decision["option"] = option
	return decider(decision)


## La première attaque de c qui peut viser cette cible maintenant, ou -1.
func meilleure_attaque_contre(c: Combattant, cible: Combattant) -> int:
	var meilleure := -1
	var chance_max := -1
	for i in c.attaques.size():
		if combat._peut_viser(c, cible, c.attaques[i]):
			var chance := combat.chance_de_toucher(c, cible, c.attaques[i])
			if chance > chance_max:
				chance_max = chance
				meilleure = i
	return meilleure


## L'ordre à donner à la partie : le même combat, avec les décisions du joueur.
func ordre_final() -> OrdreCombattre:
	var ordre := OrdreCombattre.new(ordre_de_base.monstres, ordre_de_base.groupe)
	ordre.joue = true
	ordre.decisions = decisions.duplicate(true)
	return ordre
