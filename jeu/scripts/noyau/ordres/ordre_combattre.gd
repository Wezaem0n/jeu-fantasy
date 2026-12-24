class_name OrdreCombattre
extends Ordre
## Engager une rencontre et la résoudre par le calcul : le moteur de combat joue tout
## avec l'IA ([02] 2.1 à 2.8). Coûte l'action en cours, quelle que soit la durée en
## rounds ([01], Proposé).
##
## L'ordre vise un groupe de monstres posé sur la case du joueur (Population) : les
## monstres tués ou rendus quittent le groupe pour de bon (pas de respawn, Validé), les
## fuyards y restent. Si ce groupe vient d'être rencontré pendant la marche, le combat se
## joue dans l'action de la marche ; sinon il coûte 1 action. Sans groupe, l'ordre peut
## porter une composition (parties d'essai et tests). Le combat joué au clic viendra
## avec l'écran de combat : ses décisions seront notées comme des ordres de combat.
##
## Après le combat : chaque héros garde ses PV ; un héros stabilisé à 0 PV reprend
## 1 PV à la fin de l'action suivante (D&D 1d4 heures converti par [01], Proposé) ;
## un mort quitte le groupe (succession comprise) ; l'XP des monstres tués (moitié pour
## un fuyard) est partagée à parts égales entre les héros du combat encore vivants
## (Proposé). Le multiplicateur de difficulté (R5) et la cohésion viendront ensuite.

const MAX_MONSTRES: int = 12
## Écart de départ entre les deux camps, en cases (moteur de référence de [02]).
const ECART_DE_DEPART: int = 12

## Combat joué (D2) : les décisions du joueur, dans l'ordre (Combat.appliquer_decision).
## Vide en combat calculé : l'IA joue tout.
var joue: bool = false
var decisions: Array = []

## [{"fiche": "monstres-loup", "nombre": 2}, …] : composition d'essai, sans groupe.
var monstres: Array = []
## Le groupe de monstres visé (id dans Population), ou -1.
var groupe: int = -1

## Le bilan du dernier combat joué par cet ordre (pour l'écran), pas sauvegardé.
var bilan: Dictionary = {}
## L'XP gagnée selon les drapeaux de [03] (bilan["xp"] reste l'XP brute des fiches).
var xp_du_combat: int = 0
var journal_du_combat: Array[String] = []


func _init(composition: Array = [], id_groupe: int = -1) -> void:
	monstres = composition.duplicate(true)
	groupe = id_groupe


static func contre_groupe(id_groupe: int) -> OrdreCombattre:
	return OrdreCombattre.new([], id_groupe)


func type() -> StringName:
	return &"combattre"


func parametres() -> Dictionary:
	var donnees := {"groupe": groupe} if groupe >= 0 else {"monstres": monstres.duplicate(true)}
	if joue:
		donnees["joue"] = true
		donnees["decisions"] = decisions.duplicate(true)
	return donnees


func charger_parametres(donnees: Dictionary) -> void:
	groupe = int(donnees.get("groupe", -1))
	joue = bool(donnees.get("joue", false))
	decisions = []
	for d: Dictionary in donnees.get("decisions", []):
		decisions.append(OrdreCombattre.decision_normalisee(d))
	monstres = []
	for groupe: Dictionary in donnees.get("monstres", []):
		monstres.append({"fiche": str(groupe.get("fiche", "")), "nombre": int(groupe.get("nombre", 0))})


## Les actions que coûte ce combat : 0 pour le groupe rencontré pendant la marche.
## Un groupe venu à la fin d'une action (E7) prend l'action suivante.
func actions(partie: Partie) -> int:
	return 0 if groupe >= 0 and groupe == partie.rencontre_en_attente and not partie.rencontre_par_approche else 1


## La composition du combat : celle du groupe visé, ou celle de l'essai.
func composition(partie: Partie) -> Array:
	if groupe < 0:
		return monstres
	var liste: Array = []
	var membres: Dictionary = partie.population().groupes[groupe]["membres"]
	var noms: Dictionary = partie.population().groupes[groupe].get("noms", {})
	var ids: Array = membres.keys()
	ids.sort()
	for id: StringName in ids:
		var ligne := {"fiche": String(Population.fiche_de_combat(id, partie.catalogue)), "variante": Population.variante_de(id), "nombre": int(membres[id])}
		if noms.has(String(id)):
			ligne["nom"] = str(noms[String(id)])
		liste.append(ligne)
	return liste


func verifier(partie: Partie) -> String:
	if partie.groupe.is_empty():
		return "Aucun héros pour combattre."
	if partie.horloge.actions_restantes() < actions(partie):
		return "Plus d'action aujourd'hui."
	if groupe >= 0:
		if groupe >= partie.population().groupes.size():
			return "Groupe de monstres inconnu."
		var cible: Dictionary = partie.population().groupes[groupe]
		if cible["case"] != partie.position:
			return "Ce groupe n'est pas sur votre case."
		if Population.effectif(cible) == 0:
			return "Il ne reste personne dans ce groupe."
		if Vision.groupe_cache(partie, cible):
			return "Vous n'avez pas encore trouvé ce lieu."
		var quete := partie.quete_du_groupe(cible)
		if not quete.is_empty():
			var raison_site := QueteJ1.raison_combat(quete, cible)
			if not raison_site.is_empty():
				return raison_site
		var raison_lieu := LieuxAExplorer.raison_combat(partie, cible)
		if not raison_lieu.is_empty():
			return raison_lieu
	var liste_monstres := composition(partie)
	if liste_monstres.is_empty():
		return "Aucun monstre dans la rencontre."
	var total := 0
	for ligne: Dictionary in liste_monstres:
		var id := StringName(str(ligne.get("fiche", "")))
		var fiche := partie.catalogue.fiche(id) if partie.catalogue.a(id) else null
		if fiche == null or fiche.categorie != &"monstres":
			return "Monstre inconnu : %s." % ligne.get("fiche", "")
		if int(ligne.get("nombre", 0)) < 1:
			return "Nombre de monstres invalide."
		total += int(ligne.get("nombre", 0))
	if total > MAX_MONSTRES:
		return "Au plus %d monstres par rencontre." % MAX_MONSTRES
	if partie.groupe.all(func(p: Personnage) -> bool: return p.pv <= 0):
		return "Aucun héros en état de combattre."
	return ""


## Les nombres d'une décision relue du JSON remis en entiers.
static func decision_normalisee(d: Dictionary) -> Dictionary:
	var propre := {"type": str(d.get("type", ""))}
	if d.has("case"):
		propre["case"] = [int(d["case"][0]), int(d["case"][1])]
	if d.has("cible"):
		propre["cible"] = str(d["cible"])
	if d.has("attaque"):
		propre["attaque"] = int(d["attaque"])
	if d.has("id"):
		propre["id"] = str(d["id"])
	if d.has("bonus"):
		propre["bonus"] = bool(d["bonus"])
	if d.has("option"):
		propre["option"] = str(d["option"])
	return propre


## Le combat tel qu'il va se jouer : même plan, mêmes dés (flux « combat » du numéro de la
## rencontre). L'écran de combat le prépare pour le jouer au clic ; l'ordre, pour le rejouer.
func preparer_combat(partie: Partie) -> Combat:
	var numero := partie.rencontres_jouees + 1
	partie.groupe_en_combat = groupe
	var plan: GrillePlan = partie.fabrique_de_plan.call(partie, numero)
	partie.groupe_en_combat = -1
	return Religions.preparer_combat(partie, Combat.preparer(plan, partie.groupe, composition(partie),
		Hasard.flux(partie.hasard.seed_partie, "combat", [numero]), partie.catalogue, partie.reglages, ECART_DE_DEPART,
		partie.eclairage_du_combat(groupe)))


## Joue le combat : les décisions du joueur s'il est joué, l'IA pour tout le reste.
static func derouler(combat: Combat, liste_decisions: Array) -> void:
	combat.avancer_jusqu_au_joueur()
	for d: Dictionary in liste_decisions:
		if combat.est_fini():
			break
		combat.appliquer_decision(d)
		combat.avancer_jusqu_au_joueur()
	combat.jouer_jusqu_a_la_fin()


func appliquer(partie: Partie) -> void:
	var cout := actions(partie)
	var combat := preparer_combat(partie)
	partie.rencontres_jouees += 1
	var numero := partie.rencontres_jouees
	var heros := combat.heros()
	OrdreCombattre.derouler(combat, decisions if joue else [])
	bilan = combat.bilan()
	xp_du_combat = OrdreCombattre.xp_selon_options(combat, partie.catalogue, partie.reglages)
	journal_du_combat = combat.journal
	_rendre_a_la_partie(partie, heros)
	var amas := false
	var xp_amas := -1
	if groupe >= 0:
		for c in combat.combattants:
			if c.camp == Combattant.MONSTRES and (c.mort or c.rendu):
				var membres: Dictionary = partie.population().groupes[groupe]["membres"]
				for id: StringName in membres.keys():
					if Population.fiche_de_combat(id, partie.catalogue) == c.fiche_id and int(membres[id]) > 0:
						partie.population().retirer(groupe, id, 1)
						break
		partie.rencontre_en_attente = -1
		partie.rencontre_par_approche = false
		partie.noter_combat(groupe, str(bilan["issue"]))
		var g: Dictionary = partie.population().groupes[groupe]
		# Lieu à explorer : l'amas de tout le site, quand la dernière salle tombe.
		xp_amas = LieuxAExplorer.apres_combat(partie, g)
		amas = xp_amas > 0 if xp_amas >= 0 else bool(g.get("repaire", false)) and Population.effectif(g) == 0
	partie.bus.annoncer(&"combat_fini", {"rencontre": numero, "issue": bilan["issue"], "xp": xp_du_combat,
		"morts": bilan["morts"], "jour": partie.horloge.jour, "groupe": groupe})
	if cout > 0:
		partie.horloge.terminer_actions(cout)
	if str(bilan["issue"]) in ["victoire", "monstres_fuient"]:
		_ramasser_le_butin(partie, combat, numero, amas, xp_amas)


## Le butin du terrain gagné : l'or va à la bourse, les objets restent au sol, « frais »
## (partage sans action) jusqu'à la fin de l'action suivante (R11 de [03]).
## xp_amas : les XP de l'amas d'un lieu à explorer (tout le site), -1 = ceux du combat.
func _ramasser_le_butin(partie: Partie, combat: Combat, numero: int, amas: bool, xp_amas: int = -1) -> void:
	var objets := OrdreCombattre.butin(combat, partie.catalogue)
	var or_pc := 0
	if Tresor.actif():
		var anneau := partie.monde().anneau(partie.position) if partie.lancement else 1
		var monstres: Array = []
		var xp_groupe := 0
		for c in combat.combattants:
			if c.camp != Combattant.MONSTRES:
				continue
			var fiche := partie.catalogue.fiche(c.fiche_id)
			var xp := int(fiche.valeur("xp_donnee", 0)) if fiche else 0
			xp_groupe += xp
			monstres.append({"xp": xp, "type": c.type_creature, "rang": str(fiche.valeur("rang", "")) if fiche else "",
				"tombe": c.mort or c.rendu})
		if xp_amas >= 0:
			xp_groupe = xp_amas
		var tresor := Tresor.tirer(Hasard.flux(partie.hasard.seed_partie, "butin", [numero]), monstres, anneau, amas, xp_groupe)
		or_pc = int(tresor["or_pc"])
		for o: Dictionary in tresor["objets"]:
			o["uid"] = partie.nouvel_uid()
			objets.append(o)
	# Les compagnons à la part présents prennent 10 % de l'or avant la bourse ([03]) ; les
	# objets uniques gardent leurs noms pour la part de leur vente.
	var presents: Array[Personnage] = []
	for c in combat.heros():
		if c.personnage and not c.mort:
			presents.append(c.personnage)
	var a_la_part: Array[String] = []
	for p in presents:
		if p.statut == &"part":
			a_la_part.append(p.identifiant)
	or_pc = OrdreCombattre.partager_l_or(or_pc, presents, partie.reglages)
	for o: Dictionary in objets:
		if Inventaire.est_unique(o) and not a_la_part.is_empty():
			o["parts"] = a_la_part.duplicate()
	if or_pc > 0:
		partie.tresor_pc += or_pc
	if not objets.is_empty():
		partie.deposer_butin(partie.position, objets, 0, true)
	if or_pc > 0 or not objets.is_empty():
		partie.bus.annoncer(&"butin", {"case": [partie.position.x, partie.position.y], "or_pc": or_pc, "objets": objets.duplicate(true)})


## Ce qui reste pour la bourse après la part (10 % chacun, arrondi en dessous au pc) des
## compagnons à la part présents ([03], Proposé (provisoire)).
## L'XP du combat selon les drapeaux de [03] (Proposé, provisoire) : XP des fiches tombées (moitié
## pour les fuyards), × l'écart de niveau (point 4, options B et C), × la difficulté de la
## rencontre face au groupe au début du combat (point 4, option A = R5 : triviale ×0,1,
## facile ×0,5, moyenne et difficile ×1, mortelle ×1,25), × la part des monstres et la
## courbe (points 3b et 2). Le multiplicateur de [01] (xp_combat_mult) vient après.
static func xp_selon_options(combat: Combat, catalogue: Catalogue, reglages: Reglages) -> int:
	var heros := combat.heros()
	var niveau_moyen := 0.0
	for h in heros:
		niveau_moyen += h.personnage.niveau if h.personnage else 1
	niveau_moyen /= maxi(1, heros.size())
	var xp := 0.0
	var xp_rencontre := 0.0
	var nombre := 0
	for c in combat.combattants:
		if c.camp != Combattant.MONSTRES:
			continue
		var fiche := catalogue.fiche(c.fiche_id)
		var xp_fiche := float(fiche.valeur("xp_donnee", 0)) if fiche else 0.0
		xp_rencontre += xp_fiche
		nombre += 1
		var fp := DifficulteRencontre.fp_en_nombre(str(fiche.valeur("fp", "0"))) if fiche else 0.0
		var part := 1.0 if (c.mort or c.rendu) else (0.5 if c.sorti else 0.0)
		xp += xp_fiche * part * OptionsV1.mult_xp_ecart(reglages, fp, niveau_moyen)
	if OptionsV1.xp_selon_difficulte(reglages) and nombre > 0:
		var seuils := DifficulteRencontre.seuils_du_groupe(niveau_moyen, maxi(1, heros.size()))
		var ajustes := xp_rencontre * DifficulteRencontre.multiplicateur(nombre, heros.size())
		xp *= OptionsV1.mult_xp_difficulte(reglages, DifficulteRencontre.difficulte(ajustes, seuils))
	return roundi(xp * OptionsV1.mult_xp_source(reglages, "monstres"))


static func partager_l_or(or_pc: int, presents: Array[Personnage], reglages: Reglages) -> int:
	var reste := or_pc
	for p in presents:
		if p.statut == &"part":
			var part := or_pc * int(reglages.valeur("auberge.part_pourcent", 10)) / 100
			p.part_touchee_pc += part
			reste -= part
	return reste


## Le butin des monstres tués ou rendus (R11 de [03], Proposé (provisoire)) : chaque attaque qui
## porte le nom d'une arme de l'app laisse cette arme, usée. Pas d'or en J1 : les
## monstres n'ont pas de trésor dans leurs fiches (point ouvert à [03]).
static func butin(combat: Combat, catalogue: Catalogue) -> Array:
	var par_nom := {}
	for arme in catalogue.categorie(&"armes"):
		par_nom[arme.nom.to_lower()] = String(arme.identifiant)
	var objets: Array = []
	for c in combat.combattants:
		if c.camp != Combattant.MONSTRES or not (c.mort or c.rendu):
			continue
		var vues := {}
		for attaque: Dictionary in c.attaques:
			var id: String = par_nom.get(str(attaque.get("nom", "")).to_lower(), "")
			if not id.is_empty() and not vues.has(id):
				vues[id] = true
				Inventaire.changer(objets, id, "use", 1)
	return objets


## Les charges dépensées pendant le combat restent dépensées jusqu'au repos (écart E2).
static func _garder_les_charges(c: Combattant, p: Personnage) -> void:
	var niveau_dnd := RegleReussite.niveau_dnd(p.niveau)
	for fiche in c.capacites:
		var id := String(fiche.identifiant)
		var maximum := Combattant.utilisations_de(fiche, niveau_dnd, p)
		if maximum <= 0 or not c.ressources.has(id) or not Repos.charges_gardees(fiche):
			continue
		var utilisees := maximum - int(c.ressources[id])
		if utilisees > 0:
			p.charges_utilisees[id] = utilisees
		else:
			p.charges_utilisees.erase(id)


func _rendre_a_la_partie(partie: Partie, heros: Array[Combattant]) -> void:
	var survivants: Array[Personnage] = []
	for c in heros:
		var p := c.personnage
		p.pv = maxi(0, mini(c.pv, c.pv_max - c.pv_max_aide))
		p.mana_depense += maxi(0, c.mana_depart - c.mana)
		p.armure_de_mage = c.armure_de_mage
		_garder_les_charges(c, p)
		if not c.mort:
			survivants.append(p)
			# 2 fins d'action : celle du combat, puis la suivante.
			p.reprise_dans = 2 if p.pv == 0 else 0
	# Défaite (Règles du jeu) : les survivants se relèvent avec 1 niveau d'épuisement.
	if str(bilan["issue"]) == "defaite":
		for p in survivants:
			partie.ajouter_epuisement(p, 1, "défaite")
	survivants = survivants.filter(func(p: Personnage) -> bool: return not p.mort)
	if not survivants.is_empty():
		# Multiplicateur d'XP de combat ×2, partagé (Validé par Alexandre le 14 décembre ;
		# proposé par [01] : l'XP brute est environ deux fois trop faible face à la table).
		var xp_total := roundi(xp_du_combat * float(partie.reglages.valeur("progression.xp_combat_mult", 1.0)))
		var part := xp_total / survivants.size()
		# Rattrapage ×3 sous le niveau moyen du groupe ([03] R2 ; drapeau).
		var niveau_moyen := 0.0
		var vivants := partie.groupe.filter(func(p: Personnage) -> bool: return not p.mort)
		for p: Personnage in vivants:
			niveau_moyen += p.niveau
		niveau_moyen /= maxi(1, vivants.size())
		var xp_moyenne := Progression.xp_pour_niveau_fractionnaire(niveau_moyen)
		# Affinité ([03]) : la cohésion des présents règle l'XP de −10 % à +10 %, et un
		# élève (Mentor et élève) gagne 10 % de plus.
		var presents: Array[Personnage] = []
		for c in heros:
			if c.personnage:
				presents.append(c.personnage)
		var ids: Array[String] = []
		for p in presents:
			ids.append(p.identifiant)
		var mult_cohesion := Affinites.mult_xp(partie.affinites.cohesion(ids))
		for p in survivants:
			var gain := roundi(part * mult_cohesion * (1.1 if partie.affinites.est_eleve(p, presents) else 1.0))
			if bool(partie.reglages.valeur("progression.rattrapage_x3", true)):
				gain = Progression.xp_creditee(p.xp, gain, xp_moyenne)
			partie.donner_xp(p, gain)
	# Combat gagné : +2 d'affinité entre les présents restés debout (3 fois par jour, [03]).
	if str(bilan["issue"]) in ["victoire", "monstres_fuient"]:
		partie.evenement_affinite("combat_gagne", survivants)
	# Les morts en dernier : la succession lit le groupe tel qu'il est après le combat.
	for c in heros:
		if c.mort:
			partie.faire_mourir(c.personnage, c.cause_de_mort)
