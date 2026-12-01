class_name OrdreCombattre
extends Ordre
## Engager une rencontre et la résoudre par le calcul : le moteur de combat joue tout
## avec l'IA ([02] 2.1 à 2.8). Coûte l'action en cours, quelle que soit la durée en
## rounds ([01], Proposé).
##
## En attendant la carte (6.8) et ses groupes posés sur les cases, l'ordre porte la
## composition de la rencontre. Le combat joué au clic viendra avec l'écran de combat :
## ses décisions seront notées comme des ordres de combat.
##
## Après le combat : chaque héros garde ses PV ; un héros stabilisé à 0 PV reprend
## 1 PV à la fin de l'action suivante (D&D 1d4 heures converti par [01], Proposé) ;
## un mort quitte le groupe (succession comprise) ; l'XP des monstres tués (moitié pour
## un fuyard) est partagée à parts égales entre les héros du combat encore vivants
## (Proposé). Le multiplicateur de difficulté (R5) et la cohésion viendront ensuite.

const MAX_MONSTRES: int = 12
## Écart de départ entre les deux camps, en cases (moteur de référence de [02]).
const ECART_DE_DEPART: int = 12

## [{"fiche": "monstres-loup", "nombre": 2}, …]
var monstres: Array = []

## Le bilan du dernier combat joué par cet ordre (pour l'écran), pas sauvegardé.
var bilan: Dictionary = {}
var journal_du_combat: Array[String] = []


func _init(composition: Array = []) -> void:
	monstres = composition.duplicate(true)


func type() -> StringName:
	return &"combattre"


func parametres() -> Dictionary:
	return {"monstres": monstres.duplicate(true)}


func charger_parametres(donnees: Dictionary) -> void:
	monstres = []
	for groupe: Dictionary in donnees.get("monstres", []):
		monstres.append({"fiche": str(groupe.get("fiche", "")), "nombre": int(groupe.get("nombre", 0))})


func verifier(partie: Partie) -> String:
	if partie.groupe.is_empty():
		return "Aucun héros pour combattre."
	if not partie.fabrique_de_plan.is_valid():
		return "Le plan de combat attend le choix de la grille (tâche 2.2)."
	if partie.horloge.actions_restantes() < 1:
		return "Plus d'action aujourd'hui."
	if monstres.is_empty():
		return "Aucun monstre dans la rencontre."
	var total := 0
	for groupe: Dictionary in monstres:
		var fiche := partie.catalogue.fiche(StringName(str(groupe.get("fiche", "")))) if partie.catalogue.a(StringName(str(groupe.get("fiche", "")))) else null
		if fiche == null or fiche.categorie != &"monstres":
			return "Monstre inconnu : %s." % groupe.get("fiche", "")
		if int(groupe.get("nombre", 0)) < 1:
			return "Nombre de monstres invalide."
		total += int(groupe.get("nombre", 0))
	if total > MAX_MONSTRES:
		return "Au plus %d monstres par rencontre." % MAX_MONSTRES
	if partie.groupe.all(func(p: Personnage) -> bool: return p.pv <= 0):
		return "Aucun héros en état de combattre."
	return ""


func appliquer(partie: Partie) -> void:
	partie.rencontres_jouees += 1
	var numero := partie.rencontres_jouees
	var combat := Combat.preparer(partie.fabrique_de_plan.call(partie, numero), partie.groupe, monstres,
		Hasard.flux(partie.hasard.seed_partie, "combat", [numero]), partie.catalogue, partie.reglages, ECART_DE_DEPART)
	var heros := combat.heros()
	combat.jouer_jusqu_a_la_fin()
	bilan = combat.bilan()
	journal_du_combat = combat.journal
	_rendre_a_la_partie(partie, heros)
	partie.bus.annoncer(&"combat_fini", {"rencontre": numero, "issue": bilan["issue"], "xp": bilan["xp"],
		"morts": bilan["morts"], "jour": partie.horloge.jour})
	partie.horloge.terminer_actions(1)


func _rendre_a_la_partie(partie: Partie, heros: Array[Combattant]) -> void:
	var survivants: Array[Personnage] = []
	for c in heros:
		var p := c.personnage
		p.pv = maxi(0, c.pv)
		if not c.mort:
			survivants.append(p)
			# 2 fins d'action : celle du combat, puis la suivante.
			p.reprise_dans = 2 if p.pv == 0 else 0
	if not survivants.is_empty():
		var part := int(bilan["xp"]) / survivants.size()
		for p in survivants:
			p.xp += part
	# Les morts en dernier : la succession lit le groupe tel qu'il est après le combat.
	for c in heros:
		if c.mort:
			partie.faire_mourir(c.personnage, c.cause_de_mort)
