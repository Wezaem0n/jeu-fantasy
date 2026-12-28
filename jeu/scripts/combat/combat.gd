class_name Combat
extends RefCounted
## Un combat sur le plan, sans affichage (tâches 2.1 à 2.8 de [02], Proposé).
##
## Le même moteur sert au combat joué (le joueur choisit pour ses personnages, l'IA
## pour les monstres) et au combat calculé (l'IA joue tout : jouer_jusqu_a_la_fin()).
## Tous les dés viennent d'un seul flux de la seed (domaine « combat », contexte =
## la rencontre) : la même rencontre jouée de la même façon donne le même combat.
## La géométrie passe toujours par la GrillePlan (GrilleCarree, Validé) ; le combat
## ajoute seulement les grandes créatures, qui occupent plusieurs cases.
##
## Ce qui est couvert : initiative partagée par fiche, tours et actions, déplacement
## avec attaques d'opportunité, résolution en %, critiques, qualité des armes,
## résistances, jets contre la mort, briques des fiches de J1 (modificateur, soin,
## ressource, état, dégâts, déclencheurs « attaque touchée » et « PV à 0 »),
## IA (meute, agressif, tireur), moral et fuite, fin du combat.
## Pas encore : sorts à zone et zones persistantes (la grille sait tracer les zones), Bouclier
## et le mana (attendent [03]), invocation, dissipation, déplacement forcé, surprise
## donnée par la rencontre (champ « surpris » prêt).

signal evenement(nom: StringName, donnees: Dictionary)

const ISSUES_VICTOIRE: Array[String] = ["victoire", "monstres_fuient"]
## Niveaux de lumière ([02] 2.3, D&D) : obscurité, lumière faible, lumière vive.
const OBSCURITE: int = 0
const FAIBLE: int = 1
const VIVE: int = 2

var grille: GrillePlan
## Les pas jusqu'à une case (Combat._pas_jusqu_a), pas sauvegardé.
var _chemins_vers: Dictionary = {}
## Pouvoirs déjà utilisés par un camp ce combat (« camp|capacité » : Chant envoûtant).
var pouvoirs_de_groupe_utilises: Dictionary = {}
var catalogue: Catalogue
var reglages: Reglages
var flux: FluxHasard
var combattants: Array[Combattant] = []
var ordre: Array[Combattant] = []
var round: int = 0
var index_tour: int = -1
## "" tant que le combat dure ; puis victoire, monstres_fuient, heros_fuient, defaite ou interrompu.
var issue: String = ""
var journal: Array[String] = []
var _moral_teste: Dictionary = {}
## Le dernier résultat de cases_accessibles, et la situation où il a été calculé.
var _accessibles: Dictionary = {}
var _accessibles_pour: Array = []
## Les sorts que l'IA d'un héros ne lance qu'une fois par combat ([02], 15 déc. : Sommeil).
const SORTS_UNE_FOIS: Array[StringName] = [&"sorts-sommeil"]
var _deja_lances: Dictionary = {}
## Lumière du plan à découvert, sous un couvert léger et sous un couvert dense (cases de
## GrilleCarree.couvert) ; « moment » : jour, nuit ou donjon (affichage).
var lumiere: int = VIVE
var lumiere_leger: int = VIVE
var lumiere_dense: int = VIVE
var moment: String = "jour"
## Sources de lumière fixes (feu de camp) : [{case, vive, faible}].
var sources: Array[Dictionary] = []


func _init(grille_du_plan: GrillePlan, liste: Array[Combattant], flux_combat: FluxHasard,
		catalogue_du_jeu: Catalogue = null, reglages_du_jeu: Reglages = null) -> void:
	grille = grille_du_plan
	combattants = liste
	flux = flux_combat
	catalogue = catalogue_du_jeu if catalogue_du_jeu else Catalogue.new()
	reglages = reglages_du_jeu if reglages_du_jeu else Reglages.charger()


## Prépare une rencontre : les personnages encore debout face aux monstres de la
## composition ([{"fiche": id, "nombre": n}]), placés par la grille à « ecart » cases.
## Les effets permanents des capacités sont posés ; il reste à commencer().
static func preparer(grille_du_plan: GrillePlan, personnages: Array[Personnage], composition: Array,
		flux_combat: FluxHasard, catalogue_du_jeu: Catalogue, reglages_du_jeu: Reglages, ecart: int = 12,
		eclairage: Dictionary = {}) -> Combat:
	var heros: Array[Combattant] = []
	for p in personnages:
		if p.pv > 0 and not p.mort:
			heros.append(Combattant.depuis_personnage(p, catalogue_du_jeu, reglages_du_jeu))
	var adversaires: Array[Combattant] = []
	for groupe: Dictionary in composition:
		var fiche := catalogue_du_jeu.fiche(StringName(str(groupe.get("fiche", ""))))
		for n in int(groupe.get("nombre", 0)):
			var monstre := Combattant.depuis_monstre(fiche, n + 1, catalogue_du_jeu)
			# Le méchant d'une histoire porte son nom propre (Vharzyth…).
			if groupe.has("nom") and int(groupe.get("nombre", 0)) == 1:
				monstre.nom = str(groupe["nom"])
			adversaires.append(monstre)
	if grille_du_plan is GrilleCarree and (grille_du_plan as GrilleCarree).ecart_de_depart >= 0:
		ecart = (grille_du_plan as GrilleCarree).ecart_de_depart
	var cases := grille_du_plan.cases_de_depart(0, heros.map(func(c: Combattant) -> int: return c.taille), ecart)
	for i in heros.size():
		heros[i].case = cases[i]
	cases = grille_du_plan.cases_de_depart(1, adversaires.map(func(c: Combattant) -> int: return c.taille), ecart)
	for i in adversaires.size():
		adversaires[i].case = cases[i]
	var liste: Array[Combattant] = []
	liste.append_array(heros)
	liste.append_array(adversaires)
	var combat := Combat.new(grille_du_plan, liste, flux_combat, catalogue_du_jeu, reglages_du_jeu)
	combat.moment = str(eclairage.get("moment", "jour"))
	if grille_du_plan is GrilleCarree:
		combat.sources.append_array((grille_du_plan as GrilleCarree).lumieres)
	combat.eclairer(int(eclairage.get("ouvert", VIVE)), int(eclairage.get("leger", -1)), int(eclairage.get("dense", -1)))
	if bool(eclairage.get("feu", false)) and not heros.is_empty():
		# Le feu du camp, au milieu des héros (decor_j1.json, Camp de nuit ; Proposé (provisoire) : pas un obstacle).
		var somme := Vector2i.ZERO
		for h in heros:
			somme += h.case
		combat.sources.append({"case": somme / heros.size() + Vector2i(0, 1),
			"vive": int(reglages_du_jeu.valeur("lumiere.feu_vive", 4)), "faible": int(reglages_du_jeu.valeur("lumiere.feu_faible", 4))})
	combat.poser_effets_permanents()
	return combat


## Pose la lumière du plan. S'il y fait noir quelque part, chaque héros ou humanoïde sans
## vision dans le noir allume une torche (Proposé (provisoire), fil [06] : la main qu'elle prend n'est pas
## encore comptée ; les bêtes et les autres créatures n'en portent pas).
func eclairer(ouvert: int, leger: int = -1, dense: int = -1) -> void:
	lumiere = clampi(ouvert, OBSCURITE, VIVE)
	lumiere_leger = lumiere if leger < 0 else clampi(leger, OBSCURITE, VIVE)
	lumiere_dense = lumiere if dense < 0 else clampi(dense, OBSCURITE, VIVE)
	for c in combattants:
		c.torche = mini(lumiere, mini(lumiere_leger, lumiere_dense)) == OBSCURITE and c.vision_nuit <= 0 \
			and (c.est_personnage or c.type_creature == "humanoide")


## Tout le plan est en lumière vive : rien à calculer.
func tout_en_vive() -> bool:
	if lumiere < VIVE:
		return false
	var g := grille as GrilleCarree
	if g == null or g.couvert.is_empty():
		return true
	return lumiere_leger >= VIVE and lumiere_dense >= VIVE


## La lumière qui tombe sur une case : l'ambiante, ou celle des torches portées.
func lumiere_de_la_case(case: Vector2i) -> int:
	var niveau := lumiere
	var g := grille as GrilleCarree
	if g and g.couvert.has(case):
		niveau = lumiere_dense if g.couvert[case] == &"dense" else lumiere_leger
	if niveau >= VIVE:
		return VIVE
	var vive := int(reglages.valeur("lumiere.torche_vive", 4))
	var faible := int(reglages.valeur("lumiere.torche_faible", 4))
	for c in combattants:
		if c.torche and c.est_present():
			var d := _distance_empreintes(c.case, c.taille, case, 1)
			if d <= vive:
				return VIVE
			if d <= vive + faible:
				niveau = FAIBLE
	for source in sources:
		var d := grille.distance(source["case"], case)
		if d <= int(source["vive"]):
			return VIVE
		if d <= int(source["vive"]) + int(source["faible"]):
			niveau = FAIBLE
	return niveau


## La lumière d'une case telle que l'observateur la voit : la vision dans le noir, à sa
## portée, voit l'obscurité comme une lumière faible et la lumière faible comme vive (D&D).
func lumiere_vue(observateur: Combattant, case: Vector2i) -> int:
	var niveau := lumiere_de_la_case(case)
	if niveau < VIVE and observateur.vision_nuit > 0 \
			and _distance_empreintes(observateur.case, observateur.taille, case, 1) <= observateur.vision_nuit:
		niveau += 1
	return niveau


## L'observateur voit-il la créature ? Pas si elle est cachée de lui ; sinon il faut qu'au
## moins une case qu'elle occupe ne soit pas dans l'obscurité pour lui.
func voit(observateur: Combattant, cible: Combattant) -> bool:
	if cible.cache > 0 and observateur.camp != cible.camp:
		return false
	return _eclaire_pour(observateur, cible)


func _eclaire_pour(observateur: Combattant, cible: Combattant) -> bool:
	if observateur.a_etat(&"etats-aveugle"):
		return false
	if tout_en_vive():
		return true
	for case in Combat.empreinte(cible.case, cible.taille):
		if lumiere_vue(observateur, case) >= FAIBLE:
			return true
	return false


## Se cacher ([02] 2.3, D&D 2024 ; Proposé (provisoire), fil [06]) : dans les hautes herbes ou les
## broussailles, ou hors de la vue de tous les ennemis (obscurité), jamais au contact d'un
## ennemi. Jet de Discrétion contre DD 15 ; le total devient la difficulté pour le trouver.
func raison_cachette(c: Combattant) -> String:
	if c.cache > 0:
		return "Déjà caché."
	if not ennemis_debout_au_contact(c).is_empty():
		return "Impossible de se cacher au contact d'un ennemi."
	if not en_cachette(c) and ennemis_de(c).any(func(e: Combattant) -> bool: return e.est_debout() and _eclaire_pour(e, c)):
		return "Il faut des hautes herbes, des broussailles ou l'obscurité pour se cacher."
	return ""


## Toutes les cases de la créature sont des hautes herbes ou des broussailles.
func en_cachette(c: Combattant) -> bool:
	var g := grille as GrilleCarree
	if g == null:
		return false
	for case in Combat.empreinte(c.case, c.taille):
		if not [GrilleCarree.HAUTES_HERBES, GrilleCarree.BROUSSAILLES].has(g.decor.get(case, &"")):
			return false
	return true


## Discrétion : Dextérité, plus la maîtrise pour les classes discrètes et les monstres
## d'embuscade ou à Fuite agile (Proposé (provisoire) : les fiches n'ont pas encore de compétences).
func discretion(c: Combattant) -> int:
	var maitrise_ := false
	if c.est_personnage and c.personnage:
		maitrise_ = (reglages.valeur("cachette.classes_discretes", []) as Array).has(String(c.personnage.classe))
	else:
		maitrise_ = c.profil == "embuscade" or c.capacite(&"capacites-fuite-agile") != null
	return c.modificateur_de("dexterite") + (c.maitrise if maitrise_ else 0) + c.malus_discretion


## Perception passive de l'observateur envers la cible : 10 + Sagesse, −5 si la cible est
## en vue légèrement obscurcie pour lui (lumière faible, hautes herbes, broussailles).
func perception_passive(observateur: Combattant, cible: Combattant) -> int:
	var valeur := 10 + observateur.modificateur_de("sagesse") + observateur.bonus_perception_passive
	var faible := Combat.empreinte(cible.case, cible.taille).all(func(case: Vector2i) -> bool: return lumiere_vue(observateur, case) <= FAIBLE)
	if faible or en_cachette(cible):
		valeur -= int(reglages.valeur("cachette.malus_vue_obscurcie", 5))
	return valeur


func _se_cacher(c: Combattant) -> void:
	var jet := flux.des(1, 20, discretion(c))
	var dd := int(reglages.valeur("cachette.dd", 15))
	if jet < dd:
		_noter("%s ne parvient pas à se cacher (Discrétion %d contre %d)." % [c.nom, jet, dd])
		return
	c.cache = jet
	_noter("%s se cache (Discrétion %d)." % [c.nom, jet])
	_verifier_les_cachettes()


## Une créature cachée est trouvée par un ennemi debout au contact, ou qui la voit à la
## lumière et dont la Perception passive atteint son jet ; hors des herbes et des
## broussailles, il suffit qu'un ennemi la voie à la lumière.
func _verifier_les_cachettes() -> void:
	for c in combattants:
		if c.cache <= 0:
			continue
		if not c.est_debout():
			c.cache = 0
			continue
		for e in ennemis_de(c):
			if not e.est_debout():
				continue
			if au_contact(e, c) or (_eclaire_pour(e, c) and (not en_cachette(c) or perception_passive(e, c) >= c.cache)):
				c.cache = 0
				_noter("%s repère %s." % [e.nom, c.nom])
				break


## Un camp voit-il la créature (l'un de ses membres debout la voit) ?
func camp_voit(camp: StringName, cible: Combattant) -> bool:
	return combattants.any(func(x: Combattant) -> bool: return x.camp == camp and x.est_debout() and voit(x, cible))


## Les combattants du joueur.
func heros() -> Array[Combattant]:
	return combattants.filter(func(c: Combattant) -> bool: return c.camp == Combattant.JOUEUR)


# --- Déroulement -------------------------------------------------------------

## Tire l'initiative (1d20 + Dextérité ; un seul jet pour les monstres d'une même
## fiche, qui jouent à la suite) puis ouvre le premier tour.
func commencer() -> void:
	var jets := {}
	for c in combattants:
		var cle := String(c.fiche_id) if c.camp == Combattant.MONSTRES and c.fiche_id != &"" else c.id
		if not jets.has(cle):
			var de := flux.de(20)
			# Athlète remarquable (Champion, D&D 2024) : avantage à l'initiative.
			if c.capacite(&"capacites-champion-athlete-remarquable") != null:
				de = maxi(de, flux.de(20))
			jets[cle] = de + c.modificateur_de("dexterite")
		c.initiative = jets[cle] + c.bonus_initiative
	# Don Tacticien : les alliés à 9 m (6 cases) ou moins gagnent +1 (fil [03], Proposé (provisoire)).
	for t in combattants:
		if t.initiative_aux_allies <= 0:
			continue
		for allie in combattants:
			if allie != t and allie.camp == t.camp and distance_entre(t, allie) <= 6:
				allie.initiative += t.initiative_aux_allies
	ordre = combattants.duplicate()
	var rang := {}
	for i in combattants.size():
		rang[combattants[i]] = i
	ordre.sort_custom(func(a: Combattant, b: Combattant) -> bool:
		if a.initiative != b.initiative:
			return a.initiative > b.initiative
		if a.modificateur_de("dexterite") != b.modificateur_de("dexterite"):
			return a.modificateur_de("dexterite") > b.modificateur_de("dexterite")
		return rang[a] < rang[b])
	round = 1
	index_tour = -1
	_noter("Initiative : %s." % ", ".join(ordre.map(func(c: Combattant) -> String: return "%s %d" % [c.nom, c.initiative])))
	_tour_suivant()


## La créature dont c'est le tour, ou null si le combat est fini.
func acteur() -> Combattant:
	if not issue.is_empty() or index_tour < 0 or index_tour >= ordre.size():
		return null
	return ordre[index_tour]


## Fin du tour de l'acteur : les effets « jusqu'à la fin de mon tour » tombent.
func finir_tour() -> void:
	var c := acteur()
	if c == null:
		return
	_expirer(c, "fin_tour")
	_verifier_fin()
	if issue.is_empty():
		_tour_suivant()


## Joue tout le combat avec l'IA (combat calculé, tests). Renvoie l'issue.
func jouer_jusqu_a_la_fin() -> String:
	if round == 0:
		commencer()
	var limite := int(reglages.valeur("combat.rounds_max", 100))
	while issue.is_empty():
		if round > limite:
			issue = "interrompu"
			break
		jouer_ia(acteur())
	return issue


## Vrai si c'est au joueur de décider pour cette créature (combat joué, D2) : ses héros,
## sauf s'ils fuient.
func controle_par_joueur(c: Combattant) -> bool:
	return c != null and c.camp == Combattant.JOUEUR and not c.en_fuite


## Fait jouer l'IA jusqu'au prochain tour d'un héros du joueur (ou la fin du combat).
func avancer_jusqu_au_joueur() -> void:
	if round == 0:
		commencer()
	var limite := int(reglages.valeur("combat.rounds_max", 100))
	while issue.is_empty() and not controle_par_joueur(acteur()):
		if round > limite:
			issue = "interrompu"
			break
		jouer_ia(acteur())


## Applique une décision du joueur pour l'acteur : {"type": "deplacer", "case": [x, y]},
## {"type": "attaquer", "cible": id, "attaque": i}, {"type": "capacite", "id": …, "bonus": bool},
## {"type": "finir"} ou {"type": "ia"} (l'IA joue ce tour). "" si elle est jouée, sinon la raison.
## Le combat joué au clic et son rejeu passent tous deux par ici : même seed, mêmes décisions,
## même combat.
func appliquer_decision(decision: Dictionary) -> String:
	var c := acteur()
	if not controle_par_joueur(c):
		return "Ce n'est pas le tour d'un héros."
	var raison := ""
	match str(decision.get("type", "")):
		"deplacer":
			var case_visee: Array = decision.get("case", [])
			if case_visee.size() != 2:
				return "Case invalide."
			raison = deplacer(c, Vector2i(int(case_visee[0]), int(case_visee[1])))
		"attaquer":
			var cible: Combattant = null
			for autre in combattants:
				if autre.id == str(decision.get("cible", "")):
					cible = autre
			raison = attaquer(c, cible, int(decision.get("attaque", 0)))
		"capacite":
			if decision.has("cible"):
				var visee: Combattant = null
				for autre in combattants:
					if autre.id == str(decision["cible"]):
						visee = autre
				raison = manoeuvre(c, StringName(str(decision.get("id", ""))), visee, str(decision.get("option", "pousser")))
			else:
				raison = utiliser_capacite(c, StringName(str(decision.get("id", ""))), bool(decision.get("bonus", false)))
		"sort":
			var case_sort: Array = decision.get("case", [])
			if case_sort.size() != 2:
				return "Case invalide."
			raison = lancer_sort(c, StringName(str(decision.get("id", ""))), Vector2i(int(case_sort[0]), int(case_sort[1])))
		"reveiller":
			raison = reveiller(c, _par_id(str(decision.get("cible", ""))))
		"finir":
			finir_tour()
		"ia":
			jouer_ia(c)
		_:
			return "Décision inconnue."
	if raison.is_empty() and issue.is_empty() and acteur() == c and not c.est_debout():
		# Tombé pendant son propre tour (attaque d'opportunité) : le tour s'arrête.
		finir_tour()
	return raison


func est_fini() -> bool:
	return not issue.is_empty()


func _tour_suivant() -> void:
	while issue.is_empty():
		index_tour += 1
		if index_tour >= ordre.size():
			index_tour = 0
			round += 1
			evenement.emit(&"nouveau_round", {"round": round})
		var c := ordre[index_tour]
		if not c.est_present():
			continue
		if _commencer_tour(c):
			return
		_expirer(c, "fin_tour")
		_verifier_fin()


## Prépare le tour de c. Faux si c ne peut pas jouer ce tour (à terre, surpris…).
# --- Sorts à mana (recette par défaut des fiches Sort) ------------------------------------

func sort_de(c: Combattant, id_sort: StringName) -> FicheData:
	for fiche in c.sorts:
		if fiche.identifiant == id_sort:
			return fiche
	return null


## Les cases touchées par ce sort lancé vers « case_visee » : cône, cube et ligne partent
## du lanceur vers la case ; sphère et cylindre se centrent sur la case ; sans zone, la case.
func cases_du_sort(c: Combattant, fiche: FicheData, case_visee: Vector2i) -> Array[Vector2i]:
	var forme := str(fiche.valeur("forme_zone", ""))
	var taille := int(fiche.valeur("zone", 0))
	if forme.is_empty() or taille <= 0:
		return [case_visee] as Array[Vector2i]
	var ecart := case_visee - c.case
	match forme:
		"cone", "ligne", "mur":
			return grille.cases_de_zone(forme, c.case, taille, ecart)
		"cube":
			if int(fiche.valeur("portee", 0)) <= 0:
				return grille.cases_de_zone(forme, c.case, taille, Vector2i(signi(ecart.x), signi(ecart.y)))
			return grille.cases_de_zone(forme, case_visee, taille, Vector2i.ZERO)
	return grille.cases_de_zone(forme, case_visee, taille, Vector2i.ZERO)


## "" si c peut lancer ce sort vers cette case maintenant, sinon la raison.
func raison_sort(c: Combattant, id_sort: StringName, case_visee: Vector2i) -> String:
	if c != acteur():
		return "Ce n'est pas son tour."
	var fiche := sort_de(c, id_sort)
	if fiche == null:
		return "Sort inconnu."
	if str(fiche.valeur("type_action", "")) == "reaction":
		return "%s se lance en réaction, quand on est touché." % fiche.nom
	if _action_du_sort(fiche) == "action_bonus":
		if c.actions_bonus <= 0:
			return "Plus d'action bonus ce tour."
	elif c.actions <= 0:
		return "Plus d'action ce tour."
	var niveau := int(fiche.valeur("niveau", 1))
	if niveau > c.sort_max:
		return "Sort de niveau %d : pas encore à sa portée." % niveau
	if c.mana < Mana.cout(niveau, reglages):
		return "Pas assez de mana (%d sur %d)." % [c.mana, Mana.cout(niveau, reglages)]
	if not grille.contient(case_visee):
		return "Case hors du plan."
	var portee := int(fiche.valeur("portee", 0))
	var forme := str(fiche.valeur("forme_zone", ""))
	var depuis_soi := forme in ["cone", "ligne", "mur"] or (forme == "cube" and portee <= 0)
	if depuis_soi:
		if case_visee == c.case:
			return "Choisis une direction."
		return ""
	if grille.distance(c.case, case_visee) > maxi(portee, 1 if _sort_de_protection(fiche) else 0):
		return "Hors de portée (%d cases)." % portee
	if not grille.ligne_de_vue(c.case, case_visee):
		return "Hors de vue."
	if forme.is_empty() or int(fiche.valeur("zone", 0)) <= 0:
		var cible := occupant(case_visee)
		var sur_soi_permis := _sort_de_protection(fiche)
		if str(fiche.valeur("cible", "")) == "soi":
			return "" if cible == c else "%s se lance sur soi : clique sur toi-même." % fiche.nom
		if cible == null or (cible == c and not sur_soi_permis):
			return "Il faut viser une créature."
		if sur_soi_permis and cible.camp != c.camp:
			return "%s se lance sur soi ou un allié." % fiche.nom
		if fiche.identifiant == &"sorts-armure-de-mage" and (not cible.sans_armure or cible.armure_de_mage):
			return "%s porte déjà une armure." % cible.nom
	return ""


## Lance un sort ([02], recette par défaut) : « automatique » touche sans jet (Projectile
## magique : dard par dard, le surplus passe à l'ennemi le plus proche, Proposé (provisoire)) ; « sauvegarde » : chaque créature
## de la zone sauvegarde contre DD 8 + maîtrise + caractéristique d'incantation, moitié des
## dégâts si réussi quand la fiche le dit, état infligé si raté. Les dégâts sont tirés une
## fois pour toute la zone (D&D). Coûte l'action et le mana du niveau du sort.
func lancer_sort(c: Combattant, id_sort: StringName, case_visee: Vector2i) -> String:
	var raison := raison_sort(c, id_sort, case_visee)
	if not raison.is_empty():
		return raison
	var fiche := sort_de(c, id_sort)
	var cout := Mana.cout(int(fiche.valeur("niveau", 1)), reglages)
	if _action_du_sort(fiche) == "action_bonus":
		c.actions_bonus -= 1
	else:
		c.actions -= 1
	c.mana -= cout
	_noter("%s lance %s (%d mana, reste %d)." % [c.nom, fiche.nom, cout, c.mana])
	c.cache = 0
	if bool(fiche.valeur("concentration", false)):
		# Un seul sort de concentration à la fois (D&D).
		finir_concentration(c)
		c.concentration = id_sort
	var des: Dictionary = fiche.valeur("des", {})
	var degats := flux.des(int(des.get("nombre", 0)), int(des.get("faces", 1)), int(des.get("bonus", 0))) \
		if int(des.get("nombre", 0)) > 0 else 0
	var type_degats := str(fiche.valeur("degats_type", "force"))
	var cases := cases_du_sort(c, fiche, case_visee)
	var touches: Array[Combattant] = []
	for autre in combattants:
		if not autre.est_present() or (autre == c and str(fiche.valeur("forme_zone", "")) != "sphere"):
			continue
		for case_prise in empreinte(autre.case, autre.taille):
			if cases.has(case_prise):
				touches.append(autre)
				break
	var dards := _dards(fiche)
	match str(fiche.valeur("resolution", "")):
		"automatique" when fiche.identifiant == &"sorts-image-miroir":
			c.images_miroir = 3
			_noter("%s : 3 doubles illusoires." % c.nom)
		"automatique" when _sort_de_protection(fiche):
			var protege := occupant(case_visee)
			if protege and fiche.identifiant == &"sorts-armure-de-mage":
				if protege.revetir_armure_de_mage():
					_noter("%s : CA %d jusqu'au crépuscule." % [protege.nom, protege.ca()])
			elif not _lancer_soin_ou_renfort(c, fiche, case_visee):
				_noter("%s : effet pas encore joué." % fiche.nom)
		"automatique" when not dards.is_empty() and touches.size() == 1:
			_lancer_les_dards(c, fiche, touches[0], dards)
		"automatique":
			for cible in touches:
				infliger_degats(cible, degats, type_degats, false, c)
		"attaque" when touches.size() == 1:
			_attaques_de_sort(c, fiche, touches[0], degats)
		"sauvegarde":
			var dd := 8 + c.maitrise + c.modificateur_de(c.carac_incantation)
			var stat := str(fiche.valeur("sauvegarde_stat", "dexterite"))
			_ajouter_les_cibles(c, fiche, case_visee, touches)
			for cible in touches:
				var chance := RegleReussite.chance(cible.bonus_sauvegarde(stat), dd,
					_avantage_esprit_libre(cible, c, str(fiche.valeur("etat_inflige", ""))))
				if not _etat_en_deux_temps(fiche).is_empty() and _ne_dort_pas(cible):
					_noter("%s ne dort pas : Sommeil n'a pas d'effet." % cible.nom)
					continue
				var reussie := flux.reussite(chance)
				_noter("%s : sauvegarde de %s DD %d (%d %%) %s." % [cible.nom, stat, dd, chance, "réussie" if reussie else "ratée"])
				# Tour de magie puissant (Évocation, D&D 2024) : un tour de magie fait la moitié des dégâts
				# sur une sauvegarde réussie.
				var moitie := bool(fiche.valeur("moitie_si_reussite", false)) or (int(fiche.valeur("niveau", 1)) == 0 \
					and c.capacite(&"capacites-evocation-tour-de-magie-puissant") != null)
				var montant := degats / 2 if reussie and moitie else (0 if reussie else degats)
				if reussie:
					_dire(cible, "Résiste")
				if montant > 0:
					infliger_degats(cible, montant, type_degats, false, c)
				var etat := str(fiche.valeur("etat_inflige", ""))
				var en_deux_temps := _etat_en_deux_temps(fiche)
				if not reussie and not en_deux_temps.is_empty() and cible.est_present():
					# Sommeil (D&D 2024) : neutralisé jusqu'à la fin de son prochain tour, puis
					# nouvelle sauvegarde ; ratée, il s'endort.
					var puis: Dictionary = en_deux_temps.get("puis", {})
					cible.etats[StringName(str(en_deux_temps.get("etat", "etats-neutralise")))] = {"source": c.id, "round": round,
						"origine": String(id_sort), "puis": {"stat": str((puis.get("sauvegarde", {}) as Dictionary).get("stat", stat)),
						"dd": dd, "etat": str((puis.get("si_echec", {}) as Dictionary).get("etat", "etats-inconscient")),
						"jusqu_au_round": round + int(fiche.valeur("duree", 10))}}
					_noter("%s : neutralisé." % cible.nom)
				elif not reussie and not etat.is_empty() and cible.est_present():
					cible.etats[StringName(etat)] = {"source": c.id, "round": round, "origine": String(id_sort)}
				if not reussie and cible.est_present():
					_malefices_du_sort(c, fiche, cible)
				# Briques « deplacement » du sort sur une sauvegarde ratée (Vague tonnante : repousse).
				for brique: Dictionary in fiche.valeur("effets", []):
					if brique.get("brique") == "deplacement" and str(brique.get("mode", "")) == "pousser" \
							and str(brique.get("quand", "si_echec")) == "si_echec" and not reussie and cible.est_present():
						pousser(c, cible, int(brique.get("cases", 1)))
		_:
			_noter("%s : effet pas encore joué." % fiche.nom)
	evenement.emit(&"sort", {"id": c.id, "sort": String(id_sort), "cases": cases.size(), "touches": touches.size(),
		"cibles": touches.map(func(x: Combattant) -> String: return x.id), "type": type_degats})
	_verifier_fin()
	return ""


## Sort à sauvegarde sur plusieurs créatures (Fléau : 3 au plus, « cibles_max ») : les ennemis
## debout les plus proches de la case visée, à portée du lanceur.
func _ajouter_les_cibles(c: Combattant, fiche: FicheData, case_visee: Vector2i, touches: Array[Combattant]) -> void:
	var maximum := int(fiche.valeur("cibles_max", 1))
	if maximum <= 1 or str(fiche.valeur("cible", "")) != "plusieurs":
		return
	var autres := ennemis_de(c).filter(func(x: Combattant) -> bool: return x.est_debout() and not touches.has(x) \
		and grille.distance(c.case, x.case) <= int(fiche.valeur("portee", 6)))
	autres.sort_custom(func(a: Combattant, b: Combattant) -> bool: return grille.distance(a.case, case_visee) < grille.distance(b.case, case_visee))
	for x: Combattant in autres:
		if touches.size() < maximum:
			touches.append(x)


## Effets d'un sort à sauvegarde ratée : ses briques « modificateur » (Fléau : −1d4 aux attaques
## et aux sauvegardes, jusqu'à la fin de la concentration) et Injonction (« Rampe ! » : à terre
## et son prochain tour perdu ; Proposé (provisoire), fil [06] : seul ordre joué).
func _malefices_du_sort(c: Combattant, fiche: FicheData, cible: Combattant) -> void:
	for b: Dictionary in fiche.valeur("effets", []):
		if b.get("brique") == "modificateur" and str(b.get("quand", "")) == "si_echec":
			cible.modificateurs.append({"nom": b.get("nom", fiche.nom), "chiffre": b.get("chiffre", ""),
				"valeur": _valeur_de_modificateur(b.get("valeur")), "condition": b.get("condition", []),
				"fin": "concentration" if bool(fiche.valeur("concentration", false)) else "debut_tour",
				"proprietaire": c.id, "origine": String(fiche.identifiant)})
	if fiche.identifiant == &"sorts-fleau":
		_noter("%s est frappé par le Fléau." % cible.nom)
	elif fiche.identifiant == &"sorts-injonction" and cible.pv > 0:
		if not cible.immunites_etats.has("etats-a-terre"):
			cible.etats[&"etats-a-terre"] = {"source": c.id, "round": round}
		cible.etats[&"etats-commande"] = {"source": c.id, "round": round, "origine": "sorts-injonction"}
		_noter("%s obéit : « Rampe ! »" % cible.nom)


## La brique d'état d'un sort qui agit en deux temps (Sommeil), ou {}.
static func _etat_en_deux_temps(fiche: FicheData) -> Dictionary:
	for brique: Dictionary in fiche.valeur("effets", []):
		if brique.get("brique") == "etat" and brique.has("puis"):
			return brique
	return {}


## Les créatures qui ne dorment pas réussissent d'office (D&D 2024 : elfes, morts-vivants,
## créatures artificielles ; Proposé (provisoire) : lu sur le type et l'espèce).
func _ne_dort_pas(c: Combattant) -> bool:
	if c.type_creature in ["mort_vivant", "artificiel"]:
		return true
	return c.est_personnage and c.personnage and String(c.personnage.espece).contains("elfe")


## Fin du tour d'une créature : le Sommeil passe au second temps, ou cesse (durée, lanceur
## tombé). Un dormeur se réveille aussi quand il subit des dégâts (infliger_degats).
func _sommeil_fin_de_tour(c: Combattant) -> void:
	for id_etat: StringName in c.etats.keys():
		var info: Dictionary = c.etats[id_etat]
		if info.has("puis"):
			c.etats.erase(id_etat)
			var puis: Dictionary = info["puis"]
			var reussie := flux.reussite(RegleReussite.chance(c.bonus_sauvegarde(str(puis["stat"])), int(puis["dd"])))
			_noter("%s : sauvegarde de %s DD %d %s." % [c.nom, puis["stat"], int(puis["dd"]), "réussie" if reussie else "ratée"])
			if not reussie and c.est_present() and c.pv > 0:
				c.etats[StringName(str(puis["etat"]))] = {"source": info["source"], "round": round, "origine": info["origine"],
					"endormi": true, "jusqu_au_round": int(puis["jusqu_au_round"])}
				_noter("%s s'endort." % c.nom)
		elif info.get("endormi", false):
			var lanceur := _par_id(str(info.get("source", "")))
			if round > int(info.get("jusqu_au_round", 0)) or lanceur == null or lanceur.concentration != StringName(str(info.get("origine", ""))):
				c.etats.erase(id_etat)
				_noter("%s se réveille." % c.nom)


## Le lanceur cesse de se concentrer : les effets de son sort de concentration tombent
## (dormeurs réveillés, neutralisés libérés).
func finir_concentration(c: Combattant) -> void:
	if c.concentration == &"":
		return
	var origine := String(c.concentration)
	c.concentration = &""
	if str(c.marque.get("origine", "")) == origine:
		c.marque = {}
	for autre in combattants:
		autre.modificateurs = autre.modificateurs.filter(func(m: Dictionary) -> bool:
			return not (m.get("fin") == "concentration" and m.get("proprietaire") == c.id and m.get("origine") == origine))
	for autre in combattants:
		for id_etat: StringName in autre.etats.keys():
			var info: Dictionary = autre.etats[id_etat]
			if str(info.get("source", "")) == c.id and str(info.get("origine", "")) == origine \
					and (info.get("endormi", false) or info.has("puis")):
				autre.etats.erase(id_etat)
				_noter("%s se réveille." % autre.nom)


## Réveiller un dormeur (Sommeil) : un allié au contact, au prix de son action (D&D 2024).
func raison_reveiller(c: Combattant, cible: Combattant) -> String:
	if c != acteur():
		return "Ce n'est pas son tour."
	if c.actions <= 0:
		return "Plus d'action ce tour."
	if cible == null or cible.camp != c.camp or cible == c:
		return "Il faut un allié."
	if not cible.etats.values().any(func(info: Dictionary) -> bool: return info.get("endormi", false)):
		return "%s ne dort pas." % cible.nom
	if not au_contact(c, cible):
		return "Il faut être au contact."
	return ""


func reveiller(c: Combattant, cible: Combattant) -> String:
	var raison := raison_reveiller(c, cible)
	if not raison.is_empty():
		return raison
	c.actions -= 1
	for id_etat: StringName in cible.etats.keys():
		if (cible.etats[id_etat] as Dictionary).get("endormi", false):
			cible.etats.erase(id_etat)
	_noter("%s secoue %s, qui se réveille." % [c.nom, cible.nom])
	return ""


func _par_id(id_combattant: String) -> Combattant:
	for x in combattants:
		if x.id == id_combattant:
			return x
	return null


## Bouclier ([02] fiche Sort ; D&D) : réaction, +5 CA et immunité à Projectile magique
## jusqu'au début de son prochain tour.
func peut_lancer_bouclier(c: Combattant) -> bool:
	if not c.est_debout() or not c.reaction:
		return false
	for fiche in c.sorts:
		if fiche.identifiant == &"sorts-bouclier":
			var niveau := int(fiche.valeur("niveau", 1))
			return niveau <= c.sort_max and c.mana >= Mana.cout(niveau, reglages)
	return false


func _lancer_bouclier(c: Combattant) -> void:
	var cout := Mana.cout(1, reglages)
	c.reaction = false
	c.mana -= cout
	c.cache = 0
	for chiffre_valeur in [["ca", 5], ["immunite", "projectile_magique"]]:
		c.modificateurs.append({"nom": "Bouclier", "chiffre": chiffre_valeur[0], "valeur": chiffre_valeur[1],
			"fin": "debut_tour", "proprietaire": c.id, "origine": "sorts-bouclier"})
	_noter("%s lance Bouclier en réaction (%d mana, reste %d)." % [c.nom, cout, c.mana])


## Un sort qui se lance sur soi ou un allié : protection sans dégâts (Armure de mage,
## Bouclier de la foi), soin (Soins, Mot de guérison), renfort de groupe (Bénédiction).
static func _sort_de_protection(fiche: FicheData) -> bool:
	if _sort_de_soin(fiche):
		return true
	return int((fiche.valeur("des", {}) as Dictionary).get("nombre", 0)) <= 0 and str(fiche.valeur("resolution", "")) == "automatique" \
		and str(fiche.valeur("cible", "")) in ["une_creature", "plusieurs"]


static func _sort_de_soin(fiche: FicheData) -> bool:
	return str(fiche.valeur("degats_type", "")) == "soin"


## Le type d'action d'un sort (recettes de [02] : « action_bonus » pour Mot de guérison,
## Bouclier de la foi, Marque du chasseur).
static func _action_du_sort(fiche: FicheData) -> String:
	return str(fiche.valeur("type_action", "action"))


## Un modificateur de sort à dés (« +1d4 » de Bénédiction) compte pour sa moyenne arrondie
## (Proposé (provisoire), fil [06] : le moteur additionne des nombres).
static func _valeur_de_modificateur(valeur: Variant) -> Variant:
	if valeur is String and (valeur as String).contains("d"):
		var signe := -1 if (valeur as String).begins_with("-") else 1
		var texte := (valeur as String).trim_prefix("+").trim_prefix("-")
		var nombre := maxi(1, texte.get_slice("d", 0).to_int())
		return signe * roundi(nombre * (texte.get_slice("d", 1).to_int() + 1) / 2.0)
	return valeur


## Soins et renforts : soin = dés + caractéristique d'incantation (D&D) ; renfort = les
## briques « modificateur » du sort sur la cible (et jusqu'à « cibles_max » alliés à portée
## de la case visée, le lanceur compris), retirées quand la concentration cesse.
func _lancer_soin_ou_renfort(c: Combattant, fiche: FicheData, case_visee: Vector2i) -> bool:
	var cible := occupant(case_visee)
	if cible == null:
		return false
	if fiche.identifiant == &"sorts-aide":
		_lancer_aide(c, fiche, cible, case_visee)
		return true
	if fiche.identifiant == &"sorts-restauration-partielle":
		_lancer_restauration_partielle(c, fiche, cible)
		return true
	if _sort_de_soin(fiche):
		var des: Dictionary = fiche.valeur("des", {})
		# Disciple de la vie (Domaine de la Vie) : + 2 + niveau du sort pour un sort de soin de niveau 1 ou plus.
		var disciple := 2 + int(fiche.valeur("niveau", 1)) if int(fiche.valeur("niveau", 1)) >= 1 \
			and c.capacite(&"capacites-vie-disciple-de-la-vie") != null else 0
		soigner(cible, flux.des(int(des.get("nombre", 0)), int(des.get("faces", 1)), int(des.get("bonus", 0))) + c.modificateur_de(c.carac_incantation) + disciple)
		return true
	var briques := (fiche.valeur("effets", []) as Array).filter(func(b: Dictionary) -> bool: return b.get("brique") == "modificateur")
	if briques.is_empty():
		return false
	var cibles: Array[Combattant] = [cible]
	var maximum := int(fiche.valeur("cibles_max", 1))
	if maximum > 1:
		var autres := allies_de(c).filter(func(x: Combattant) -> bool: return x != cible and x.est_present() \
			and grille.distance(c.case, x.case) <= int(fiche.valeur("portee", 6)))
		autres.sort_custom(func(a: Combattant, b: Combattant) -> bool: return grille.distance(a.case, case_visee) < grille.distance(b.case, case_visee))
		for x in autres:
			if cibles.size() < maximum:
				cibles.append(x)
	for x in cibles:
		for b: Dictionary in briques:
			x.modificateurs.append({"nom": b.get("nom", fiche.nom), "chiffre": b.get("chiffre", ""),
				"valeur": _valeur_de_modificateur(b.get("valeur")), "condition": b.get("condition", []),
				"fin": "concentration" if bool(fiche.valeur("concentration", false)) else "permanent",
				"proprietaire": c.id, "origine": String(fiche.identifiant)})
		_noter("%s : %s." % [x.nom, fiche.nom])
	return true


## Aide (recette sorts-aide de [02]) : jusqu'à 3 alliés à portée (le lanceur compris) gagnent
## 5 PV max et 5 PV, pour ce combat. Un allié déjà aidé ne cumule pas.
func _lancer_aide(c: Combattant, fiche: FicheData, cible: Combattant, case_visee: Vector2i) -> void:
	var cibles: Array[Combattant] = [cible]
	var autres := allies_de(c).filter(func(x: Combattant) -> bool: return x != cible and x.est_present() \
		and grille.distance(c.case, x.case) <= int(fiche.valeur("portee", 6)))
	if c != cible and not autres.has(c):
		autres.append(c)
	autres.sort_custom(func(a: Combattant, b: Combattant) -> bool: return grille.distance(a.case, case_visee) < grille.distance(b.case, case_visee))
	for x: Combattant in autres:
		if cibles.size() < int(fiche.valeur("cibles_max", 3)):
			cibles.append(x)
	for x in cibles:
		if x.pv_max_aide > 0:
			continue
		x.pv_max_aide = 5
		x.pv_max += 5
		x.pv += 5
		_noter("%s : Aide, +5 PV max." % x.nom)


## Restauration partielle (SRD 5.2, Proposé (provisoire), fil [06]) : retire à la cible le premier
## de ces états : aveuglé, assourdi, charmé, empoisonné, paralysé.
const ETATS_RESTAURES: Array[StringName] = [&"etats-paralyse", &"etats-aveugle", &"etats-charme", &"etats-empoisonne", &"etats-assourdi"]


func _lancer_restauration_partielle(c: Combattant, fiche: FicheData, cible: Combattant) -> void:
	for etat in ETATS_RESTAURES:
		if cible.etats.has(etat):
			cible.etats.erase(etat)
			_noter("%s : %s n'est plus %s." % [fiche.nom, cible.nom, catalogue.fiche(etat).nom.to_lower() if catalogue.a(etat) else String(etat)])
			return
	_noter("%s : %s n'avait rien à guérir." % [fiche.nom, cible.nom])


## Sort à jet d'attaque (Rayon ardent, Flèche acide) : maîtrise + caractéristique
## d'incantation contre la CA ; plusieurs rayons pour certains sorts (réglage
## « sorts.rayons »), le surplus passe à l'ennemi debout le plus proche quand la cible tombe.
func _attaques_de_sort(c: Combattant, fiche: FicheData, cible: Combattant, degats_tires: int) -> void:
	var rayons := int((reglages.valeur("sorts.rayons", {}) as Dictionary).get(String(fiche.identifiant), 1))
	var des: Dictionary = fiche.valeur("des", {})
	var attaque := {"nom": fiche.nom, "bonus": c.maitrise + c.modificateur_de(c.carac_incantation),
		"des": Vector3i(int(des.get("nombre", 1)), int(des.get("faces", 6)), int(des.get("bonus", 0))),
		"portee": int(fiche.valeur("portee", 24)), "type": str(fiche.valeur("degats_type", "force")), "qualite": ""}
	var visee := cible
	for i in rayons:
		if not visee.est_present() or visee.pv <= 0:
			var autres := ennemis_de(c).filter(func(e: Combattant) -> bool: return e.est_debout() and _peut_viser(c, e, attaque))
			if autres.is_empty():
				break
			visee = _plus_proche(c, autres)
		if rayons == 1:
			# Les dés déjà tirés pour le sort servent au seul rayon.
			var chance := chance_de_toucher(c, visee, attaque)
			if flux.reussite(chance):
				_noter("%s touche %s (%s, %d %%) : %d dégâts." % [c.nom, visee.nom, fiche.nom, chance, degats_tires])
				infliger_degats(visee, degats_tires, attaque["type"], false, c)
			else:
				_noter("%s rate %s (%s, %d %%)." % [c.nom, visee.nom, fiche.nom, chance])
		else:
			_resoudre_attaque(c, visee, attaque)


## La brique de dégâts répétée et répartie librement d'un sort (Projectile magique), ou {}.
static func _dards(fiche: FicheData) -> Dictionary:
	for brique: Dictionary in fiche.valeur("effets", []):
		if brique.get("brique") == "degats" and int(brique.get("repetitions", 1)) > 1 and bool(brique.get("repartition_libre", false)):
			return brique
	return {}


## Les dards touchent la cible un par un ; ceux qui restent quand elle tombe vont à l'ennemi
## debout le plus proche du lanceur, à portée et en vue (Proposé (provisoire), fil [06] : le joueur ne
## répartit pas encore lui-même).
func _lancer_les_dards(c: Combattant, fiche: FicheData, cible: Combattant, brique: Dictionary) -> void:
	var des: Dictionary = brique.get("des", {})
	var portee := int(fiche.valeur("portee", 24))
	var visee := cible
	for i in int(brique.get("repetitions", 1)):
		if not visee.est_present() or visee.pv <= 0:
			var autres := ennemis_de(c).filter(func(e: Combattant) -> bool:
				return e.est_debout() and grille.distance(c.case, e.case) <= portee and grille.ligne_de_vue(c.case, e.case))
			if autres.is_empty():
				break
			visee = _plus_proche(c, autres)
		if not visee.a_modificateur("immunite", "projectile_magique") and peut_lancer_bouclier(visee):
			_lancer_bouclier(visee)
		if visee.a_modificateur("immunite", "projectile_magique"):
			_noter("Le Bouclier de %s arrête le dard." % visee.nom)
			continue
		var montant := flux.des(int(des.get("nombre", 1)), int(des.get("faces", 4)), int(des.get("bonus", 0)))
		infliger_degats(visee, montant, str(brique.get("type", fiche.valeur("degats_type", "force"))), false, c)


# --- Actions communes visées : Aider, Agripper, Bousculer (D&D 2024) ------------------

const MANOEUVRES: Array[StringName] = [&"capacites-aider", &"capacites-agripper", &"capacites-bousculer"]
## Conduit divin du Clerc : Étincelle divine se joue comme une manœuvre, sur une cible choisie.
const CONDUIT_DIVIN := &"capacites-conduit-divin"
const VISEE_APPLIQUEE := &"capacites-visee-assuree"
const PORTEE_ETINCELLE := 6


## Il reste à c une charge de Conduit divin (Étincelle divine, Clerc D&D 2).
func peut_etinceler(c: Combattant) -> bool:
	return c.capacite(CONDUIT_DIVIN) != null and int(c.ressources.get(String(CONDUIT_DIVIN), 0)) > 0 and c.actions > 0


## "" si c peut lancer Étincelle divine sur la cible (alliée ou ennemie, à 6 cases), sinon la raison.
func raison_etincelle(c: Combattant, cible: Combattant) -> String:
	if c != acteur():
		return "Ce n'est pas son tour."
	if c.capacite(CONDUIT_DIVIN) == null:
		return "Capacité inconnue."
	if int(c.ressources.get(String(CONDUIT_DIVIN), 0)) <= 0:
		return "Plus de Conduit divin."
	if c.actions <= 0:
		return "Plus d'action ce tour."
	if cible == null or not cible.est_present():
		return "Il faut viser une créature."
	if grille.distance(c.case, cible.case) > PORTEE_ETINCELLE:
		return "La cible doit être à %d cases ou moins." % PORTEE_ETINCELLE
	return ""


## Étincelle divine (D&D 2024, recette capacites-conduit-divin#2.1 de [02]) : 1d8 + Sagesse
## (2d8 au niveau D&D 7, 3d8 au 13, 4d8 au 18). Un allié regagne ces PV ; un ennemi subit des
## dégâts radiants (nécrotiques s'il résiste mieux au radiant), sauvegarde de Constitution
## contre DD 8 + maîtrise + Sagesse pour la moitié.
func _etincelle_divine(c: Combattant, cible: Combattant) -> void:
	c.actions -= 1
	var cle := String(CONDUIT_DIVIN)
	c.ressources[cle] = int(c.ressources[cle]) - 1
	var dnd := RegleReussite.niveau_dnd(c.niveau)
	var nombre := 4 if dnd >= 18 else 3 if dnd >= 13 else 2 if dnd >= 7 else 1
	var montant := flux.des(nombre, 8, c.modificateur_de("sagesse"))
	if cible.camp == c.camp:
		_noter("%s lance Étincelle divine sur %s." % [c.nom, cible.nom])
		soigner(cible, maxi(0, montant))
		return
	c.cache = 0
	var dd := 8 + c.maitrise + c.modificateur_de("sagesse")
	var reussie := flux.reussite(RegleReussite.chance(cible.bonus_sauvegarde("constitution"), dd))
	_noter("%s lance Étincelle divine sur %s : sauvegarde de constitution DD %d %s." % [c.nom, cible.nom, dd,
		"réussie" if reussie else "ratée"])
	if reussie:
		montant /= 2
	var type_degats := "radiant"
	if cible.degats_apres_resistance(10, "necrotique") > cible.degats_apres_resistance(10, "radiant"):
		type_degats = "necrotique"
	infliger_degats(cible, maxi(0, montant), type_degats, false, c)


## "" si c peut faire cette manœuvre contre la cible maintenant, sinon la raison.
func raison_manoeuvre(c: Combattant, id_capacite: StringName, cible: Combattant) -> String:
	if c != acteur():
		return "Ce n'est pas son tour."
	if id_capacite == CONDUIT_DIVIN:
		return raison_etincelle(c, cible)
	if not MANOEUVRES.has(id_capacite):
		return "Capacité inconnue."
	if c.actions <= 0:
		return "Plus d'action ce tour."
	if cible == null or cible.camp == c.camp or not cible.est_present():
		return "Il faut viser un ennemi."
	if not au_contact(c, cible):
		return "La cible doit être au contact."
	if id_capacite != &"capacites-aider" and cible.taille > c.taille + 1:
		return "La cible est trop grande."
	if id_capacite == &"capacites-agripper" and cible.immunites_etats.has("etats-agrippe"):
		return "La cible ne peut pas être agrippée."
	return ""


## Aider, Agripper ou Bousculer une cible au contact (coûte l'action). Agripper et Bousculer :
## sauvegarde de Force ou de Dextérité (la meilleure) contre DD 8 + Force + maîtrise.
## option de Bousculer : « pousser » (1 case) ou « a_terre ».
func manoeuvre(c: Combattant, id_capacite: StringName, cible: Combattant, option: String = "pousser") -> String:
	var raison := raison_manoeuvre(c, id_capacite, cible)
	if not raison.is_empty():
		return raison
	if id_capacite == CONDUIT_DIVIN:
		_etincelle_divine(c, cible)
		return ""
	c.actions -= 1
	var fiche := catalogue.fiche(id_capacite)
	if id_capacite == &"capacites-aider":
		cible.modificateurs.append({"nom": "Aide", "chiffre": "aide_contre", "camp": c.camp, "valeur": true,
			"fin": "debut_tour", "proprietaire": c.id, "origine": String(id_capacite)})
		_noter("%s aide contre %s." % [c.nom, cible.nom])
		return ""
	c.cache = 0
	var dd := 8 + c.modificateur_de("force") + c.maitrise
	var bonus := maxi(cible.bonus_sauvegarde("force"), cible.bonus_sauvegarde("dexterite"))
	var chance := RegleReussite.chance(bonus, dd)
	var resiste := flux.reussite(chance)
	_noter("%s tente %s contre %s : sauvegarde DD %d (%d %%) %s." % [c.nom, fiche.nom if fiche else "une manœuvre",
		cible.nom, dd, chance, "réussie" if resiste else "ratée"])
	if resiste:
		return ""
	if id_capacite == &"capacites-agripper":
		cible.etats[&"etats-agrippe"] = {"source": c.id, "round": round, "origine": String(id_capacite)}
		_noter("%s est agrippé." % cible.nom)
	elif option == "a_terre":
		cible.etats[&"etats-a-terre"] = {"source": c.id, "round": round, "origine": String(id_capacite)}
		_noter("%s tombe à terre." % cible.nom)
	else:
		pousser(c, cible, 1)
	return ""


## Une case de la créature est une fosse.
func _dans_une_fosse(coin: Vector2i, taille: int) -> bool:
	var g := grille as GrilleCarree
	return g != null and Combat.empreinte(coin, taille).any(func(x: Vector2i) -> bool: return g.decor.get(x, &"") == GrilleCarree.FOSSE)


## Tomber dans une fosse (Proposé (provisoire), fil [06] ; D&D : 1d6 par 3 m de chute) : 1d6
## contondants, à terre, fin du déplacement.
func _tomber(c: Combattant) -> void:
	_noter("%s tombe dans une fosse." % c.nom)
	c.deplacement = 0
	infliger_degats(c, flux.des(1, 6), "contondant", false, null)
	if c.est_present() and not c.immunites_etats.has("etats-a-terre"):
		c.etats[&"etats-a-terre"] = {"source": "", "round": round, "origine": "fosse"}


## Repousse la cible d'au plus « cases » cases, en s'éloignant de la source ; elle s'arrête
## devant un obstacle, une autre créature ou le bord. Renvoie les cases parcourues.
func pousser(source: Combattant, cible: Combattant, cases: int) -> int:
	var direction := Vector2i(signi(cible.case.x - source.case.x), signi(cible.case.y - source.case.y))
	var faites := 0
	while faites < cases and direction != Vector2i.ZERO:
		var arrivee := cible.case + direction
		var libre := true
		for case_prise in empreinte(arrivee, cible.taille):
			var autre := occupant(case_prise)
			if not grille.contient(case_prise) or (grille is GrilleCarree and not (grille as GrilleCarree).est_franchissable(case_prise)) \
					or (autre != null and autre != cible):
				libre = false
		if not libre:
			break
		var dans_une_fosse := _dans_une_fosse(cible.case, cible.taille)
		cible.case = arrivee
		faites += 1
		if not dans_une_fosse and _dans_une_fosse(cible.case, cible.taille):
			_tomber(cible)
			break
	if faites > 0:
		_noter("%s est repoussé de %d case(s)." % [cible.nom, faites])
		evenement.emit(&"deplacement", {"id": cible.id, "case": cible.case})
		_verifier_les_prises()
		_verifier_les_cachettes()
	else:
		_noter("%s ne peut pas reculer." % cible.nom)
	return faites


## Une prise cesse quand celui qui agrippe tombe ou s'éloigne (Proposé (provisoire) : il ne traîne
## pas sa prise en se déplaçant).
func _verifier_les_prises() -> void:
	for c in combattants:
		if not c.a_etat(&"etats-agrippe"):
			continue
		var source_id := str(c.etats[&"etats-agrippe"].get("source", ""))
		var source: Combattant = null
		for autre in combattants:
			if autre.id == source_id:
				source = autre
		if source == null or not source.est_debout() or not c.est_present() or distance_entre(source, c) > 1:
			c.etats.erase(&"etats-agrippe")
			_noter("%s n'est plus agrippé." % c.nom)


func _commencer_tour(c: Combattant) -> bool:
	c.attaques_restantes = 0
	c.actions = 1
	c.actions_bonus = 1
	c.reaction = true
	c.deja_ce_tour = {}
	c.deplacement = c.vitesse()
	_expirer(c, "debut_tour")
	_verifier_les_prises()
	_verifier_les_cachettes()
	# Recharge 5-6 des pouvoirs qui en ont une (toile de l'araignée).
	for cle: String in c.ressources.keys():
		if c.ressources[cle] == 0 and _a_recharge_5_6(c, cle) and flux.de(6) >= 5:
			c.ressources[cle] = 1
	_recharger_les_pouvoirs(c)
	c.case_debut_tour = c.case
	# Début de mon tour (Régénération du troll : pas si acide ou feu depuis son dernier tour).
	if c.est_present() and c.pv > 0:
		_declencher(c, "debut_de_mon_tour", c, {}, {})
	c.types_subis = {}
	if c.surpris:
		c.surpris = false
		_noter("%s est surpris et ne joue pas." % c.nom)
		return false
	if c.est_personnage and c.pv <= 0:
		# Mort rare ([02], variante R5) : pas de jet pendant le combat, le héros à terre
		# reste inconscient et stable ; seuls les coups reçus à terre comptent.
		if not mort_rare():
			_jet_contre_la_mort(c)
		return false
	if not c.est_debout():
		return false
	if c.a_etat(&"etats-paralyse"):
		_noter("%s est paralysé." % c.nom)
		return false
	if c.a_etat(&"etats-commande"):
		# Injonction : il rampe et finit son tour.
		c.etats.erase(&"etats-commande")
		_noter("%s rampe et perd son tour (Injonction)." % c.nom)
		return false
	if _suivre_le_charme(c):
		return false
	if c.a_etat(&"etats-a-terre"):
		# Se relever coûte la moitié du déplacement (D&D).
		c.etats.erase(&"etats-a-terre")
		c.deplacement = c.vitesse() / 2
	evenement.emit(&"debut_tour", {"id": c.id, "round": round})
	return true


## Recharge des pouvoirs des recettes de [02] : « 5-6 » (Souffle) ou « 6 » (Jet d'acide).
func _recharger_les_pouvoirs(c: Combattant) -> void:
	for fiche in c.capacites:
		var cle := String(fiche.identifiant)
		var recharge := str(fiche.valeur("recharge", ""))
		if not c.ressources.has(cle) or int(c.ressources[cle]) > 0 or not recharge in ["5-6", "6"]:
			continue
		if flux.de(6) >= (5 if recharge == "5-6" else 6):
			c.ressources[cle] = 1
			_noter("%s peut de nouveau utiliser %s." % [c.nom, fiche.nom])


## Charmé par un chant (harpie) : il marche vers la chanteuse et ne fait rien d'autre. Vrai
## si le charme a pris son tour. Le charme tombe si la chanteuse n'est plus là.
func _suivre_le_charme(c: Combattant) -> bool:
	for id_etat: StringName in c.etats.keys():
		var etat: Dictionary = c.etats[id_etat]
		if not etat.has("attire_vers"):
			continue
		var source := _par_id(str(etat["attire_vers"]))
		if source == null or not source.est_debout():
			c.etats.erase(id_etat)
			continue
		_noter("%s, charmé, marche vers %s." % [c.nom, source.nom])
		if not au_contact(c, source):
			_s_approcher(c, source, 1)
		return true
	return false


func _a_recharge_5_6(c: Combattant, cle: String) -> bool:
	if c.fiche_id == &"":
		return false
	var fiche := catalogue.fiche(c.fiche_id)
	return fiche != null and str((fiche.valeur("recharges", {}) as Dictionary).get(cle, "")) == "recharge_5_6"


## La règle de mort ([02], réglage « combat.letalite ») : « jets_contre_la_mort » (D&D,
## par défaut) ou « mort_rare » (variante R5 : pas de jet en combat, laissé pour mort après
## une défaite, coup massif seulement à 2 × PV max). La carte létalité attend Alexandre.
func mort_rare() -> bool:
	return str(reglages.valeur("combat.letalite", "jets_contre_la_mort")) == "mort_rare"


func _jet_contre_la_mort(c: Combattant) -> void:
	if c.stable or c.mort:
		return
	var tient := flux.reussite(int(reglages.valeur("combat.chance_jet_contre_la_mort", 55)))
	if tient:
		c.jets_reussis += 1
	else:
		c.jets_rates += 1
	_noter("%s lutte contre la mort : %d réussite(s), %d échec(s)." % [c.nom, c.jets_reussis, c.jets_rates])
	_dire(c, "Il s'accroche (%d/3)" % c.jets_reussis if tient else "Il faiblit (%d/3)" % c.jets_rates, "bien" if tient else "mal")
	if c.jets_reussis >= 3:
		c.stable = true
		_noter("%s est stabilisé." % c.nom)
	elif c.jets_rates >= 3:
		_mourir(c, "Mort de ses blessures")


# --- Lecture du plan ---------------------------------------------------------

func occupant(case: Vector2i) -> Combattant:
	for c in combattants:
		if c.est_present() and _dans_empreinte(case, c.case, c.taille):
			return c
	return null


## Les cases d'une créature dont le coin haut-gauche est « coin » : 1 case pour les
## tailles 1 (Très petite à Moyenne), 2 × 2 pour Grande, 3 × 3, 4 × 4 ([02] 2.3).
static func empreinte(coin: Vector2i, taille: int) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for dy in maxi(1, taille):
		for dx in maxi(1, taille):
			liste.append(coin + Vector2i(dx, dy))
	return liste


static func _dans_empreinte(case: Vector2i, coin: Vector2i, taille: int) -> bool:
	var t := maxi(1, taille)
	return case.x >= coin.x and case.y >= coin.y and case.x < coin.x + t and case.y < coin.y + t


## Distance entre deux créatures : de leurs cases les plus proches ([02] 2.3).
func distance_entre(a: Combattant, b: Combattant) -> int:
	return _distance_empreintes(a.case, a.taille, b.case, b.taille)


func _distance_empreintes(coin_a: Vector2i, taille_a: int, coin_b: Vector2i, taille_b: int) -> int:
	if taille_a <= 1 and taille_b <= 1:
		return grille.distance(coin_a, coin_b)
	var meilleure := 1000000
	for case_a in empreinte(coin_a, taille_a):
		for case_b in empreinte(coin_b, taille_b):
			meilleure = mini(meilleure, grille.distance(case_a, case_b))
	return meilleure


## Abri de la cible vue d'une créature posée en « coin » : la meilleure de ses cases
## vers la meilleure case de la cible. Une autre créature sur la ligne donne au moins
## un demi-abri (D&D). Au moins GrillePlan.ABRI_TOTAL : on ne peut pas viser.
func abri_depuis(coin: Vector2i, taille: int, tireur: Combattant, cible: Combattant) -> int:
	var meilleur := 1000000
	var paire := [coin, cible.case]
	for case_a in empreinte(coin, taille):
		for case_b in empreinte(cible.case, cible.taille):
			var valeur := grille.abri(case_a, case_b)
			if valeur < meilleur:
				meilleur = valeur
				paire = [case_a, case_b]
	if meilleur < GrillePlan.DEMI_ABRI:
		for autre in combattants:
			if autre == tireur or autre == cible or not autre.est_present():
				continue
			for case in empreinte(autre.case, autre.taille):
				if grille.gene_la_ligne(paire[0], paire[1], case):
					return GrillePlan.DEMI_ABRI
	return meilleur


func _voit(coin: Vector2i, taille: int, tireur: Combattant, cible: Combattant) -> bool:
	return abri_depuis(coin, taille, tireur, cible) < GrillePlan.ABRI_TOTAL


func _au_bord(coin: Vector2i, taille: int) -> bool:
	return empreinte(coin, taille).any(func(case: Vector2i) -> bool: return grille.est_au_bord(case))


## Coût d'un pas d'une créature : le plus cher de ses cases (−1 si l'une ne passe pas).
func _cout_du_pas(c: Combattant, de: Vector2i, vers: Vector2i, parite: int) -> int:
	if c.taille <= 1:
		return grille.cout_du_pas(de, vers, parite)
	var cout := 0
	for dy in c.taille:
		for dx in c.taille:
			var decalage := Vector2i(dx, dy)
			var cout_case := grille.cout_du_pas(de + decalage, vers + decalage, parite)
			if cout_case < 0:
				return -1
			cout = maxi(cout, cout_case)
	return cout


func ennemis_de(c: Combattant) -> Array[Combattant]:
	var liste: Array[Combattant] = []
	for autre in combattants:
		if autre.camp != c.camp and autre.est_present():
			liste.append(autre)
	return liste


func allies_de(c: Combattant) -> Array[Combattant]:
	var liste: Array[Combattant] = []
	for autre in combattants:
		if autre != c and autre.camp == c.camp and autre.est_present():
			liste.append(autre)
	return liste


func au_contact(a: Combattant, b: Combattant) -> bool:
	return distance_entre(a, b) <= 1


func ennemis_debout_au_contact(c: Combattant) -> Array[Combattant]:
	return ennemis_de(c).filter(func(e: Combattant) -> bool: return e.est_debout() and au_contact(c, e))


## Coût de déplacement de chaque case qu'on peut atteindre ce tour (et le chemin).
## On traverse un allié sans s'y arrêter ; on ne traverse pas un ennemi.
## Le dernier résultat est gardé tant que personne ne bouge : l'IA choisit sa case, puis
## deplacer() redemande la même chose. Il est partagé : le copier avant de le modifier.
func cases_accessibles(c: Combattant, budget: int = -1) -> Dictionary:
	var maximum := c.deplacement if budget < 0 else budget
	var situation := [c, maximum]
	for autre in combattants:
		situation.append(Vector3i(autre.case.x, autre.case.y, autre.taille) if autre.est_present() else null)
	if situation != _accessibles_pour:
		_accessibles = _calculer_les_accessibles(c, maximum)
		_accessibles_pour = situation
	return _accessibles


func _calculer_les_accessibles(c: Combattant, maximum: int) -> Dictionary:
	var occupees := {}
	for autre in combattants:
		if autre.est_present() and autre != c:
			for case_autre in empreinte(autre.case, autre.taille):
				occupees[case_autre] = autre
	# Dijkstra par seaux (les coûts sont de petits entiers) ; l'état garde la parité
	# des diagonales déjà faites, pour les grilles où elle change le coût du pas.
	# Un état tient dans un Vector3i (case, parité) : bien plus vite retrouvé qu'un tableau.
	var depart := Vector3i(c.case.x, c.case.y, 0)
	var petit := c.taille <= 1
	var couts := {depart: 0}
	var precedent := {}
	var seaux: Array = [[depart]]
	var cout_courant := 0
	while cout_courant < seaux.size():
		var seau: Array = seaux[cout_courant]
		var i := 0
		while i < seau.size():
			var etat: Vector3i = seau[i]
			i += 1
			if couts[etat] != cout_courant:
				continue
			var case := Vector2i(etat.x, etat.y)
			if petit:
				# Le cas courant (créature d'une case) : les pas sont déjà connus de la grille.
				for pas: Array in grille.pas_depuis(case, etat.z):
					var arrivee: Vector3i = pas[0]
					var cout_total: int = cout_courant + int(pas[1])
					if cout_total > maximum or (couts.has(arrivee) and cout_total >= couts[arrivee]) \
							or _barre_la_route(occupees.get(Vector2i(arrivee.x, arrivee.y)), c):
						continue
					couts[arrivee] = cout_total
					precedent[arrivee] = etat
					while seaux.size() <= cout_total:
						seaux.append([])
					seaux[cout_total].append(arrivee)
				continue
			for voisin in grille.voisins(case):
				var cout_pas := _cout_du_pas(c, case, voisin, etat.z)
				if cout_pas < 0:
					continue
				var total: int = cout_courant + cout_pas
				if total > maximum:
					continue
				var bloque := false
				for case_voisine in empreinte(voisin, c.taille):
					if _barre_la_route(occupees.get(case_voisine), c):
						bloque = true
						break
				if bloque:
					continue
				var suivant := Vector3i(voisin.x, voisin.y, (etat.z + int(grille.est_diagonale(case, voisin))) % 2)
				if not couts.has(suivant) or total < couts[suivant]:
					couts[suivant] = total
					precedent[suivant] = etat
					while seaux.size() <= total:
						seaux.append([])
					seaux[total].append(suivant)
		cout_courant += 1
	var resultat := {}
	for etat: Vector3i in couts:
		var case := Vector2i(etat.x, etat.y)
		if occupees.has(case) if petit else empreinte(case, c.taille).any(func(x: Vector2i) -> bool: return occupees.has(x)):
			continue
		if not resultat.has(case) or couts[etat] < resultat[case]["cout"]:
			resultat[case] = {"cout": couts[etat], "etat": etat}
	for case: Vector2i in resultat:
		var chemin: Array[Vector2i] = []
		var courant: Vector3i = resultat[case]["etat"]
		while precedent.has(courant):
			chemin.append(Vector2i(courant.x, courant.y))
			courant = precedent[courant]
		chemin.reverse()
		resultat[case]["chemin"] = chemin
		resultat[case].erase("etat")
	return resultat


## On traverse un allié ; un ennemi seulement s'il a 2 tailles d'écart (D&D).
static func _barre_la_route(occupant_: Combattant, c: Combattant) -> bool:
	return occupant_ != null and occupant_.camp != c.camp and absi(occupant_.taille - c.taille) < 2


static func _avant(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)


# --- Ordres d'un tour --------------------------------------------------------

## Déplace c jusqu'à la case, pas à pas. Quitter l'allonge d'un ennemi sans s'être
## désengagé provoque son attaque d'opportunité. "" ou la raison du refus.
func deplacer(c: Combattant, destination: Vector2i) -> String:
	if c != acteur():
		return "Ce n'est pas son tour."
	if destination == c.case:
		return ""
	var accessibles := cases_accessibles(c)
	if not accessibles.has(destination):
		return "Case hors de portée de déplacement."
	var chemin: Array = accessibles[destination]["chemin"]
	var diagonales := 0
	var parcours: Array[Vector2i] = []
	for pas: Vector2i in chemin:
		var cout_pas := _cout_du_pas(c, c.case, pas, diagonales % 2)
		_attaques_d_opportunite(c, pas)
		if not c.est_debout():
			return ""
		diagonales += int(grille.est_diagonale(c.case, pas))
		var dans_une_fosse := _dans_une_fosse(c.case, c.taille)
		c.case = pas
		parcours.append(pas)
		c.deplacement -= cout_pas
		c.deja_ce_tour["a_bouge"] = true
		if not dans_une_fosse and _dans_une_fosse(c.case, c.taille):
			_tomber(c)
			break
	evenement.emit(&"deplacement", {"id": c.id, "case": c.case, "chemin": parcours})
	_verifier_les_prises()
	_verifier_les_cachettes()
	return ""


func _attaques_d_opportunite(c: Combattant, vers: Vector2i) -> void:
	if c.a_modificateur("opportunite", "aucune_contre_moi"):
		return
	for e in ennemis_de(c):
		if not (e.est_debout() and e.reaction) or e.attaques_au_contact().is_empty():
			continue
		if distance_entre(e, c) <= 1 and _distance_empreintes(e.case, e.taille, vers, c.taille) > 1:
			e.reaction = false
			_noter("%s quitte l'allonge de %s : attaque d'opportunité." % [c.nom, e.nom])
			_resoudre_attaque(e, c, _meilleure_attaque(e, e.attaques_au_contact()).merged({"opportunite": true}))
			if not c.est_debout():
				return


## La chance de toucher affichée au joueur, en %, ou 0 si la cible est hors d'atteinte.
func chance_de_toucher(a: Combattant, cible: Combattant, attaque: Dictionary) -> int:
	if not _peut_viser(a, cible, attaque):
		return 0
	return RegleReussite.chance(int(attaque["bonus"]) + a.total_modificateurs("attaque"),
		cible.ca() + abri_depuis(a.case, a.taille, a, cible), _avantage(a, cible, attaque))


func _peut_viser(a: Combattant, cible: Combattant, attaque: Dictionary) -> bool:
	return cible.est_present() and distance_entre(a, cible) <= int(attaque["portee"]) \
		and _voit(a.case, a.taille, a, cible)


func _avantage(a: Combattant, cible: Combattant, attaque: Dictionary) -> int:
	var avantages := 0
	var desavantages := 0
	var au_contact_ := Combattant.est_au_contact(attaque) or distance_entre(a, cible) <= 1
	if cible.a_etat(&"etats-a-terre"):
		if au_contact_:
			avantages += 1
		else:
			desavantages += 1
	if not cible.est_debout() or cible.a_etat(&"etats-entrave") or cible.a_etat(&"etats-aveugle") \
			or cible.a_etat(&"etats-paralyse") or cible.a_etat(&"etats-petrification-lente"):
		avantages += 1
	if a.a_etat(&"etats-a-terre") or a.a_etat(&"etats-empoisonne") or a.a_etat(&"etats-aveugle"):
		desavantages += 1
	if not Combattant.est_au_contact(attaque) and not ennemis_debout_au_contact(a).is_empty():
		desavantages += 1
	if cible.a_modificateur("desavantage_contre"):
		desavantages += 1
	# Bottes d'arme : Vexation (avantage contre celui qu'on a touché), Sape (désavantage à la prochaine attaque).
	if cible.a_modificateur("vexe_par", a.id):
		avantages += 1
	if a.a_modificateur("desavantage_prochaine_attaque"):
		desavantages += 1
	# Visée appliquée (Roublard) : avantage à sa prochaine attaque du tour.
	if a.a_modificateur("avantage_prochaine_attaque"):
		avantages += 1
	if attaque.get("opportunite", false) and cible.insaisissable:
		desavantages += 1
	# Insaisissable (Roublard) : aucune attaque n'a l'avantage contre lui s'il n'est pas neutralisé.
	if cible.a_modificateur("pas_d_avantage_contre") and not cible.a_etat_neutralisant():
		avantages = 0
	for modif in a.modificateurs:
		if modif.get("chiffre") in ["avantage_attaque", "avantage_attaques"] and _conditions_vraies(modif.get("condition", []), a, cible, attaque, {}):
			avantages += 1
	# Exposé (worg, D&D 2024) : la prochaine attaque contre la cible a l'avantage.
	if cible.a_modificateur("avantage_prochaine_attaque_contre_moi"):
		avantages += 1
	# Aider : la prochaine attaque d'un allié de l'aidant contre cette cible a l'avantage.
	if cible.modificateurs.any(func(m: Dictionary) -> bool: return m.get("chiffre") == "aide_contre" and m.get("camp") == a.camp \
			and m.get("proprietaire") != a.id):
		avantages += 1
	# Lumière (D&D 2024) : cible qu'on ne voit pas, désavantage ; attaquant qu'elle ne voit pas, avantage.
	if not voit(a, cible):
		desavantages += 1
	if not voit(cible, a):
		avantages += 1
	# Agrippé : désavantage contre toute autre cible que celui qui l'agrippe (D&D 2024).
	if a.a_etat(&"etats-agrippe") and str(a.etats[&"etats-agrippe"].get("source", "")) != cible.id:
		desavantages += 1
	return RegleReussite.combiner(avantages, desavantages)


## Attaque avec une attaque de la liste de c (arme, sort d'attaque, attaque de monstre).
func attaquer(c: Combattant, cible: Combattant, index_attaque: int = 0) -> String:
	if c != acteur():
		return "Ce n'est pas son tour."
	if c.actions <= 0 and c.attaques_restantes <= 0:
		return "Plus d'action ce tour."
	if index_attaque < 0 or index_attaque >= c.attaques.size():
		return "Attaque inconnue."
	var attaque := c.attaques[index_attaque]
	if cible == null or cible.camp == c.camp:
		return "Il faut viser un ennemi."
	if not _peut_viser(c, cible, attaque):
		return "Cible hors de portée ou hors de vue."
	# Attaque supplémentaire : l'action Attaquer donne attaques_par_action attaques.
	if c.attaques_restantes > 0:
		c.attaques_restantes -= 1
	else:
		c.actions -= 1
		c.attaques_restantes = c.attaques_par_action - 1
	_resoudre_attaque(c, cible, attaque)
	# L'aide ne sert qu'une fois.
	cible.modificateurs = cible.modificateurs.filter(func(m: Dictionary) -> bool:
		return not (m.get("chiffre") == "aide_contre" and m.get("camp") == c.camp and m.get("proprietaire") != c.id))
	_verifier_fin()
	return ""


## La chance de critique : 5 % par face (20 seul = 5 %) ; Critique amélioré du Champion
## (seuil 19) = 10 % (recette 2024 de [02], modificateur « seuil_critique »).
func chance_critique(a: Combattant) -> int:
	var seuil := 20
	for m: Dictionary in a.modificateurs:
		if m.get("chiffre") == "seuil_critique" and (m.get("valeur") is int or m.get("valeur") is float):
			seuil = mini(seuil, int(m["valeur"]))
	return RegleReussite.CHANCE_CRITIQUE * (21 - seuil)


func _resoudre_attaque(a: Combattant, cible: Combattant, attaque: Dictionary) -> Dictionary:
	evenement.emit(&"attaque", {"id": a.id, "cible": cible.id, "arme": bool(attaque.get("arme", false)),
		"type": str(attaque.get("type", "contondant")), "avec": str(attaque.get("nom", ""))})
	if attaque.has("sauvegarde"):
		return _resoudre_par_sauvegarde(a, cible, attaque)
	var avantage := _avantage(a, cible, attaque)
	var chance := chance_de_toucher(a, cible, attaque)
	var jet := flux.de(100)
	var touche := jet <= chance
	# Image miroir (D&D 2024) : un d6 par double restant ; si l'un fait 3 ou plus, un double est
	# touché à sa place et disparaît.
	if touche and cible.images_miroir > 0:
		var trompe := false
		for i in cible.images_miroir:
			trompe = flux.de(6) >= 3 or trompe
		if trompe:
			cible.images_miroir -= 1
			_noter("%s frappe un double de %s (reste %d)." % [a.nom, cible.nom, cible.images_miroir])
			_dire(cible, "Un double !")
			a.cache = 0
			return {"touche": false, "critique": false, "degats": 0, "chance": chance, "avantage": avantage}
	# Bouclier (réaction) : lancé si +5 à la CA fait rater ce coup (fiche : « le jeu propose
	# Bouclier quand +5 le ferait rater » ; Proposé (provisoire), fil [06] : lancé d'office).
	if touche and peut_lancer_bouclier(cible):
		var chance_bouclier := RegleReussite.chance(int(attaque["bonus"]) + a.total_modificateurs("attaque"),
			cible.ca() + 5 + abri_depuis(a.case, a.taille, a, cible), _avantage(a, cible, attaque))
		if jet > chance_bouclier:
			_lancer_bouclier(cible)
			_dire(cible, "Bouclier !", "bien")
			touche = false
	# Attaquer révèle l'attaquant caché (après l'avantage de ce coup).
	a.cache = 0
	# Vexation et Sape ne servent qu'à une attaque.
	cible.modificateurs = cible.modificateurs.filter(func(m: Dictionary) -> bool:
		return not (m.get("chiffre") == "vexe_par" and m.get("valeur") == a.id))
	a.modificateurs = a.modificateurs.filter(func(m: Dictionary) -> bool:
		return not m.get("chiffre") in ["desavantage_prochaine_attaque", "avantage_prochaine_attaque"])
	# « Exposé » ne sert qu'à une attaque.
	cible.modificateurs = cible.modificateurs.filter(func(m: Dictionary) -> bool:
		return m.get("chiffre") != "avantage_prochaine_attaque_contre_moi")
	var resultat := {"touche": touche, "critique": false, "degats": 0, "chance": chance, "avantage": avantage}
	if not touche:
		_noter("%s attaque %s (%s, %d %%) : raté." % [a.nom, cible.nom, attaque["nom"], chance])
		_dire(cible, "Raté")
		_botte_ratee(a, cible, attaque)
		return resultat
	# Un coup au contact sur une créature à terre et inconsciente est critique (D&D).
	var critique := ((not cible.est_debout() or cible.a_etat(&"etats-paralyse")) and distance_entre(a, cible) <= 1) \
		or flux.reussite(chance_critique(a))
	var degats := RegleReussite.degats(flux, attaque["des"], critique, str(attaque.get("qualite", ""))) \
		+ a.total_modificateurs("degats")
	# Brute (gobelours) : un dé d'arme de plus au contact. Proposé (provisoire), fil [06] : pas si
	# l'attaque de la fiche a déjà plusieurs dés (Morgenstern 2d8 + 2 : Brute déjà comptée).
	var des_en_plus := a.total_modificateurs("des_d_arme_supplementaires")
	if des_en_plus > 0 and Combattant.est_au_contact(attaque) and (attaque["des"] as Vector3i).x <= 1:
		degats += flux.des(des_en_plus * (2 if critique else 1), (attaque["des"] as Vector3i).y)
	resultat["critique"] = critique
	if critique:
		_dire(cible, "Critique !", "mal")
	_noter("%s touche %s (%s, %d %%)%s : %d dégâts." % [a.nom, cible.nom, attaque["nom"], chance, " — critique" if critique else "", degats])
	var reduction := _esquive_instinctive(cible, a)
	if reduction < 1.0:
		degats = floori(degats * reduction)
	var debout_avant := cible.est_debout()
	var blesse_avant := cible.pv < cible.pv_max
	var non_magique := bool(attaque.get("arme", false)) and not str(attaque.get("qualite", "")).contains("magi") \
		and int(attaque.get("enchantement", 0)) == 0
	resultat["degats"] = infliger_degats(cible, degats, str(attaque["type"]), critique, a, non_magique)
	# Marque du chasseur, Maléfice : les dés de la marque à chaque coup qui touche la cible marquée.
	if str(a.marque.get("cible", "")) == cible.id and cible.est_present() and cible.pv > 0:
		var des_marque: Vector3i = a.marque["des"]
		resultat["degats"] = int(resultat["degats"]) + infliger_degats(cible,
			flux.des(des_marque.x * (2 if critique else 1), des_marque.y, des_marque.z), str(a.marque["type"]), critique, a)
	# Proie du chasseur, Tueur de colosses (Chasseur, D&D 2024) : 1d8 de plus, une fois par tour,
	# contre une cible déjà blessée (Proposé (provisoire), fil [06] : option jouée d'office).
	if blesse_avant and bool(attaque.get("arme", false)) and cible.est_present() and cible.pv > 0 \
			and a.capacite(&"capacites-chasseur-proie-du-chasseur") != null and not a.deja_ce_tour.has("tueur_de_colosses"):
		a.deja_ce_tour["tueur_de_colosses"] = true
		resultat["degats"] = int(resultat["degats"]) + infliger_degats(cible, flux.des(2 if critique else 1, 8), str(attaque["type"]), critique, a, non_magique)
		_noter("%s : Tueur de colosses." % a.nom)
	# Dégâts « plus » de la fiche SRD 5.2 (poison de l'araignée…) : un second instant.
	if attaque.has("degats_plus") and cible.est_present() and cible.pv > 0:
		var plus: Dictionary = attaque["degats_plus"]
		var des_plus: Vector3i = plus["des"]
		resultat["degats"] = int(resultat["degats"]) + infliger_degats(cible,
			flux.des(des_plus.x * (2 if critique else 1), des_plus.y, des_plus.z), str(plus["type"]), critique, a)
	if cible.est_present() and cible.pv > 0:
		# Rocher du géant de pierre : à terre sur une sauvegarde de Force ratée.
		if attaque.has("renverse_dd") and not cible.a_etat(&"etats-a-terre") \
				and not flux.reussite(RegleReussite.chance(cible.bonus_sauvegarde("force"), int(attaque["renverse_dd"]))):
			cible.etats[&"etats-a-terre"] = {"source": a.id, "round": round}
			_noter("%s est renversé." % cible.nom)
			_dire(cible, "Renversé !", "mal")
		elif attaque.has("renverse_taille_max") and not cible.a_etat(&"etats-a-terre") and cible.taille <= int(attaque["renverse_taille_max"]):
			cible.etats[&"etats-a-terre"] = {"source": a.id, "round": round}
			_noter("%s est renversé." % cible.nom)
			_dire(cible, "Renversé !", "mal")
		_declencher(a, "attaque_touchee", cible, attaque, resultat)
	elif debout_avant and (cible.mort or cible.pv <= 0):
		_declencher(a, "je_fais_tomber_une_creature", cible, attaque, resultat)
	_botte_touchee(a, cible, attaque, resultat)
	return resultat


## Bottes d'arme (SRD 5.2, recette capacites-maitrise-des-armes de [02]) quand le coup touche.
## Entaille (attaque de la main légère comprise dans l'action) : pas encore jouée, faute de
## combat à deux armes.
func _botte_touchee(a: Combattant, cible: Combattant, attaque: Dictionary, resultat: Dictionary) -> void:
	var botte := str(attaque.get("botte", ""))
	if botte.is_empty():
		return
	var debout := cible.est_present() and cible.pv > 0
	match botte:
		"renversement":
			if debout and not cible.a_etat(&"etats-a-terre") and not cible.immunites_etats.has("etats-a-terre"):
				var reussie := flux.reussite(RegleReussite.chance(cible.bonus_sauvegarde("constitution"), int(attaque["dd_botte"])))
				_noter("%s : sauvegarde de constitution DD %d %s." % [cible.nom, int(attaque["dd_botte"]), "réussie" if reussie else "ratée"])
				if not reussie:
					cible.etats[&"etats-a-terre"] = {"source": a.id, "round": round}
					_noter("%s est renversé (Renversement)." % cible.nom)
					_dire(cible, "Renversé !", "mal")
		"vexation":
			if debout and int(resultat.get("degats", 0)) > 0:
				cible.modificateurs.append({"nom": "Vexation", "chiffre": "vexe_par", "valeur": a.id, "fin": "fin_tour",
					"pas_avant_round": round + 1, "proprietaire": a.id, "origine": "capacites-maitrise-des-armes"})
		"sape":
			if debout:
				cible.modificateurs.append({"nom": "Sape", "chiffre": "desavantage_prochaine_attaque", "valeur": true,
					"fin": "debut_tour", "proprietaire": a.id, "origine": "capacites-maitrise-des-armes"})
		"ralentissement":
			if debout and int(resultat.get("degats", 0)) > 0:
				cible.modificateurs.append({"nom": "Ralentissement", "chiffre": "vitesse", "valeur": -2,
					"fin": "debut_tour", "proprietaire": a.id, "origine": "capacites-maitrise-des-armes"})
		"poussee":
			if debout and cible.taille <= 2:
				pousser(a, cible, 2)
		"enchainement":
			if attaque.get("enchainement", false) or not Combattant.est_au_contact(attaque) or a.deja_ce_tour.has("botte_enchainement"):
				return
			var portee := maxi(1, int(attaque.get("portee", 1)))
			var autres := ennemis_de(a).filter(func(x: Combattant) -> bool:
				return x != cible and x.est_debout() and distance_entre(x, cible) <= 1 and distance_entre(a, x) <= portee)
			if autres.is_empty():
				return
			autres.sort_custom(func(x: Combattant, y: Combattant) -> bool: return x.pv < y.pv)
			a.deja_ce_tour["botte_enchainement"] = true
			var copie := attaque.duplicate()
			var des: Vector3i = copie["des"]
			var mod := a.modificateur_de(str(attaque.get("carac", "force")))
			copie["des"] = Vector3i(des.x, des.y, des.z - mod + mini(0, mod))
			copie["enchainement"] = true
			_noter("%s enchaîne sur %s (Enchaînement)." % [a.nom, (autres[0] as Combattant).nom])
			_resoudre_attaque(a, autres[0], copie)


## Éraflure (botte d'arme) : un coup raté inflige quand même le modificateur de caractéristique.
func _botte_ratee(a: Combattant, cible: Combattant, attaque: Dictionary) -> void:
	if str(attaque.get("botte", "")) != "eraflure" or not cible.est_present() or cible.pv <= 0:
		return
	var mod := a.modificateur_de(str(attaque.get("carac", "force")))
	if mod > 0:
		var non_magique := not str(attaque.get("qualite", "")).contains("magi") and int(attaque.get("enchantement", 0)) == 0
		var subis := infliger_degats(cible, mod, str(attaque["type"]), false, a, non_magique)
		_noter("%s érafle %s : %d dégâts (Éraflure)." % [a.nom, cible.nom, subis])


## Esquive instinctive (recette de [02]) : réaction, 1 fois par round, quand un attaquant
## qu'il voit le touche ; les dégâts sont multipliés par la valeur (0,5). Lancée d'office
## (Proposé (provisoire), comme Bouclier). Renvoie le multiplicateur, 1 si rien ne joue.
func _esquive_instinctive(cible: Combattant, attaquant: Combattant) -> float:
	if not (cible.reaction and cible.est_debout()):
		return 1.0
	for fiche in cible.capacites:
		for brique: Dictionary in fiche.valeur("effets", []):
			if brique.get("brique") != "declencheur" or brique.get("evenement") != "je_suis_touche":
				continue
			for effet: Dictionary in brique.get("effets", []):
				if effet.get("chiffre") == "degats_recus_mult":
					cible.reaction = false
					_noter("%s esquive d'instinct le coup de %s : dégâts réduits." % [cible.nom, attaquant.nom])
					return float(effet.get("valeur", 0.5))
	return 1.0


## Les dés d'une brique : un dictionnaire {nombre, faces, bonus}, ou un texte des recettes
## de [02] : « ceil(niveau_dnd/2) d6 » (Attaque sournoise), « mod_sagesse x d8 ».
func _des_de_brique(des: Variant, source: Combattant) -> Dictionary:
	if des is Dictionary:
		return des
	var texte := str(des).replace(" ", "")
	var faces := texte.get_slice("d", texte.count("d")).to_int() if texte.contains("d") else 1
	if texte.begins_with("ceil(niveau_dnd/2)"):
		return {"nombre": ceili(RegleReussite.niveau_dnd(source.niveau) / 2.0), "faces": faces, "bonus": 0}
	if texte.begins_with("mod_"):
		var carac := texte.trim_prefix("mod_").get_slice("x", 0)
		return {"nombre": maxi(1, source.modificateur_de(carac)), "faces": faces, "bonus": 0}
	return {"nombre": texte.get_slice("d", 0).to_int(), "faces": faces, "bonus": 0}


## Retire des PV (après résistances). Renvoie les dégâts vraiment subis.
func infliger_degats(cible: Combattant, montant: int, type_degats: String, critique: bool, source: Combattant,
		non_magique: bool = false) -> int:
	var subis := cible.degats_apres_resistance(montant, type_degats, non_magique)
	if subis <= 0 or not cible.est_present():
		return 0
	cible.types_subis[type_degats] = true
	# PV temporaires (Vigueur fiélonne) : perdus d'abord.
	var absorbe := mini(cible.pv_temporaires, subis)
	if absorbe > 0:
		cible.pv_temporaires -= absorbe
		_noter("%s perd %d PV temporaires." % [cible.nom, absorbe])
	for id_etat: StringName in cible.etats.keys():
		var info: Dictionary = cible.etats[id_etat]
		if info.get("fin_si_degats", false):
			cible.etats.erase(id_etat)
			_noter("%s reprend ses esprits." % cible.nom)
		elif info.has("sauvegarde_si_degats") and (source == null or source.id != str(info.get("source", ""))):
			var jet: Dictionary = info["sauvegarde_si_degats"]
			if flux.reussite(RegleReussite.chance(cible.bonus_sauvegarde(str(jet["stat"])), int(jet["dd"]))):
				cible.etats.erase(id_etat)
				_noter("%s reprend ses esprits." % cible.nom)
	for id_etat: StringName in cible.etats.keys():
		if (cible.etats[id_etat] as Dictionary).get("endormi", false):
			cible.etats.erase(id_etat)
			_noter("%s se réveille." % cible.nom)
	if cible.concentration != &"":
		# Concentration (D&D) : sauvegarde de Constitution DD max(10, moitié des dégâts) ;
		# tomber à 0 PV la rompt d'office.
		var dd_concentration := maxi(10, subis / 2)
		var tient := cible.pv - (subis - absorbe) > 0 and flux.reussite(RegleReussite.chance(cible.bonus_sauvegarde("constitution"), dd_concentration,
			1 if cible.avantage_concentration else 0))
		if not tient:
			_noter("%s perd sa concentration." % cible.nom)
			finir_concentration(cible)
	if absorbe >= subis:
		evenement.emit(&"degats", {"id": cible.id, "degats": subis, "pv": cible.pv, "type": type_degats})
		return subis
	subis -= absorbe
	if cible.est_personnage and cible.pv <= 0:
		# Déjà à terre : chaque coup est un échec contre la mort, deux pour un critique (D&D).
		cible.jets_rates += 2 if critique else 1
		cible.stable = false
		if cible.jets_rates >= 3:
			_mourir(cible, "Achevé par %s" % (source.nom if source else "ses blessures"))
		return subis
	if cible.pv - subis <= 0 and not cible.est_personnage:
		var contexte := {"degats": subis, "type": type_degats, "critique": critique}
		var tient: bool = _declencher(cible, "pv_a_0", source, {}, contexte) and contexte.get("sauve", false)
		if not tient:
			tient = _declencher(cible, "je_tomberais_a_0", source, {}, contexte) and contexte.get("sauve", false)
		if tient:
			cible.pv = 1
			_noter("%s tient bon et reste à 1 PV." % cible.nom)
			evenement.emit(&"degats", {"id": cible.id, "degats": subis, "pv": cible.pv, "type": type_degats})
			return subis
	cible.pv -= subis
	evenement.emit(&"degats", {"id": cible.id, "degats": subis, "pv": cible.pv, "type": type_degats})
	if cible.pv <= 0:
		_benediction_du_tenebreux(cible, source)
	if cible.camp == Combattant.MONSTRES:
		_tester_le_repli(cible)
	if cible.pv <= 0:
		if cible.est_personnage:
			var en_trop := -cible.pv
			cible.pv = 0
			cible.jets_reussis = 0
			cible.jets_rates = 0
			cible.stable = false
			# Seuil des dégâts massifs : PV max de la fiche, même après une Absorption de vie.
			if en_trop >= cible.pv_max_fiche * (2 if mort_rare() else 1):
				_mourir(cible, "Tué sur le coup par %s" % (source.nom if source else "un coup"))
			else:
				_noter("%s tombe à 0 PV." % cible.nom)
				_dire(cible, "À terre !", "mal")
				evenement.emit(&"a_terre", {"id": cible.id})
		else:
			_mourir(cible, "Tué par %s" % (source.nom if source else "un coup"))
	return subis


## Bénédiction du ténébreux (Fiélon, D&D 2024) : un ennemi tombe à 0 PV par l'occultiste, ou à
## 2 cases de lui : PV temporaires = Charisme + niveau D&D (1 au moins), sans cumul.
func _benediction_du_tenebreux(tombe: Combattant, source: Combattant) -> void:
	for o in combattants:
		if o.camp == tombe.camp or not o.est_debout() or o.capacite(&"capacites-fielon-benediction-du-tenebreux") == null:
			continue
		if o != source and distance_entre(o, tombe) > 2:
			continue
		var gain := maxi(1, o.modificateur_de("charisme") + RegleReussite.niveau_dnd(o.niveau))
		if gain > o.pv_temporaires:
			o.pv_temporaires = gain
			_noter("%s : Bénédiction du ténébreux, %d PV temporaires." % [o.nom, gain])


func soigner(cible: Combattant, montant: int) -> void:
	if cible.mort or montant <= 0:
		return
	cible.pv = mini(cible.pv_max, maxi(cible.pv, 0) + montant)
	cible.jets_reussis = 0
	cible.jets_rates = 0
	cible.stable = false
	_noter("%s regagne %d PV (%d/%d)." % [cible.nom, montant, cible.pv, cible.pv_max])
	evenement.emit(&"mot", {"id": cible.id, "texte": "+%d" % montant, "ton": "bien", "pv": cible.pv})


func _mourir(c: Combattant, cause: String) -> void:
	if c.mort:
		return
	c.mort = true
	c.pv = mini(c.pv, 0)
	c.cause_de_mort = cause
	_noter("%s meurt (%s)." % [c.nom, cause])
	evenement.emit(&"mort", {"id": c.id, "cause": cause})
	if c.camp == Combattant.MONSTRES:
		_tester_moral(c.camp, "chef" if c.est_chef else "")


# --- Capacités et briques ------------------------------------------------------

## Utilise une capacité de c (fiche Capacité : Second souffle, Fougue, Se désengager…).
## Les actions communes (Se désengager, Esquiver, Foncer) sont ouvertes à tous.
## en_action_bonus : la payer avec l'action bonus quand un pouvoir le permet (Fuite agile).
func utiliser_capacite(c: Combattant, id_capacite: StringName, en_action_bonus: bool = false) -> String:
	if c != acteur():
		return "Ce n'est pas son tour."
	var fiche := c.capacite(id_capacite)
	if fiche == null and str(catalogue.fiche(id_capacite).valeur("classe", "") if catalogue.a(id_capacite) else "") == "commune":
		fiche = catalogue.fiche(id_capacite)
	if fiche == null:
		return "Capacité inconnue."
	var cle := String(fiche.identifiant)
	if c.ressources.has(cle) and int(c.ressources[cle]) <= 0:
		return "%s n'est plus disponible." % fiche.nom
	var effets: Array = fiche.valeur("effets", [])
	var donne_une_action := effets.any(func(e: Dictionary) -> bool: return e.get("brique") == "ressource" and e.get("ressource") == "action")
	var type_cout := "action_bonus" if en_action_bonus else str(fiche.valeur("type", "action"))
	if en_action_bonus and not _action_bonus_permise(c, String(fiche.valeur("id", cle))):
		return "Pas d'action bonus pour cela."
	var cacher := fiche.identifiant == &"capacites-se-cacher"
	if cacher and not raison_cachette(c).is_empty():
		return raison_cachette(c)
	var visee := fiche.identifiant == VISEE_APPLIQUEE
	if visee and c.deja_ce_tour.has("a_bouge"):
		return "Il ne faut pas avoir bougé ce tour."
	if donne_une_action:
		type_cout = "gratuit"
	match type_cout:
		"action":
			if c.actions <= 0:
				return "Plus d'action ce tour."
			c.actions -= 1
		"action_bonus":
			if c.actions_bonus <= 0:
				return "Plus d'action bonus ce tour."
			c.actions_bonus -= 1
	if c.ressources.has(cle):
		c.ressources[cle] = int(c.ressources[cle]) - 1
	_noter("%s utilise %s." % [c.nom, fiche.nom])
	if cacher:
		_se_cacher(c)
		return ""
	if visee:
		# Recette de [02] (capacites-visee-assuree) : avantage à la prochaine attaque du tour,
		# Vitesse à 0 jusqu'à la fin du tour.
		c.modificateurs.append({"nom": fiche.nom, "chiffre": "avantage_prochaine_attaque", "valeur": true,
			"fin": "fin_tour", "proprietaire": c.id, "origine": cle})
		c.deplacement = 0
		return ""
	for brique: Dictionary in effets:
		if str(brique.get("quand", "toujours")) == "toujours":
			_appliquer_brique(brique, c, c, {}, cle)
	return ""


func _action_bonus_permise(c: Combattant, usage: String) -> bool:
	for fiche in c.capacites:
		for brique: Dictionary in fiche.valeur("effets", []):
			if brique.get("brique") == "ressource" and brique.get("ressource") == "action_bonus" and (brique.get("usage", []) as Array).has(usage):
				return true
	return false


## Les modificateurs permanents des capacités (Tactique de meute…) sont posés au début.
func poser_effets_permanents() -> void:
	for c in combattants:
		for fiche in c.capacites:
			for brique: Dictionary in fiche.valeur("effets", []):
				if brique.get("brique") == "modificateur" and str((brique.get("duree", {}) as Dictionary).get("type", "")) == "permanent":
					_appliquer_brique(brique, c, c, {}, String(fiche.identifiant))


## Applique une brique de [02] à la cible. Renvoie vrai si elle a eu un effet.
func _appliquer_brique(brique: Dictionary, source: Combattant, cible: Combattant, contexte: Dictionary, origine: String) -> bool:
	if cible == null:
		return false
	var sauvegarde: Dictionary = brique.get("sauvegarde", {})
	var reussie := false
	# Évasion (Roublard) : sauvegarde de Dex réussie, aucun dégât ; ratée, la moitié.
	var evasion := str(sauvegarde.get("stat", "")) == "dexterite" and cible.a_modificateur("sauvegarde_dexterite_moitie") \
		and not cible.a_etat_neutralisant()
	# Un dd à null veut dire « sans jet de sauvegarde » (recettes 2024 de [02]).
	if sauvegarde.has("dd") and sauvegarde["dd"] == null:
		sauvegarde = {}
	# Déjà ratée par l'« attaque » à sauvegarde qui déclenche l'effet (Absorption de vie) :
	# pas de second jet.
	if contexte.get("sauvegarde_ratee", false):
		sauvegarde = {}
	if not sauvegarde.is_empty():
		var dd := _dd(sauvegarde.get("dd", 10), source, contexte)
		var stat := str(sauvegarde.get("stat", "constitution"))
		reussie = flux.reussite(RegleReussite.chance(cible.bonus_sauvegarde(stat), dd,
			_avantage_esprit_libre(cible, source, str(brique.get("etat", "")))))
		_noter("%s : sauvegarde de %s DD %d %s." % [cible.nom, stat, dd, "réussie" if reussie else "ratée"])
		var quand := str(brique.get("quand", ""))
		if quand == "si_reussite" and not reussie:
			return false
		if quand != "si_reussite" and reussie and not bool(brique.get("moitie_si_reussite", false)):
			return false
	match str(brique.get("brique", "")):
		"soin":
			var montant := int(brique.get("fixe", 0))
			var des_brut: Variant = brique.get("des", {})
			if des_brut is int or des_brut is float:
				montant += int(des_brut) # Régénération : un nombre fixe de PV
			var des_soin: Dictionary = des_brut if des_brut is Dictionary else {}
			if not des_soin.is_empty():
				montant += flux.des(int(des_soin.get("nombre", 0)), int(des_soin.get("faces", 1)), int(des_soin.get("bonus", 0)))
			if bool(brique.get("plus_niveau", false)):
				montant += RegleReussite.niveau_dnd(source.niveau)
			if brique.has("fixe") and contexte.has("degats"):
				# Ténacité : la créature reste à 1 PV au lieu de tomber.
				contexte["sauve"] = true
				return true
			soigner(cible, montant)
		"degats":
			var des_degats := _des_de_brique(brique.get("des", {}), source)
			var montant := flux.des(int(des_degats.get("nombre", 0)), int(des_degats.get("faces", 1)), int(des_degats.get("bonus", 0)))
			if contexte.get("critique", false):
				montant += flux.des(int(des_degats.get("nombre", 0)), int(des_degats.get("faces", 1)))
			if reussie:
				montant /= 2
			if evasion:
				montant = 0 if reussie else montant / 2
			var type_degats := str(brique.get("type", "force"))
			if type_degats == "comme_arme":
				type_degats = str(contexte.get("type_arme", "contondant"))
			infliger_degats(cible, montant, type_degats, false, source)
		"etat":
			var etat := StringName(str(brique.get("etat", "")))
			if cible.immunites_etats.has(String(etat)) or not cible.est_present():
				return false
			if not _conditions_vraies(brique.get("condition", []), source, cible, contexte.get("attaque", {}), contexte):
				return false
			var donnees_etat := {"source": source.id, "round": round, "origine": origine}
			var duree_etat: Dictionary = brique.get("duree", {})
			if str(duree_etat.get("type", "")) == "rounds":
				donnees_etat["fin_round"] = round + int(duree_etat.get("valeur", 1))
			# Nouvelle sauvegarde à la fin de chacun de ses tours (paralysie, charme : D&D).
			if not sauvegarde.is_empty() and (bool(brique.get("sauvegarde_chaque_tour", false)) or etat == &"etats-charme"):
				donnees_etat["sauvegarde_fin_de_tour"] = {"stat": str(sauvegarde.get("stat", "constitution")), "dd": _dd(sauvegarde.get("dd", 10), source, contexte)}
			# Pétrification lente (cocatrix) : nouvel échec à la fin de son prochain tour = pétrifié.
			if brique.has("suite") and etat == &"etats-petrification-lente":
				donnees_etat["suite_petrifie"] = {"stat": str(sauvegarde.get("stat", "constitution")), "dd": _dd(sauvegarde.get("dd", 10), source, contexte)}
			if (brique.get("fin_si", []) as Array).has("degats_subis"):
				donnees_etat["fin_si_degats"] = true
			# Chant de la harpie (recette corrigée de [02], 14 déc.) : un dégât d'une autre source
			# que la chanteuse donne une nouvelle sauvegarde, sans casser le charme d'office.
			for quand_sauver: Variant in brique.get("sauvegarde_si", []):
				if str(quand_sauver).begins_with("degats_subis_d_une_autre_source"):
					donnees_etat["sauvegarde_si_degats"] = {"stat": str(sauvegarde.get("stat", "sagesse")), "dd": _dd(sauvegarde.get("dd", 10), source, contexte)}
				elif str(quand_sauver) == "fin_de_son_tour" and not sauvegarde.is_empty():
					donnees_etat["sauvegarde_fin_de_tour"] = {"stat": str(sauvegarde.get("stat", "sagesse")), "dd": _dd(sauvegarde.get("dd", 10), source, contexte)}
			if (brique.get("effets_etat", []) as Array).has("se_deplace_vers_la_source"):
				donnees_etat["attire_vers"] = source.id
			if brique.has("dd_evasion"):
				donnees_etat["dd_evasion"] = _dd(brique["dd_evasion"], source, contexte)
			cible.etats[etat] = donnees_etat
			var fiche_etat := catalogue.fiche(etat) if catalogue.a(etat) else null
			_noter("%s : %s." % [cible.nom, fiche_etat.nom if fiche_etat else String(etat).trim_prefix("etats-")])
		"modificateur":
			if str(brique.get("chiffre", "")) == "force" and str(brique.get("valeur", "")).begins_with("-"):
				_drainer_la_force(cible, str(brique["valeur"]).trim_prefix("-"), source)
				return true
			if str(brique.get("chiffre", "")) == "pv_max" and str(brique.get("valeur", "")) == "-degats_necrotiques":
				_absorber_la_vie(cible, int(contexte.get("degats", 0)), source)
				return true
			var duree := str((brique.get("duree", {}) as Dictionary).get("type", "permanent"))
			cible.modificateurs.append({"nom": brique.get("nom", origine), "chiffre": brique.get("chiffre", ""),
				"valeur": brique.get("valeur"), "condition": brique.get("condition", []),
				"fin": _fin_de_duree(duree), "proprietaire": source.id, "origine": origine})
		"ressource":
			match str(brique.get("ressource", "")):
				"action":
					cible.actions += int(brique.get("quantite", 1))
				"deplacement":
					var quantite: Variant = brique.get("quantite", 0)
					cible.deplacement += cible.vitesse() if str(quantite) == "vitesse" else int(quantite)
				"action_bonus":
					pass # permission d'usage, lue par _action_bonus_permise()
		"resultat_force":
			match str(brique.get("valeur", "")):
				"1_pv":
					contexte["sauve"] = true # Implacable : reste à 1 PV
				_:
					return false
		"deplacement":
			# Déchaînement (gnoll) : en action bonus, la moitié de sa vitesse vers un autre ennemi.
			if str(brique.get("type_action", "")) == "action_bonus":
				if source.actions_bonus <= 0 or source != acteur():
					return false
				source.actions_bonus -= 1
				contexte["action_bonus_payee"] = true
			var autres := ennemis_de(source).filter(func(e: Combattant) -> bool: return e.est_debout() and e != cible)
			if autres.is_empty():
				return false
			var vers := _plus_proche(source, autres)
			source.deplacement += source.vitesse() / 2 if str(brique.get("cases", "")) == "moitie_vitesse" else int(brique.get("cases", 0))
			if not au_contact(source, vers):
				_s_approcher(source, vers, 1)
			contexte["nouvelle_cible"] = vers
		"action_accordee":
			var visee: Combattant = contexte.get("nouvelle_cible", cible)
			if visee == null or not visee.est_present():
				return false
			if not _conditions_vraies(brique.get("condition", []), source, visee, {}, contexte):
				return false
			if str(brique.get("type_action", "")) == "action_bonus" and not contexte.get("action_bonus_payee", false):
				if source.actions_bonus <= 0 or source != acteur():
					return false
				source.actions_bonus -= 1
			var nom_action := RecettesMonstres.nom_normalise(str(brique.get("action", "")))
			for attaque: Dictionary in source.attaques:
				if RecettesMonstres.nom_normalise(str(attaque["nom"])).begins_with(nom_action) and _peut_viser(source, visee, attaque):
					_noter("%s enchaîne : %s." % [source.nom, attaque["nom"]])
					_resoudre_attaque(source, visee, attaque)
					return true
			return false
		_:
			return false
	return true


## Drain de Force (ombre) : la Force baisse jusqu'au repos court ; à 0, mort, ou à terre et
## stable avec la Mort rare ([02], 14 déc.).
func _drainer_la_force(cible: Combattant, des_texte: String, source: Combattant) -> void:
	if not cible.est_present():
		return
	var des := RegleReussite.des_depuis_texte(des_texte)
	var perte := flux.des(des.x, des.y, des.z) if des != Vector3i.ZERO else 1
	cible.perdre_force(perte)
	_noter("%s perd %d de Force (%d)." % [cible.nom, perte, cible.valeur_de("force")])
	if cible.valeur_de("force") > 0:
		return
	if cible.est_personnage and mort_rare():
		cible.pv = 0
		cible.stable = true
		_noter("%s s'effondre, sans force, mais vit." % cible.nom)
		evenement.emit(&"a_terre", {"id": cible.id})
	else:
		_mourir(cible, "Vidé de sa force par %s" % source.nom)


## Absorption de vie (nécrophage) : les PV max baissent des dégâts nécrotiques jusqu'au repos
## long ; à 0, mort, ou à terre et stable avec la Mort rare ([02], 14 déc.).
func _absorber_la_vie(cible: Combattant, degats: int, source: Combattant) -> void:
	if not cible.est_present() or degats <= 0:
		return
	cible.pv_max = maxi(0, cible.pv_max - degats)
	cible.pv = mini(cible.pv, cible.pv_max)
	_noter("%s perd %d PV max (%d)." % [cible.nom, degats, cible.pv_max])
	if cible.pv_max > 0:
		return
	if cible.est_personnage and mort_rare():
		cible.pv_max = 1
		cible.pv = 0
		cible.stable = true
		evenement.emit(&"a_terre", {"id": cible.id})
	else:
		_mourir(cible, "Vidé de sa vie par %s" % source.nom)


static func _fin_de_duree(duree: String) -> String:
	match duree:
		"jusqu_au_debut_de_mon_tour", "debut_de_mon_prochain_tour":
			return "debut_tour"
		"fin_de_mon_tour":
			return "fin_tour"
	return "permanent" if duree in ["permanent", "", "crepuscule", "lendemain", "fin_action"] else "debut_tour"


func _dd(valeur: Variant, source: Combattant, contexte: Dictionary) -> int:
	if valeur is int or valeur is float:
		return int(valeur)
	var texte := str(valeur)
	if texte.begins_with("5+degats_subis"):
		return 5 + int(contexte.get("degats", 0))
	if texte.begins_with("8+maitrise+"):
		return 8 + source.maitrise + source.modificateur_de(texte.trim_prefix("8+maitrise+"))
	return texte.to_int()


## Les déclencheurs des capacités de c branchés sur cet événement. Vrai si l'un a joué.
func _declencher(c: Combattant, evenement_nom: String, autre: Combattant, attaque: Dictionary, contexte: Dictionary) -> bool:
	var a_joue := false
	for fiche in c.capacites:
		var effets: Array = fiche.valeur("effets", [])
		for i in effets.size():
			var brique: Dictionary = effets[i]
			if brique.get("brique") != "declencheur":
				continue
			var evenements: Variant = brique.get("evenement", "")
			if not (evenements == evenement_nom or (evenements is Array and (evenements as Array).has(evenement_nom))):
				continue
			var cle := "%s#%d" % [fiche.identifiant, i]
			if str(brique.get("limite", "")) == "1_par_tour" and c.deja_ce_tour.has(cle):
				continue
			# Pouvoir à utilisations comptées (Implacable : une fois par repos court).
			var cle_fiche := String(fiche.identifiant)
			if c.ressources.has(cle_fiche) and int(c.ressources[cle_fiche]) <= 0:
				continue
			var cible := c if evenement_nom in ["pv_a_0", "je_tomberais_a_0", "debut_de_mon_tour"] else autre
			if not _conditions_vraies(brique.get("condition", []), c, cible, attaque, contexte):
				continue
			c.deja_ce_tour[cle] = true
			if c.ressources.has(cle_fiche) and str(fiche.valeur("recharge", "")) in ["repos_court", "repos_long"]:
				c.ressources[cle_fiche] = int(c.ressources[cle_fiche]) - 1
			var contexte_effet := contexte.duplicate()
			contexte_effet["type_arme"] = attaque.get("type", "")
			contexte_effet["attaque"] = attaque
			for effet: Dictionary in brique.get("effets", []):
				if effet.get("brique") == "declencheur":
					continue # déclencheur imbriqué (poison qui met à 0) : pas encore en J1
				if _appliquer_brique(effet, c, cible, contexte_effet, cle):
					a_joue = true
			if contexte_effet.get("sauve", false):
				contexte["sauve"] = true
	return a_joue


func _conditions_vraies(conditions: Variant, a: Combattant, cible: Combattant, attaque: Dictionary, contexte: Dictionary) -> bool:
	for brute: Variant in (conditions if conditions is Array else []):
		# Paramètre de recette : null (absent) ou vrai ne gênent pas, faux empêche l'effet.
		if brute == null or brute is bool:
			if brute == false:
				return false
			continue
		var condition := str(brute)
		var nom_condition := condition.get_slice(":", 0)
		var parametre := condition.get_slice(":", 1) if condition.contains(":") else ""
		match nom_condition:
			"allie_au_contact_cible":
				if cible == null or not allies_de(a).any(func(x: Combattant) -> bool: return x.est_debout() and au_contact(x, cible)):
					return false
			"attaque_nommee":
				if str(attaque.get("nom", "")) != parametre:
					return false
			"cible_taille_max":
				if cible == null or cible.taille > parametre.to_int():
					return false
			"degats_non_radiants":
				if str(contexte.get("type", "")) == "radiant":
					return false
			"coup_non_critique":
				if contexte.get("critique", false):
					return false
			"arme_finesse_ou_distance":
				if not (attaque.get("finesse", false) or not Combattant.est_au_contact(attaque)):
					return false
			"avantage_ou_allie_au_contact_cible":
				var allie_au_contact := cible != null and allies_de(a).any(func(x: Combattant) -> bool: return x.est_debout() and au_contact(x, cible))
				if int(contexte.get("avantage", 0)) <= 0 and not allie_au_contact:
					return false
			"pas_de_desavantage":
				if int(contexte.get("avantage", 0)) < 0:
					return false
			"ennemi_vu", "cible_vue", "attaquant_vu":
				pass # pas encore d'invisibilité ni de créature cachée
			"toucher", "toutes":
				pass
			"pv_au_moins_1":
				if a.pv < 1:
					return false
			"deplacement_en_ligne_droite_au_moins_4_cases_ce_tour":
				# Proposé (provisoire), fil [06] : 4 cases ou plus entre la case du début du tour et celle-ci.
				if grille.distance(a.case_debut_tour, a.case) < 4:
					return false
			"cible_pas_mort_vivant":
				if cible == null or cible.type_creature.begins_with("mort"):
					return false
			"cible_pas_elfe":
				if cible == null or (cible.personnage != null and String(cible.personnage.espece).contains("elfe")):
					return false
			"cible_a_terre":
				if cible == null or not cible.a_etat(&"etats-a-terre"):
					return false
			"cible_surprise":
				if cible == null or not cible.surpris:
					return false
			"premier_round":
				if round != 1:
					return false
			"en_peril":
				# En péril (D&D 2024, « Bloodied ») : à la moitié de ses PV ou moins.
				if a == null or a.pv * 2 > a.pv_max:
					return false
			"attaque_avec_avantage":
				if int(contexte.get("avantage", 0)) <= 0:
					return false
			"cible_humanoide":
				if cible == null or not (cible.est_personnage or cible.type_creature.begins_with("humano")):
					return false
			_:
				if condition.begins_with("cible_taille_au_plus_"):
					var tailles := {"tres_petite": 1, "petite": 1, "moyenne": 1, "grande": 2, "tres_grande": 3, "gigantesque": 4}
					var maxi_taille := int(tailles.get(condition.trim_prefix("cible_taille_au_plus_"), 1))
					if cible == null or cible.taille > maxi_taille:
						return false
				elif condition.begins_with("degats_au_plus_"):
					if int(contexte.get("degats", 0)) > condition.trim_prefix("degats_au_plus_").to_int():
						return false
				elif condition.begins_with("pas_subi_") and condition.ends_with("_depuis_mon_tour"):
					for type_degats in condition.trim_prefix("pas_subi_").trim_suffix("_depuis_mon_tour").split("_ou_"):
						if a.types_subis.has(type_degats):
							return false
				elif not _attaque_nommee(a, attaque, condition):
					return false # condition inconnue : prudence, l'effet ne joue pas
	return true


## Condition « morsure », « griffes », « absorption_de_vie » des recettes de [02] : vraie si
## l'attaque porte ce nom. Une créature qui n'a aucune attaque de ce nom (la cocatrix
## mord avec son « Bec ») l'applique à ses attaques au contact (Proposé (provisoire), fil [06]).
func _attaque_nommee(a: Combattant, attaque: Dictionary, condition: String) -> bool:
	if attaque.is_empty() or a == null:
		return false
	var nom_condition := RecettesMonstres.nom_normalise(condition)
	if RecettesMonstres.nom_normalise(str(attaque.get("nom", ""))).begins_with(nom_condition.trim_suffix("s")):
		return true
	var une_attaque_porte_ce_nom := a.attaques.any(func(x: Dictionary) -> bool:
		return RecettesMonstres.nom_normalise(str(x["nom"])).begins_with(nom_condition.trim_suffix("s")))
	return not une_attaque_porte_ce_nom and Combattant.est_au_contact(attaque) and nom_condition in ["morsure", "griffes", "griffe", "bec"]


func _expirer(c: Combattant, moment: String) -> void:
	if moment == "fin_tour":
		_sommeil_fin_de_tour(c)
		_etats_fin_de_tour(c)
	for autre in combattants:
		autre.modificateurs = autre.modificateurs.filter(func(m: Dictionary) -> bool:
			return not (m.get("fin") == moment and m.get("proprietaire") == c.id and round >= int(m.get("pas_avant_round", 0))))


## Fin du tour de c : nouvelle sauvegarde contre la paralysie ou le charme, pétrification
## lente qui se résout, états à durée en rounds qui tombent.
func _etats_fin_de_tour(c: Combattant) -> void:
	for id_etat: StringName in c.etats.keys():
		var etat: Dictionary = c.etats[id_etat]
		if etat.has("suite_petrifie") and int(etat.get("round", 0)) < round:
			var jet: Dictionary = etat["suite_petrifie"]
			c.etats.erase(id_etat)
			if c.est_present() and not flux.reussite(RegleReussite.chance(c.bonus_sauvegarde(str(jet["stat"])), int(jet["dd"]))):
				c.etats[&"etats-petrifie"] = {"source": etat.get("source", ""), "round": round}
				_noter("%s est changé en pierre." % c.nom)
			else:
				_noter("%s se libère de la pétrification." % c.nom)
			continue
		if etat.has("fin_round") and round >= int(etat["fin_round"]):
			c.etats.erase(id_etat)
			continue
		if etat.has("sauvegarde_fin_de_tour") and c.est_present() and c.pv > 0:
			var sauvegarde: Dictionary = etat["sauvegarde_fin_de_tour"]
			if flux.reussite(RegleReussite.chance(c.bonus_sauvegarde(str(sauvegarde["stat"])), int(sauvegarde["dd"]),
					_avantage_esprit_libre(c, _par_id(str(etat.get("source", ""))), String(id_etat)))):
				c.etats.erase(id_etat)
				_noter("%s se libère (%s)." % [c.nom, String(id_etat).trim_prefix("etats-")])


## Esprit libre (sans religion, Validé le 15 déc.) : avantage aux sauvegardes contre le
## charme et la peur, et contre ce que lancent les clercs, paladins et religieux ennemis.
func _avantage_esprit_libre(cible: Combattant, source: Combattant, etat: String) -> int:
	if cible == null or not cible.esprit_libre:
		return 0
	if etat in ["etats-charme", "etats-effraye"]:
		return 1
	if source != null and source.camp != cible.camp and _est_religieux(source):
		return 1
	return 0


static func _est_religieux(c: Combattant) -> bool:
	if c.est_personnage and c.personnage:
		return c.personnage.classe in [&"classes-clerc", &"classes-paladin"]
	var id := String(c.fiche_id) + " " + String(c.fiche_mere)
	return id.contains("religieux") or id.contains("pretre") or id.contains("acolyte")


# --- Moral, fuite et fin -------------------------------------------------------

## Test de moral d'un groupe de monstres (Sagesse DD 10 avec le meilleur modificateur) :
## au premier mort, quand la moitié est hors de combat, quand le chef tombe.
func _tester_moral(camp: StringName, raison: String) -> void:
	var groupe := combattants.filter(func(c: Combattant) -> bool: return c.camp == camp)
	# Les endormis comptent hors de combat quand une mort déclenche le test ([02], 15 déc.).
	var hors := groupe.filter(func(c: Combattant) -> bool: return not c.est_present() or _endormi(c)).size()
	var cle := raison
	if cle.is_empty():
		# Le premier mort déclenche toujours « premier », même si un endormi compte déjà hors
		# de combat ; « moitié » vient à une mort suivante ([02], 15 déc.).
		cle = "premier" if not _moral_teste.has("premier") else ("moitie" if hors * 2 >= groupe.size() else "")
	if cle.is_empty() or _moral_teste.has(cle):
		return
	_moral_teste[cle] = true
	var vivants := groupe.filter(func(c: Combattant) -> bool: return c.est_present() and not _endormi(c) and not _sans_peur(c))
	if vivants.is_empty():
		return
	var meilleur := -10
	for c: Combattant in vivants:
		meilleur = maxi(meilleur, c.bonus_sauvegarde("sagesse"))
	var dd := int(reglages.valeur("combat.dd_moral", 10))
	var premier := vivants[0] as Combattant
	var avantage := premier.avantage_moral if not ProfilsIA.du_combattant(premier).is_empty() \
		else (-1 if premier.profil in ["passif", "fuyard"] else 0)
	if flux.reussite(RegleReussite.chance(meilleur, dd, avantage)):
		_noter("Le moral des monstres tient (%s)." % cle)
		return
	_noter("Le moral des monstres flanche (%s) : ils fuient." % cle)
	for c: Combattant in vivants:
		c.en_fuite = true
	evenement.emit(&"moral_brise", {"camp": String(camp)})


func _endormi(c: Combattant) -> bool:
	return c.etats.values().any(func(info: Dictionary) -> bool: return info.get("endormi", false))


## Morts-vivants sans esprit et créatures artificielles ne connaissent pas la peur.
func _sans_peur(c: Combattant) -> bool:
	return c.moral_immunise or (c.type_creature in ["mort_vivant", "artificiel", "construct"] and c.intelligence <= 6)


## Repli individuel (profils de [02]) : un monstre qui passe sous 25 % de ses PV teste son
## moral seul (Sagesse DD 10) ; raté, il fuit.
func _tester_le_repli(c: Combattant) -> void:
	if not c.repli_sous_25 or c.moral_sous_25_teste or c.en_fuite or c.pv <= 0 or c.pv * 4 >= c.pv_max or _sans_peur(c):
		return
	c.moral_sous_25_teste = true
	if flux.reussite(RegleReussite.chance(c.bonus_sauvegarde("sagesse"), int(reglages.valeur("combat.dd_moral", 10)), c.avantage_moral)):
		return
	c.en_fuite = true
	_noter("%s, gravement blessé, prend la fuite." % c.nom)


func _verifier_fin() -> void:
	if not issue.is_empty():
		return
	var monstres := combattants.filter(func(c: Combattant) -> bool: return c.camp == Combattant.MONSTRES)
	var joueur := combattants.filter(func(c: Combattant) -> bool: return c.camp == Combattant.JOUEUR)
	if not monstres.any(func(c: Combattant) -> bool: return c.est_present() and c.pv > 0):
		issue = "monstres_fuient" if monstres.any(func(c: Combattant) -> bool: return c.sorti) \
			and not monstres.any(func(c: Combattant) -> bool: return c.mort) else "victoire"
	elif not joueur.any(func(c: Combattant) -> bool: return c.est_debout()):
		issue = "heros_fuient" if joueur.any(func(c: Combattant) -> bool: return c.sorti) \
			and not joueur.any(func(c: Combattant) -> bool: return c.est_present()) else "defaite"
	if not issue.is_empty():
		_noter("Fin du combat : %s." % issue)
		_relever_les_tombes()
		evenement.emit(&"fin_combat", {"issue": issue})


## Après le combat (2.8) : un allié conscient stabilise ceux qui sont à 0 PV ; sinon
## chacun lance ses jets contre la mort jusqu'au bout.
func _relever_les_tombes() -> void:
	var conscient := combattants.any(func(c: Combattant) -> bool: return c.camp == Combattant.JOUEUR and c.est_debout())
	for c in combattants:
		if not c.est_personnage or c.mort or c.sorti or c.pv > 0 or c.stable:
			continue
		if conscient:
			c.stable = true
			_noter("%s est stabilisé par ses compagnons." % c.nom)
			continue
		if mort_rare():
			# Laissé pour mort : les vainqueurs partent, le héros à terre est stable.
			c.stable = true
			_noter("%s est laissé pour mort, mais respire encore." % c.nom)
			continue
		while not c.stable and not c.mort:
			_jet_contre_la_mort(c)


## Ce que le combat rend à la partie ([02] 2.1) : issue, morts, fuyards, PV, XP.
func bilan() -> Dictionary:
	var xp := 0
	for c in combattants:
		if c.camp != Combattant.MONSTRES:
			continue
		var fiche := catalogue.fiche(c.fiche_id)
		var xp_fiche := int(fiche.valeur("xp_donnee", 0)) if fiche else 0
		if c.mort or c.rendu:
			xp += xp_fiche
		elif c.sorti:
			xp += xp_fiche / 2
	return {
		"issue": issue,
		"rounds": round,
		"morts": combattants.filter(func(c: Combattant) -> bool: return c.mort).map(func(c: Combattant) -> String: return c.id),
		"fuyards": combattants.filter(func(c: Combattant) -> bool: return c.sorti).map(func(c: Combattant) -> String: return c.id),
		"a_terre": combattants.filter(func(c: Combattant) -> bool: return c.est_present() and c.pv <= 0).map(func(c: Combattant) -> String: return c.id),
		"pv": _pv_des_personnages(),
		"xp": xp,
	}


func _pv_des_personnages() -> Dictionary:
	var pv := {}
	for c in combattants:
		if c.est_personnage:
			pv[c.id] = c.pv
	return pv


# --- IA ----------------------------------------------------------------------

## Joue le tour de c avec l'IA puis le termine.
func jouer_ia(c: Combattant) -> void:
	if c == null or c != acteur():
		return
	if c.en_fuite:
		_ia_fuir(c)
	elif c.camp == Combattant.JOUEUR:
		_ia_personnage(c)
	else:
		_ia_monstre(c)
	if issue.is_empty() and acteur() == c:
		finir_tour()


## IA des monstres ([02] 2.7, version J1) : une créature qui a une attaque à distance
## tire tant qu'elle n'est pas au contact ; la meute vise la cible qu'un allié touche
## déjà ; sinon la cible la plus proche, puis la plus blessée.
func _ia_monstre(c: Combattant) -> void:
	var cibles := ennemis_de(c).filter(func(e: Combattant) -> bool: return e.est_debout())
	if cibles.is_empty():
		# Mort rare : un monstre « ignore » ne frappe jamais un héros à terre (profils de [02]).
		if mort_rare() and c.a_terre != "achever":
			return
		cibles = ennemis_de(c)
	if cibles.is_empty():
		return
	cibles = _cibles_vues(c, cibles)
	if _ia_reveiller(c):
		return
	if _ia_pouvoir_de_zone(c, cibles):
		return
	if _ia_achever(c):
		return
	var tirs := c.attaques_a_distance()
	# Rôle « melee » : va au contact, ne tire que s'il n'a aucune attaque au contact. Un
	# monstre Agressif (orc) fonce au contact et ne lance jamais sa javeline ([02], 15 déc.).
	if (c.role == "melee" or c.capacite(&"capacites-agressif") != null) and not c.attaques_au_contact().is_empty():
		tirs = []
	if not tirs.is_empty() and ennemis_debout_au_contact(c).is_empty():
		var tir := _meilleure_attaque(c, tirs)
		var cible := _choisir_cible(c, cibles, tir) if not c.cibles_preferees.is_empty() else _plus_faible(c, cibles)
		if not _peut_viser(c, cible, tir):
			_s_approcher(c, cible, int(tir["portee"]))
		else:
			_degager_la_ligne(c, cible, int(tir["portee"]))
		if c.est_debout() and _peut_viser(c, cible, tir) and ennemis_debout_au_contact(c).is_empty():
			attaquer(c, cible, c.attaques.find(tir))
			_finir_les_attaques(c, tir)
			_tenter_de_se_cacher(c)
			return
	var cible := _plus_proche(c, cibles)
	if c.profil == "meute":
		var visees := cibles.filter(func(e: Combattant) -> bool: return allies_de(c).any(func(x: Combattant) -> bool: return x.est_debout() and au_contact(x, e)))
		if not visees.is_empty():
			cible = _plus_proche(c, visees)
	# Multiattaque « (ou Griffe paralysante) » : l'attaque à part sert seule tant que la cible
	# n'est pas paralysée, puis la série sans elle (goule 2024, [02] 15 déc.).
	var a_part := c.attaques_au_contact().filter(func(a: Dictionary) -> bool:
		return not c.attaque_a_part.is_empty() and RecettesMonstres.nom_normalise(str(a["nom"])).begins_with(c.attaque_a_part))
	var serie := c.attaques_au_contact().filter(func(a: Dictionary) -> bool: return not a_part.has(a))
	if serie.is_empty():
		serie = c.attaques_au_contact()
	var coup := _meilleure_attaque(c, serie)
	if coup.is_empty():
		return
	if not c.cibles_preferees.is_empty():
		cible = _choisir_cible(c, cibles, coup)
	if not a_part.is_empty() and not cible.a_etat(&"etats-paralyse"):
		if not au_contact(c, cible):
			_s_approcher(c, cible, 1)
		if c.est_debout() and au_contact(c, cible) and c.actions > 0:
			attaquer(c, cible, c.attaques.find(a_part[0]))
			c.attaques_restantes = 0
		return
	if not au_contact(c, cible):
		_s_approcher(c, cible, 1)
		_foncer_si_agressif(c, cible)
	if c.est_debout() and au_contact(c, cible) and c.actions > 0:
		attaquer(c, cible, c.attaques.find(coup))
		# Multiattaque (recettes de [02]) : les autres attaques de l'action, chacune à son
		# tour (morsure puis griffes, épée puis Absorption de vie).
		var rang_dans_la_serie := serie.find(coup)
		while issue.is_empty() and c.est_debout() and c.attaques_restantes > 0:
			rang_dans_la_serie = (rang_dans_la_serie + 1) % serie.size()
			var suivante: Dictionary = serie[rang_dans_la_serie]
			var a_portee := ennemis_de(c).filter(func(e: Combattant) -> bool: return e.est_debout() and _peut_viser(c, e, suivante))
			if a_portee.is_empty():
				break
			var visee: Combattant = cible if a_portee.has(cible) else _plus_faible(c, a_portee)
			attaquer(c, visee, c.attaques.find(suivante))


## Agressif (orc) : encore loin après son déplacement, il fonce vers la cible en action
## bonus (déplacement doublé).
func _foncer_si_agressif(c: Combattant, cible: Combattant) -> void:
	if not c.est_debout() or au_contact(c, cible) or c.actions_bonus <= 0 or c.capacite(&"capacites-agressif") == null:
		return
	c.actions_bonus -= 1
	c.deplacement += c.vitesse()
	_noter("%s fonce vers %s (Agressif)." % [c.nom, cible.nom])
	_s_approcher(c, cible, 1)


## Une « attaque » sans jet d'attaque (Absorption de vie 2024 : JS Con DD 13) : la cible
## subit les dégâts si elle rate sa sauvegarde, rien sinon.
func _resoudre_par_sauvegarde(a: Combattant, cible: Combattant, attaque: Dictionary) -> Dictionary:
	var jet: Dictionary = attaque["sauvegarde"]
	var stat := str(jet.get("stat", "constitution"))
	var reussite := flux.reussite(RegleReussite.chance(cible.bonus_sauvegarde(stat), int(jet.get("dd", 10))))
	a.cache = 0
	var resultat := {"touche": not reussite, "critique": false, "degats": 0, "chance": 0, "avantage": 0}
	if reussite:
		_noter("%s : %s de %s, sauvegarde de %s DD %d réussie." % [cible.nom, attaque["nom"], a.nom, stat, int(jet.get("dd", 10))])
		_dire(cible, "Résiste")
		return resultat
	var degats := RegleReussite.degats(flux, attaque["des"], false, "")
	_noter("%s : %s de %s, sauvegarde de %s DD %d ratée : %d dégâts." % [cible.nom, attaque["nom"], a.nom, stat, int(jet.get("dd", 10)), degats])
	resultat["degats"] = infliger_degats(cible, degats, str(attaque["type"]), false, a)
	if cible.est_present() and cible.pv > 0:
		_declencher(a, "attaque_touchee", cible, attaque, resultat.merged({"sauvegarde_ratee": true}))
	return resultat


## Mort rare, profil « achever » (liche, vampire…) : sans ennemi debout au contact, il frappe
## un héros à terre à sa portée (coup sans risque). Vrai s'il l'a fait.
func _ia_achever(c: Combattant) -> bool:
	if not mort_rare() or c.a_terre != "achever" or not ennemis_debout_au_contact(c).is_empty():
		return false
	var coup := _meilleure_attaque(c, c.attaques_au_contact())
	if coup.is_empty():
		return false
	for e in ennemis_de(c):
		if e.est_present() and e.pv <= 0 and _peut_viser(c, e, coup) and c.actions > 0:
			_noter("%s achève %s." % [c.nom, e.nom])
			attaquer(c, e, c.attaques.find(coup))
			return true
	return false


## La cible selon les préférences du profil de [02], dans l'ordre : chaque critère départage
## les égalités du précédent, la distance en dernier. Au contact, seules les cibles qu'il peut
## atteindre ce tour comptent (s'il y en a).
func _choisir_cible(c: Combattant, cibles: Array, attaque: Dictionary) -> Combattant:
	var candidates := cibles.duplicate()
	if Combattant.est_au_contact(attaque):
		var proches := candidates.filter(func(e: Combattant) -> bool: return distance_entre(c, e) <= c.vitesse() + int(attaque["portee"]))
		if not proches.is_empty():
			candidates = proches
	else:
		var visables := candidates.filter(func(e: Combattant) -> bool: return _peut_viser(c, e, attaque))
		if not visables.is_empty():
			candidates = visables
	var moyenne := _degats_moyens(attaque) * c.attaques_par_action
	var cles := {}
	for e: Combattant in candidates:
		var cle: Array = []
		for critere: Variant in c.cibles_preferees:
			match str(critere).get_slice(" ", 0):
				"cible_de_la_meute":
					cle.append(0 if allies_de(c).any(func(x: Combattant) -> bool: return x.est_debout() and au_contact(x, e)) else 1)
				"isolee":
					# Isolée : aucun allié debout à 2 cases ou moins, et atteignable ce tour-ci ([02], 15 déc.).
					cle.append(0 if distance_entre(c, e) <= c.vitesse() + 1
						and not allies_de(e).any(func(x: Combattant) -> bool: return x.est_debout() and distance_entre(x, e) <= 2) else 1)
				"plus_fragile":
					cle.append(e.pv)
				"peut_faire_tomber":
					cle.append(0 if e.pv <= moyenne else 1)
				"lanceur_ou_soigneur":
					cle.append(0 if e.mana_depart > 0 or not e.sorts.is_empty() else 1)
				"mieux_touchee":
					cle.append(-chance_de_toucher(c, e, attaque))
				_:
					cle.append(distance_entre(c, e)) # plus_proche, entre_dans_la_zone, bloque_la_fuite
		cle.append(distance_entre(c, e))
		# À distance égale, la proie qui a le moins de PV ([02], 15 déc., sim_combat.py).
		cle.append(e.pv)
		cles[e] = cle
	candidates.sort_custom(func(a: Combattant, b: Combattant) -> bool:
		var ka: Array = cles[a]
		var kb: Array = cles[b]
		for i in ka.size():
			if ka[i] != kb[i]:
				return ka[i] < kb[i]
		return false)
	return candidates[0]


## Pouvoir de zone d'un monstre (Souffle, Jet d'acide, Chant envoûtant), s'il est prêt et
## touche au moins un ennemi : il prend l'action. Vrai s'il a été utilisé.
func _ia_pouvoir_de_zone(c: Combattant, cibles: Array) -> bool:
	if c.actions <= 0 or cibles.is_empty():
		return false
	for fiche in c.capacites:
		if str(fiche.valeur("type_action", "")) != "action":
			continue
		var cle := String(fiche.identifiant)
		if c.ressources.has(cle) and int(c.ressources[cle]) <= 0:
			continue
		for brique: Dictionary in fiche.valeur("effets", []):
			if brique.get("brique") != "zone":
				continue
			var forme := str(brique.get("forme", ""))
			# Une taille vide dans la fiche (null) compte pour 0.
			var taille := int(brique["taille"]) if brique.get("taille") is float or brique.get("taille") is int else 0
			var touches: Array[Combattant] = []
			if forme == "aura":
				# Un seul chant par combat pour le groupe (Proposé (provisoire), comme sim_combat.py de [02]).
				if pouvoirs_de_groupe_utilises.has("%s|%s" % [c.camp, cle]):
					continue
				for e in ennemis_de(c):
					if e.est_debout() and distance_entre(c, e) <= taille:
						touches.append(e)
			else:
				var visee: Combattant = _plus_proche(c, cibles)
				if visee == null or distance_entre(c, visee) > taille:
					continue
				var cases := grille.cases_de_zone(forme, c.case, taille, visee.case - c.case)
				for e in ennemis_de(c):
					if e.est_present() and empreinte(e.case, e.taille).any(func(x: Vector2i) -> bool: return cases.has(x)):
						touches.append(e)
			if touches.is_empty():
				continue
			c.actions -= 1
			if c.ressources.has(cle):
				c.ressources[cle] = int(c.ressources[cle]) - 1
			if forme == "aura":
				pouvoirs_de_groupe_utilises["%s|%s" % [c.camp, cle]] = true
			_noter("%s utilise %s." % [c.nom, fiche.nom])
			for e in touches:
				for effet: Dictionary in brique.get("a_l_apparition", []):
					_appliquer_brique(effet, c, e, {}, cle)
			_verifier_fin()
			return true
	return false


## IA d'un personnage du joueur (combat calculé, ou si le joueur la demande).
func _ia_personnage(c: Combattant) -> void:
	var cibles := ennemis_de(c).filter(func(e: Combattant) -> bool: return e.est_debout())
	if cibles.is_empty():
		# Plus qu'un ennemi endormi ou neutralisé : on va le frapper au lieu d'attendre
		# qu'il se réveille ([02], 15 déc. : T16, un worg endormi restait seul des rounds).
		cibles = ennemis_de(c).filter(func(e: Combattant) -> bool: return e.est_present() and e.pv > 0 and not e.en_fuite)
	if cibles.is_empty():
		return
	cibles = _cibles_vues(c, cibles)
	if _ia_reveiller(c):
		return
	if c.pv * 2 <= c.pv_max and c.capacite(&"capacites-second-souffle") and int(c.ressources.get("capacites-second-souffle", 0)) > 0:
		utiliser_capacite(c, &"capacites-second-souffle")
	_ia_s_ecarter(c, cibles)
	if _ia_sort(c, cibles):
		return
	var distances := c.attaques_a_distance()
	var au_contact_seul := c.attaques_au_contact()
	_ia_marquer(c, cibles, not distances.is_empty() and (au_contact_seul.is_empty() \
		or _degats_moyens(distances[0]) > _degats_moyens(au_contact_seul[0])))
	var contact := c.attaques_au_contact()
	if not distances.is_empty() and (contact.is_empty() or _degats_moyens(distances[0]) > _degats_moyens(contact[0])):
		var tir := _meilleure_attaque(c, distances)
		var cible := _plus_faible(c, cibles)
		if not _peut_viser(c, cible, tir):
			_s_approcher(c, cible, int(tir["portee"]))
		if _peut_viser(c, cible, tir):
			attaquer(c, cible, c.attaques.find(tir))
			_finir_les_attaques(c, tir)
		return
	var cible := _plus_proche(c, cibles)
	if not au_contact(c, cible):
		_s_approcher(c, cible, 1)
	var coup := _meilleure_attaque(c, contact)
	if coup.is_empty() or not c.est_debout():
		return
	var a_portee := cibles.filter(func(e: Combattant) -> bool: return e.est_present() and au_contact(c, e))
	if a_portee.is_empty():
		return
	attaquer(c, _plus_faible(c, a_portee), c.attaques.find(coup))
	_finir_les_attaques(c, coup)
	var encore := ennemis_de(c).filter(func(e: Combattant) -> bool: return e.est_debout() and au_contact(c, e))
	if issue.is_empty() and not encore.is_empty() and c.capacite(&"capacites-fougue-action-supplementaire") \
			and int(c.ressources.get("capacites-fougue-action-supplementaire", 0)) > 0:
		utiliser_capacite(c, &"capacites-fougue-action-supplementaire")
		attaquer(c, _plus_faible(c, encore), c.attaques.find(coup))
		_finir_les_attaques(c, coup)


## Le tireur (ou le lanceur) s'écarte d'abord quand un seul ennemi debout est à 3 cases ou
## moins ; s'il y en a 2 ou plus, il reste pour un sort de zone ([02], 15 déc., sim_combat.py).
## Il va le plus loin possible de cet ennemi, sans finir au contact d'un autre.
func _ia_s_ecarter(c: Combattant, cibles: Array) -> void:
	var distances := c.attaques_a_distance()
	var contact := c.attaques_au_contact()
	if distances.is_empty() or c.deplacement <= 0 or (not contact.is_empty() and _degats_moyens(distances[0]) <= _degats_moyens(contact[0])):
		return
	var proches := cibles.filter(func(e: Combattant) -> bool: return distance_entre(c, e) <= 3)
	if proches.size() != 1:
		return
	var menace: Combattant = proches[0]
	var accessibles := cases_accessibles(c)
	var meilleure := c.case
	var meilleure_distance := distance_entre(c, menace)
	var meilleur_cout := 0
	for case: Vector2i in accessibles:
		if ennemis_de(c).any(func(e: Combattant) -> bool: return e != menace and e.est_debout() \
				and _distance_empreintes(case, c.taille, e.case, e.taille) <= 1):
			continue
		var d := _distance_empreintes(case, c.taille, menace.case, menace.taille)
		var cout: int = accessibles[case]["cout"]
		if d > meilleure_distance or (d == meilleure_distance and cout < meilleur_cout):
			meilleure = case
			meilleure_distance = d
			meilleur_cout = cout
	if meilleure != c.case:
		deplacer(c, meilleure)


## Les attaques qui restent de l'action Attaquer, sur l'ennemi debout le plus faible à portée.
func _finir_les_attaques(c: Combattant, attaque: Dictionary) -> void:
	while issue.is_empty() and c.est_debout() and c.attaques_restantes > 0:
		var a_portee := ennemis_de(c).filter(func(e: Combattant) -> bool: return e.est_debout() and _peut_viser(c, e, attaque))
		if a_portee.is_empty():
			return
		attaquer(c, _plus_faible(c, a_portee), c.attaques.find(attaque))


## Sans ennemi au contact, secouer un allié endormi au contact. Les bêtes et les monstres
## d'Intelligence 5 ou moins ne le font pas ([02], 15 déc. : aucun profil ne le prévoit).
func _ia_reveiller(c: Combattant) -> bool:
	if not ennemis_debout_au_contact(c).is_empty():
		return false
	if c.camp == Combattant.MONSTRES and (c.type_creature == "bete" or c.intelligence <= 5):
		return false
	for allie in allies_de(c):
		if raison_reveiller(c, allie).is_empty():
			return reveiller(c, allie).is_empty()
	return false


## Sorts à mana d'un héros joué par l'IA (Proposé (provisoire), fil [06]) : une zone qui prend au
## moins 2 ennemis et aucun allié, sinon Projectile magique pour achever un ennemi debout
## que les dégâts moyens suffisent à tuer. Sans déplacement préalable.
func _ia_sort(c: Combattant, cibles: Array) -> bool:
	if c.sorts.is_empty():
		return false
	# Soins d'abord (Proposé (provisoire), fil [06]) : l'allié à terre ou sous la moitié de ses PV le
	# plus bas, avec le sort qu'on peut lancer (l'action bonus d'abord, Mot de guérison).
	var blesses := ([c] + allies_de(c)).filter(func(x: Combattant) -> bool: return x.est_present() and x.pv * 2 <= x.pv_max)
	blesses.sort_custom(func(a: Combattant, b: Combattant) -> bool: return float(a.pv) / a.pv_max < float(b.pv) / b.pv_max)
	var soins := c.sorts.filter(func(f: FicheData) -> bool: return _sort_de_soin(f))
	soins.sort_custom(func(a: FicheData, b: FicheData) -> bool: return _action_du_sort(a) == "action_bonus" and _action_du_sort(b) != "action_bonus")
	for blesse in blesses:
		for fiche: FicheData in soins:
			if raison_sort(c, fiche.identifiant, blesse.case).is_empty():
				var bonus := _action_du_sort(fiche) == "action_bonus"
				lancer_sort(c, fiche.identifiant, blesse.case)
				return not bonus and c.actions <= 0
	# Renfort de concentration (Bénédiction, Bouclier de la foi) sur soi, une fois.
	if c.concentration == &"":
		for fiche in c.sorts:
			if _sort_de_protection(fiche) and not _sort_de_soin(fiche) and fiche.identifiant != &"sorts-armure-de-mage" \
					and bool(fiche.valeur("concentration", false)) and raison_sort(c, fiche.identifiant, c.case).is_empty():
				var bonus := _action_du_sort(fiche) == "action_bonus"
				lancer_sort(c, fiche.identifiant, c.case)
				if not bonus:
					return true
				break
	if c.actions <= 0:
		return false
	# Armure de mage d'abord, tant qu'aucun ennemi n'est à 6 cases.
	if not c.armure_de_mage and c.sans_armure and raison_sort(c, &"sorts-armure-de-mage", c.case).is_empty() \
			and not ennemis_de(c).any(func(e: Combattant) -> bool: return e.est_debout() and distance_entre(c, e) <= 6):
		return lancer_sort(c, &"sorts-armure-de-mage", c.case).is_empty()
	var meilleur := {}
	var meilleur_score := 0
	for fiche in c.sorts:
		var id := fiche.identifiant
		if not Combat.marque_du_sort(fiche).is_empty():
			continue # Marque du chasseur, Maléfice : posés par _ia_marquer
		if SORTS_UNE_FOIS.has(id) and _deja_lances.has("%s|%s" % [c.id, id]):
			continue
		var zone := not str(fiche.valeur("forme_zone", "")).is_empty() and int(fiche.valeur("zone", 0)) > 0
		var des: Dictionary = fiche.valeur("des", {})
		var moyenne := int(des.get("nombre", 0)) * (int(des.get("faces", 1)) + 1) / 2 + int(des.get("bonus", 0))
		# Sommeil : seules comptent les cibles qui peuvent s'endormir ([02], 15 déc.).
		var endormant := not _etat_en_deux_temps(fiche).is_empty()
		for e: Combattant in cibles:
			if not raison_sort(c, id, e.case).is_empty():
				continue
			var score := 0
			if zone:
				var cases := cases_du_sort(c, fiche, e.case)
				var ennemis := 0
				var allies := 0
				for autre in combattants:
					if not autre.est_present() or autre == c:
						continue
					if Combat.empreinte(autre.case, autre.taille).any(func(x: Vector2i) -> bool: return cases.has(x)):
						if autre.camp == c.camp:
							allies += 1
						elif autre.est_debout() and not (endormant and _ne_dort_pas(autre)):
							ennemis += 1
				score = ennemis * 10 if ennemis >= 2 and allies == 0 else 0
			elif e.est_debout() and e.pv <= moyenne:
				score = 5
			if score > meilleur_score:
				meilleur_score = score
				meilleur = {"id": id, "case": e.case}
	if meilleur.is_empty():
		return false
	_deja_lances["%s|%s" % [c.id, meilleur["id"]]] = true
	return lancer_sort(c, meilleur["id"], meilleur["case"]).is_empty()


## Les dés et le type de la marque d'un sort (Marque du chasseur : recette de [02], 1d6 de
## force à chaque coup ; Maléfice : 1d6 nécrotique de la fiche), ou {} pour un autre sort.
static func marque_du_sort(fiche: FicheData) -> Dictionary:
	if fiche == null:
		return {}
	for brique: Dictionary in fiche.valeur("effets", []):
		if brique.get("brique") == "declencheur" and (brique.get("condition", []) as Array).has("cible_marquee"):
			for effet: Dictionary in brique.get("effets", []):
				if effet.get("brique") == "degats":
					var des: Dictionary = effet.get("des", {})
					return {"des": Vector3i(int(des.get("nombre", 1)), int(des.get("faces", 6)), int(des.get("bonus", 0))),
						"type": str(effet.get("type", "force"))}
	# « marque_du_chasseur_malefice » dans l'app, « etats-marque-du-chasseur-malefice » importé.
	if str(fiche.valeur("etat_inflige", "")).trim_prefix("etats-").replace("-", "_").begins_with("marque_du_chasseur"):
		var des_fiche: Dictionary = fiche.valeur("des", {})
		return {"des": Vector3i(int(des_fiche.get("nombre", 1)), int(des_fiche.get("faces", 6)), int(des_fiche.get("bonus", 0))),
			"type": str(fiche.valeur("degats_type", "necrotique"))}
	return {}


## Pose (ou déplace) la marque en action bonus sur l'ennemi que c va frapper : gratuite avec
## Ennemi juré (sort_sans_mana) ou quand la cible marquée est tombée (D&D), sinon au prix
## du sort de niveau 1. Concentration.
func _ia_marquer(c: Combattant, cibles: Array, au_tir: bool) -> void:
	if c.actions_bonus <= 0 or cibles.is_empty():
		return
	var actuelle := _par_id(str(c.marque.get("cible", "")))
	if actuelle != null and actuelle.est_present() and actuelle.pv > 0:
		return
	var visee: Combattant = _plus_faible(c, cibles) if au_tir else _plus_proche(c, cibles)
	for fiche in c.sorts:
		var marque := Combat.marque_du_sort(fiche)
		if marque.is_empty() or grille.distance(c.case, visee.case) > int(fiche.valeur("portee", 18)):
			continue
		var deplacee := not c.marque.is_empty() and str(c.marque.get("origine", "")) == String(fiche.identifiant)
		var gratuite := false
		for m: Dictionary in c.modificateurs:
			if m.get("chiffre") == "sort_sans_mana" and str(m.get("valeur", "")) == String(fiche.identifiant) \
					and int(c.ressources.get(str(m.get("origine", "")), 0)) > 0:
				gratuite = true
				if not deplacee:
					c.ressources[str(m["origine"])] = int(c.ressources[str(m["origine"])]) - 1
				break
		var cout := Mana.cout(int(fiche.valeur("niveau", 1)), reglages)
		if not deplacee and not gratuite:
			if c.mana < cout:
				continue
			c.mana -= cout
		if not deplacee:
			finir_concentration(c)
			c.concentration = fiche.identifiant
		c.actions_bonus -= 1
		c.marque = {"cible": visee.id, "des": marque["des"], "type": marque["type"], "origine": String(fiche.identifiant)}
		_noter("%s marque %s (%s)." % [c.nom, visee.nom, fiche.nom])
		return


## Fuite agile : après un tir, se cacher en action bonus si l'endroit s'y prête.
func _tenter_de_se_cacher(c: Combattant) -> void:
	if issue.is_empty() and c.est_debout() and c.actions_bonus > 0 and _action_bonus_permise(c, "se_cacher") \
			and raison_cachette(c).is_empty():
		utiliser_capacite(c, &"capacites-se-cacher", true)


## Le camp ne vise que ce que ses unités voient ([02] 2.3) ; s'il ne voit personne, il va
## vers les bruits (toutes les cibles restent connues : se cacher viendra ensuite).
func _cibles_vues(c: Combattant, cibles: Array) -> Array:
	var vues := cibles.filter(func(e: Combattant) -> bool: return camp_voit(c.camp, e))
	return vues if not vues.is_empty() else cibles


## Moral brisé : se désengager si possible (action bonus avec Fuite agile, sinon
## l'action), puis gagner le bord du plan et sortir.
func _ia_fuir(c: Combattant) -> void:
	if not ennemis_debout_au_contact(c).is_empty():
		var id_desengager := &"capacites-se-desengager"
		if utiliser_capacite(c, id_desengager, true) != "":
			utiliser_capacite(c, id_desengager)
	var accessibles := cases_accessibles(c)
	var meilleure := c.case
	var meilleur_score := 1000000
	for case: Vector2i in accessibles:
		var score := 0 if _au_bord(case, c.taille) else 1000
		score += int(accessibles[case]["cout"])
		if score < meilleur_score or (score == meilleur_score and _avant(case, meilleure)):
			meilleur_score = score
			meilleure = case
	if meilleure == c.case and not _au_bord(c.case, c.taille):
		# Pas de bord atteignable ce tour : s'éloigner du plus d'ennemis possible.
		for case: Vector2i in accessibles:
			var score := -_distance_aux_ennemis(c, case)
			if score < meilleur_score:
				meilleur_score = score
				meilleure = case
	deplacer(c, meilleure)
	if c.est_debout() and _au_bord(c.case, c.taille):
		c.sorti = true
		_noter("%s s'enfuit du plan." % c.nom)
		evenement.emit(&"fuite", {"id": c.id})
		_verifier_fin()


## Le tireur cherche dans son déplacement la case d'où sa cible a le moins d'abri,
## à portée et sans se mettre au contact d'un ennemi ; à égalité, la case qui l'abrite
## le mieux, puis la plus proche ([02] 2.7, Proposé). Rester sur place compte.
func _degager_la_ligne(c: Combattant, cible: Combattant, portee: int) -> void:
	var accessibles := cases_accessibles(c).duplicate()
	accessibles[c.case] = {"cout": 0}
	var meilleure := c.case
	var meilleur_score := Vector3i(1000000, 0, 0)
	for case: Vector2i in accessibles:
		if _distance_empreintes(case, c.taille, cible.case, cible.taille) > portee:
			continue
		if case != c.case and ennemis_de(c).any(func(e: Combattant) -> bool: return e.est_debout() and _distance_empreintes(case, c.taille, e.case, e.taille) <= 1):
			continue
		var abri_cible := abri_depuis(case, c.taille, c, cible)
		if abri_cible >= GrillePlan.ABRI_TOTAL:
			continue
		# Plus petit = meilleur : abri de la cible, puis abri du tireur (inversé), puis coût.
		var score := Vector3i(abri_cible, -_abri_contre(c, case), int(accessibles[case]["cout"]))
		if score < meilleur_score or (score == meilleur_score and _avant(case, meilleure)):
			meilleur_score = score
			meilleure = case
	if meilleure != c.case:
		deplacer(c, meilleure)


## L'abri d'une créature posée en « coin » face aux ennemis debout : le pire des cas.
func _abri_contre(c: Combattant, coin: Vector2i) -> int:
	var pire := GrillePlan.ABRI_TOTAL
	for e in ennemis_de(c):
		if not e.est_debout():
			continue
		for case_e in empreinte(e.case, e.taille):
			for case_c in empreinte(coin, c.taille):
				pire = mini(pire, grille.abri(case_e, case_c))
	return pire


func _distance_aux_ennemis(c: Combattant, case: Vector2i) -> int:
	var total := 0
	for e in ennemis_de(c):
		total += _distance_empreintes(case, c.taille, e.case, e.taille)
	return total


## Va vers la case accessible la plus proche de la cible (à « portee » cases au plus).
func _s_approcher(c: Combattant, cible: Combattant, portee: int) -> void:
	var accessibles := cases_accessibles(c)
	var meilleure := c.case
	# Hors de portée, on compte les pas du chemin, pas la ligne droite : sinon un rideau
	# d'arbres entre les deux camps bloque tout le monde (forêt dense, fil [06]).
	var chemins := _pas_jusqu_a(cible)
	var meilleure_distance := _distance_d_approche(c.case, c.taille, cible, chemins)
	var meilleur_cout := 0
	var meilleure_bonne := meilleure_distance <= portee and _voit(meilleure, c.taille, c, cible)
	for case: Vector2i in accessibles:
		var d_droite := _distance_empreintes(case, c.taille, cible.case, cible.taille)
		var d := _distance_d_approche(case, c.taille, cible, chemins)
		var cout: int = accessibles[case]["cout"]
		var bonne := d_droite <= portee and _voit(case, c.taille, c, cible)
		var mieux := false
		if bonne != meilleure_bonne:
			mieux = bonne
		elif bonne:
			mieux = cout < meilleur_cout or (cout == meilleur_cout and _avant(case, meilleure))
		else:
			mieux = d < meilleure_distance or (d == meilleure_distance and (cout < meilleur_cout or (cout == meilleur_cout and _avant(case, meilleure))))
		if mieux:
			meilleure = case
			meilleure_distance = d
			meilleur_cout = cout
			meilleure_bonne = bonne
	deplacer(c, meilleure)


## Les pas à faire depuis chaque case libre du plan jusqu'à la cible (une de ses cases ;
## sans compter les créatures), gardés pour le combat : le décor ne bouge pas.
func _pas_jusqu_a(cible: Combattant) -> Dictionary:
	var cle := "%d,%d,%d" % [cible.case.x, cible.case.y, cible.taille]
	if _chemins_vers.has(cle):
		return _chemins_vers[cle]
	var pas := {}
	var file: Array[Vector2i] = []
	for case in Combat.empreinte(cible.case, cible.taille):
		pas[case] = 0
		file.append(case)
	var i := 0
	while i < file.size():
		var case: Vector2i = file[i]
		i += 1
		for v in grille.voisins(case):
			if not pas.has(v) and grille.cout_du_pas(case, v, 0) > 0:
				pas[v] = int(pas[case]) + 1
				file.append(v)
	_chemins_vers[cle] = pas
	return pas


## La distance pour s'approcher : les pas du chemin si on en connaît un (depuis la case de
## coin pour une grande créature), sinon la ligne droite.
func _distance_d_approche(coin: Vector2i, taille: int, cible: Combattant, chemins: Dictionary) -> int:
	var droite := _distance_empreintes(coin, taille, cible.case, cible.taille)
	if not chemins.has(coin):
		return droite
	return maxi(droite, int(chemins[coin]) - (taille - 1))


func _plus_proche(c: Combattant, liste: Array) -> Combattant:
	var meilleur: Combattant = null
	for e: Combattant in liste:
		if meilleur == null:
			meilleur = e
			continue
		var d := distance_entre(c, e)
		var dm := distance_entre(c, meilleur)
		if d < dm or (d == dm and e.pv < meilleur.pv):
			meilleur = e
	return meilleur


func _plus_faible(c: Combattant, liste: Array) -> Combattant:
	var meilleur: Combattant = null
	for e: Combattant in liste:
		if meilleur == null or e.pv < meilleur.pv or (e.pv == meilleur.pv and distance_entre(c, e) < distance_entre(c, meilleur)):
			meilleur = e
	return meilleur


func _meilleure_attaque(_c: Combattant, liste: Array[Dictionary]) -> Dictionary:
	var meilleure := {}
	for attaque in liste:
		if meilleure.is_empty() or _degats_moyens(attaque) > _degats_moyens(meilleure):
			meilleure = attaque
	return meilleure


static func _degats_moyens(attaque: Dictionary) -> float:
	var des_attaque: Vector3i = attaque["des"]
	return des_attaque.x * (des_attaque.y + 1) / 2.0 + des_attaque.z


## Un mot à montrer au-dessus d'un combattant (« Raté », « +6 »…) : pour l'écran seulement.
## « ton » : bien, mal ou neutre, du point de vue de celui qui le porte.
func _dire(c: Combattant, texte: String, ton: String = "neutre") -> void:
	evenement.emit(&"mot", {"id": c.id, "texte": texte, "ton": ton})


func _noter(texte: String) -> void:
	journal.append("R%d — %s" % [round, texte])
