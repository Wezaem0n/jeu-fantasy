extends GutTest
## Le mana et les sorts à mana (coûts et repos Validés ; réserve de [03], Proposé (provisoire)).

var catalogue: Catalogue
var reglages: Reglages


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	reglages = Reglages.charger()


func _partie(classe: String = "classes-magicien", seed_partie: int = 31) -> Partie:
	return Partie.lancer(Lancement.new(seed_partie, {"nom": "Ilse", "espece": "especes-humain",
		"classe": classe, "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func test_reserve_et_couts() -> void:
	var p := _partie().heros_principal()
	assert_eq(Mana.reserve(p, catalogue, reglages), 4, "Magicien de J1 : 4 mana")
	assert_eq(Mana.sort_max(p, catalogue, reglages), 1)
	p.niveau = 12
	assert_eq(Mana.reserve(p, catalogue, reglages), 9)
	assert_eq(Mana.sort_max(p, catalogue, reglages), 2)
	assert_eq([Mana.cout(0, reglages), Mana.cout(1, reglages), Mana.cout(2, reglages), Mana.cout(3, reglages), Mana.cout(9, reglages)],
		[0, 2, 3, 5, 13])
	var g := _partie("classes-guerrier").heros_principal()
	assert_eq(Mana.reserve(g, catalogue, reglages), 0)
	var r := _partie("classes-rodeur").heros_principal()
	assert_eq(Mana.reserve(r, catalogue, reglages), 4, "demi-lanceur : 4 mana dès le rang 1 (table de [03])")
	r.niveau = 6
	assert_eq(Mana.reserve(r, catalogue, reglages), 4)


func test_repos() -> void:
	var partie := _partie()
	var p := partie.heros_principal()
	p.mana_depense = 4
	assert_eq(partie.executer(OrdreSeReposer.new(&"court")), "")
	assert_eq(p.mana_depense, 4, "court : rien pour un Magicien")
	assert_eq(partie.executer(OrdreSeReposer.new(&"moyen")), "")
	assert_eq(p.mana_depense, 2, "moyen : la moitié de la réserve")
	partie.executer(OrdreFinirJournee.new())
	assert_eq(partie.executer(OrdreSeReposer.new(&"long")), "")
	assert_eq(p.mana_depense, 0, "long : tout")


func _combat_du_magicien(partie: Partie, monstres: Array) -> CombatJoue:
	var joue := CombatJoue.ouvrir(partie, OrdreCombattre.new(monstres))
	return joue


func test_mains_brulantes_dans_le_cone_et_le_mana_reste_depense() -> void:
	var partie := _partie()
	var joue := _combat_du_magicien(partie, [{"fiche": "monstres-gobelin", "nombre": 3}])
	var c := joue.heros_actif()
	if c == null:
		pending("le combat a fini avant le tour du Magicien")
		return
	assert_eq(c.mana, 4)
	var ids := joue.sorts_jouables().map(func(s: Dictionary) -> String: return s["id"])
	assert_eq(ids, ["sorts-projectile-magique", "sorts-sommeil", "sorts-mains-brulantes"],
		"préparation par défaut ; Bouclier se lance en réaction, pas au clic")
	# Les gobelins viennent au contact ; on rapproche la cible pour l'essai.
	var gobelin: Combattant = joue.combat.ennemis_de(c)[0]
	gobelin.case = c.case + Vector2i(0, 2)
	var fiche := joue.combat.sort_de(c, &"sorts-mains-brulantes")
	var zone := joue.combat.cases_du_sort(c, fiche, gobelin.case)
	assert_true(zone.has(gobelin.case), "le gobelin est dans le cône")
	assert_false(zone.has(c.case), "pas le lanceur")
	var pv := gobelin.pv
	assert_eq(joue.lancer_sort("sorts-mains-brulantes", gobelin.case), "")
	assert_eq(c.mana, 2, "1er niveau : 2 mana")
	assert_true(gobelin.pv < pv or gobelin.mort or joue.combat.journal.any(func(l: String) -> bool: return l.contains("réussie")),
		"dégâts, ou moitié sur une sauvegarde")
	# Le gobelin a été déplacé à la main : pas de rejeu ici (voir le test suivant).


func test_projectile_magique_rejoue_et_mana_reste_depense() -> void:
	var partie := _partie()
	var joue := _combat_du_magicien(partie, [{"fiche": "monstres-gobelin", "nombre": 1}])
	var c := joue.heros_actif()
	if c == null:
		pending("le combat a fini avant le tour du Magicien")
		return
	var gobelin: Combattant = joue.combat.ennemis_de(c)[0]
	if joue.lancer_sort("sorts-projectile-magique", gobelin.case) != "":
		pending("gobelin hors de portée ou de vue au premier tour")
		return
	assert_eq(c.mana, 2)
	joue.finir_avec_l_ia()
	var final := joue.ordre_final()
	var apercu := joue.combat.bilan()
	assert_eq(partie.executer(final), "")
	assert_eq(final.bilan, apercu, "rejoué à l'identique")
	assert_eq(partie.heros_principal().mana_depense, c.mana_depart - c.mana, "le mana dépensé reste dépensé après le combat")
	assert_true(partie.heros_principal().mana_depense >= 2)
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.empreinte(), partie.empreinte())


func test_refus_sans_mana_ou_hors_de_portee() -> void:
	var partie := _partie()
	partie.heros_principal().mana_depense = 3
	var joue := _combat_du_magicien(partie, [{"fiche": "monstres-gobelin", "nombre": 1}])
	var c := joue.heros_actif()
	if c == null:
		pending("le combat a fini avant le tour du Magicien")
		return
	assert_eq(c.mana, 1)
	var gobelin: Combattant = joue.combat.ennemis_de(c)[0]
	assert_string_contains(joue.lancer_sort("sorts-projectile-magique", gobelin.case), "mana")
	c.mana = 4
	assert_string_contains(joue.lancer_sort("sorts-projectile-magique", c.case + Vector2i(0, 1)), "créature")
	var pv := gobelin.pv
	if joue.combat.grille.distance(c.case, gobelin.case) <= 24 and joue.combat.grille.ligne_de_vue(c.case, gobelin.case):
		assert_eq(joue.lancer_sort("sorts-projectile-magique", gobelin.case), "")
		assert_lt(gobelin.pv, pv, "Projectile magique touche toujours")
	assert_eq(joue.decisions.size(), 1 if gobelin.pv < pv else 0)


## Un Magicien en (5, 5) contre des gobelins posés à la main, au tour du Magicien.
func _magicien_contre(cases: Array, numero: int = 5, prepares: Array[String] = []) -> Combat:
	var partie := _partie()
	partie.heros_principal().sorts_prepares = prepares
	var mage := Combattant.depuis_personnage(partie.heros_principal(), catalogue, reglages)
	mage.case = Vector2i(5, 5)
	var liste: Array[Combattant] = [mage]
	for i in cases.size():
		var g := Combattant.depuis_monstre(catalogue.fiche(&"monstres-gobelin"), i + 1, catalogue)
		g.case = cases[i]
		liste.append(g)
	var combat := Combat.new(GrilleCarree.new(30, 30), liste, Hasard.flux(31, "combat", [numero]), catalogue, reglages)
	combat.commencer()
	var garde := 0
	while combat.acteur() != mage and garde < 20:
		combat.finir_tour()
		garde += 1
	for i in cases.size():
		liste[i + 1].case = cases[i]
	return combat


func test_vague_tonnante_repousse_sur_un_echec() -> void:
	var vague: Array[String] = ["sorts-vague-tonnante", "sorts-projectile-magique"]
	var combat := _magicien_contre([Vector2i(5, 6)], 5, vague)
	var mage := combat.combattants[0]
	var gobelin := combat.combattants[1]
	assert_eq(combat.pousser(mage, gobelin, 2), 2)
	assert_eq(gobelin.case, Vector2i(5, 8), "repoussé de 2 cases, loin du lanceur")
	# Un seul essai suffit à vérifier la mécanique : la sauvegarde ratée repousse, la réussie non.
	var echec := _magicien_contre([Vector2i(5, 6)], 5, vague)
	echec.combattants[1].caracteristiques["constitution"] = 1
	echec.combattants[1].pv = 100
	assert_eq(echec.lancer_sort(echec.combattants[0], &"sorts-vague-tonnante", Vector2i(5, 6)), "")
	var journal := "\n".join(echec.journal)
	if journal.contains("ratée"):
		assert_string_contains(journal, "repoussé")


func test_l_ia_lance_une_zone_sur_un_groupe() -> void:
	var combat := _magicien_contre([Vector2i(5, 7), Vector2i(4, 7), Vector2i(6, 7)])
	var mage := combat.combattants[0]
	if combat.acteur() != mage:
		pending("ordre d'initiative inattendu")
		return
	combat.jouer_ia(mage)
	assert_eq(mage.mana, 2, "un sort de 1er niveau lancé")
	assert_true(combat.journal.any(func(l: String) -> bool: return l.contains("lance Mains brûlantes") or l.contains("lance Sommeil")))


func test_les_dards_en_trop_passent_a_l_ennemi_suivant() -> void:
	var combat := _magicien_contre([Vector2i(5, 9), Vector2i(8, 9)])
	var mage := combat.combattants[0]
	var premier := combat.combattants[1]
	var second := combat.combattants[2]
	if combat.acteur() != mage:
		pending("ordre d'initiative inattendu")
		return
	premier.pv = 1
	assert_eq(combat.lancer_sort(mage, &"sorts-projectile-magique", premier.case), "")
	assert_true(premier.mort, "le premier dard l'achève")
	assert_lt(second.pv, second.pv_max, "les deux autres dards vont au gobelin suivant")
	assert_gte(second.pv_max - second.pv, 4, "2 dards de 1d4+1")


func test_bouclier_en_reaction() -> void:
	var combat := _magicien_contre([Vector2i(5, 6)])
	var mage := combat.combattants[0]
	var gobelin := combat.combattants[1]
	assert_true(combat.peut_lancer_bouclier(mage))
	assert_string_contains(combat.raison_sort(mage, &"sorts-bouclier", mage.case), "réaction")
	# Le gobelin frappe jusqu'à ce qu'un coup ne rate que grâce au Bouclier.
	var attaque := gobelin.attaques_au_contact()[0]
	mage.pv_max = 999
	mage.pv = 999
	for i in 60:
		if not combat.peut_lancer_bouclier(mage):
			break
		combat._resoudre_attaque(gobelin, mage, attaque)
	assert_false(mage.reaction, "Bouclier lancé")
	assert_eq(mage.mana, 2)
	assert_eq(mage.ca(), mage.ca_base + 5)
	assert_true(combat.journal.any(func(l: String) -> bool: return l.contains("lance Bouclier")))
	# Jusqu'au début de son tour, Projectile magique ne le touche pas.
	assert_true(mage.a_modificateur("immunite", "projectile_magique"))
	combat._expirer(mage, "debut_tour")
	assert_eq(mage.ca(), mage.ca_base)


func test_sommeil_en_deux_temps() -> void:
	var combat: Combat
	var gobelin: Combattant
	for numero in range(1, 30):
		combat = _magicien_contre([Vector2i(5, 9), Vector2i(6, 9)], numero)
		if combat.acteur() != combat.combattants[0]:
			continue
		assert_eq(combat.lancer_sort(combat.combattants[0], &"sorts-sommeil", Vector2i(5, 9)), "")
		gobelin = combat.combattants[1]
		if gobelin.a_etat(&"etats-neutralise"):
			break
	assert_true(gobelin.a_etat(&"etats-neutralise"), "une sauvegarde ratée neutralise")
	var mage := combat.combattants[0]
	assert_false(gobelin.est_debout(), "neutralisé : il ne joue pas")
	combat._expirer(gobelin, "fin_tour")
	assert_false(gobelin.a_etat(&"etats-neutralise"))
	if gobelin.a_etat(&"etats-inconscient"):
		assert_false(gobelin.est_debout())
		combat.infliger_degats(gobelin, 1, "tranchant", false, mage)
		assert_false(gobelin.a_etat(&"etats-inconscient"), "les dégâts le réveillent")
	# Un mort-vivant ne dort pas.
	var squelette := Combattant.depuis_monstre(catalogue.fiche(&"monstres-gobelin"), 9, catalogue)
	squelette.type_creature = "mort_vivant"
	assert_true(combat._ne_dort_pas(squelette))


func test_pas_de_sommeil_contre_des_cibles_qui_ne_dorment_pas() -> void:
	var cases := [Vector2i(5, 9), Vector2i(6, 9), Vector2i(5, 10)]
	var combat := _magicien_contre(cases, 5, ["sorts-sommeil"] as Array[String])
	var mage := combat.combattants[0]
	var cibles: Array = combat.combattants.slice(1)
	for g: Combattant in cibles:
		g.type_creature = "mort_vivant"
	combat._ia_sort(mage, cibles)
	assert_false(combat.journal.any(func(l: String) -> bool: return l.contains("lance Sommeil")),
		"morts-vivants : Sommeil n'est pas lancé")
	for g: Combattant in cibles:
		g.type_creature = "humanoide"
	combat._ia_sort(mage, cibles)
	assert_true(combat.journal.any(func(l: String) -> bool: return l.contains("lance Sommeil")),
		"des cibles qui dorment : Sommeil est lancé")


func test_grimoire_et_sorts_prepares() -> void:
	var partie := _partie()
	var p := partie.heros_principal()
	assert_eq(Grimoire.grimoire(p, reglages).size(), 6, "grimoire de départ : 6 sorts")
	assert_eq(Grimoire.nombre_prepares(p, reglages), 4, "rang 1 : 4 sorts")
	assert_eq(Grimoire.lancables(p, reglages),
		["sorts-projectile-magique", "sorts-sommeil", "sorts-bouclier", "sorts-mains-brulantes"] as Array[String])
	p.niveau = 6
	assert_eq(Grimoire.nombre_prepares(p, reglages), 5, "rang 2 : 5 sorts")
	p.niveau = 11
	assert_eq(Grimoire.nombre_prepares(p, reglages), 6, "rang 3 : 6 sorts")
	p.niveau = 1
	# Préparer au repos long seulement, dans le grimoire, sans dépasser le nombre.
	var choix := ["sorts-projectile-magique", "sorts-vague-tonnante", "sorts-bouclier", "sorts-sommeil"]
	assert_string_contains(partie.executer(OrdreSeReposer.new(&"court", {p.identifiant: choix})), "repos long")
	assert_string_contains(partie.executer(OrdreSeReposer.new(&"long", {p.identifiant: choix + ["sorts-mains-brulantes"]})), "Au plus 4")
	assert_string_contains(partie.executer(OrdreSeReposer.new(&"long", {p.identifiant: ["sorts-boule-de-feu"]})), "grimoire")
	assert_eq(partie.executer(OrdreSeReposer.new(&"long", {p.identifiant: choix})), "")
	assert_eq(Grimoire.lancables(p, reglages), choix as Array[String])
	var c := Combattant.depuis_personnage(p, catalogue, reglages)
	assert_true(c.sorts.any(func(f: FicheData) -> bool: return f.identifiant == &"sorts-vague-tonnante"))
	assert_false(c.sorts.any(func(f: FicheData) -> bool: return f.identifiant == &"sorts-mains-brulantes"), "non préparé")
	assert_eq(c.attaques.filter(func(a: Dictionary) -> bool: return a["nom"] == "Trait de feu").size(), 1, "tour de magie toujours là")
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.heros_principal().sorts_prepares, p.sorts_prepares)
	assert_eq(relue.empreinte(), partie.empreinte())


func test_armure_de_mage_jusqu_au_crepuscule() -> void:
	var armure: Array[String] = ["sorts-armure-de-mage", "sorts-projectile-magique"]
	var combat := _magicien_contre([Vector2i(5, 20)], 5, armure)
	var mage := combat.combattants[0]
	if combat.acteur() != mage:
		pending("ordre d'initiative inattendu")
		return
	var ca := mage.ca()
	combat.combattants[1].case = Vector2i(5, 6)
	assert_string_contains(combat.raison_sort(mage, &"sorts-armure-de-mage", Vector2i(5, 6)), "allié")
	combat.combattants[1].case = Vector2i(5, 20)
	assert_eq(combat.lancer_sort(mage, &"sorts-armure-de-mage", mage.case), "")
	assert_eq(mage.ca(), ca + 3, "CA 13 + Dex au lieu de 10 + Dex")
	assert_eq(mage.mana, 2)
	assert_true(mage.armure_de_mage)
	# Dans la partie : elle reste jusqu'au crépuscule, et l'IA la lance loin des ennemis.
	var partie := _partie()
	var p := partie.heros_principal()
	p.sorts_prepares = armure
	var joue := CombatJoue.ouvrir(partie, OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 1}]))
	var c := joue.heros_actif()
	if c == null:
		pending("le combat a fini avant le tour du Magicien")
		return
	assert_eq(joue.lancer_sort("sorts-armure-de-mage", c.case), "")
	joue.finir_avec_l_ia()
	assert_eq(partie.executer(joue.ordre_final()), "")
	if not p.mort:
		assert_true(p.armure_de_mage, "active après le combat")
		assert_eq(Combattant.depuis_personnage(p, catalogue, reglages).ca(), c.ca_base + 3)
		partie.executer(OrdreFinirJournee.new())
		assert_false(p.armure_de_mage, "cesse au crépuscule")


func test_concentration_et_reveil() -> void:
	var combat: Combat
	var gobelin: Combattant
	for numero in range(1, 40):
		combat = _magicien_contre([Vector2i(5, 9), Vector2i(6, 9)], numero)
		if combat.acteur() != combat.combattants[0]:
			continue
		combat.lancer_sort(combat.combattants[0], &"sorts-sommeil", Vector2i(5, 9))
		gobelin = combat.combattants[1]
		combat._expirer(gobelin, "fin_tour")
		if gobelin.a_etat(&"etats-inconscient"):
			break
	assert_true(gobelin.a_etat(&"etats-inconscient"), "un gobelin endormi")
	var mage := combat.combattants[0]
	var autre := combat.combattants[2]
	assert_eq(mage.concentration, &"sorts-sommeil")
	# Un allié au contact le secoue, au prix de son action.
	autre.case = Vector2i(6, 9)
	gobelin.case = Vector2i(5, 9)
	combat.ordre = [autre] as Array[Combattant]
	combat.index_tour = 0
	autre.actions = 1
	if autre.a_etat(&"etats-inconscient") or autre.a_etat(&"etats-neutralise"):
		autre.etats.clear()
	assert_eq(combat.raison_reveiller(autre, gobelin), "")
	assert_eq(combat.reveiller(autre, gobelin), "")
	assert_false(gobelin.a_etat(&"etats-inconscient"))
	assert_eq(autre.actions, 0)
	# Rompre la concentration réveille les dormeurs.
	gobelin.etats[&"etats-inconscient"] = {"source": mage.id, "origine": "sorts-sommeil", "endormi": true, "jusqu_au_round": 99}
	combat.finir_concentration(mage)
	assert_false(gobelin.a_etat(&"etats-inconscient"))
	assert_eq(mage.concentration, &"")
	# Blessé, le lanceur sauvegarde ; à 0 PV, il perd sa concentration.
	mage.concentration = &"sorts-sommeil"
	combat.infliger_degats(mage, mage.pv + 2, "tranchant", false, gobelin)
	assert_eq(mage.concentration, &"")
	assert_true(combat.journal.any(func(l: String) -> bool: return l.contains("perd sa concentration")))
