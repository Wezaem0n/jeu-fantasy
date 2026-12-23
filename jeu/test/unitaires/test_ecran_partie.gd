extends GutTest
## L'écran de partie (B1) : le jour 1 se joue de bout en bout par le modèle de l'écran
## (les mêmes appels que les clics), et la partie rechargée est identique.

const SEED := 20261207
const CHEMIN := "user://tests_b1/partie.sav"

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func after_each() -> void:
	var dossier := DirAccess.open(CHEMIN.get_base_dir())
	if dossier:
		for nom in dossier.get_files():
			DirAccess.remove_absolute(CHEMIN.get_base_dir().path_join(nom))


func _modele() -> ModelePartie:
	var partie := Partie.lancer(Lancement.new(SEED, {"nom": "Aldric", "espece": "especes-nain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	return ModelePartie.depuis_partie(partie, CHEMIN)


## Clique la première action dont le texte contient « debut » ; "" ou la raison.
func _cliquer(m: ModelePartie, debut: String) -> String:
	for section: Dictionary in m.sections():
		for action: Dictionary in section["actions"]:
			if str(action["texte"]).contains(debut) and action.has("ordre"):
				return m.donner(action["ordre"])
	return "pas d'action « %s »" % debut


## Joue les combats en attente (calculés, comme « L'IA finit le combat ») et choisit
## un nouveau chef si le héros principal est mort.
func _combats(m: ModelePartie) -> void:
	for essai in 10:
		if m.partie.chef_a_choisir:
			assert_eq(_cliquer(m, "prend la tête"), "")
		elif m.combat_a_jouer() != null:
			assert_eq(m.combat_termine(m.combat_a_jouer()), "")
		else:
			return


## Vrai si un héros vivant a moins de la moitié de ses PV.
func _blesse(m: ModelePartie) -> bool:
	return m.partie.groupe.any(func(p: Personnage) -> bool: return not p.mort and p.pv * 2 < p.pv_max)


## Marche jusqu'à la case, en finissant les journées quand il le faut.
func _aller(m: ModelePartie, cible: Vector2i) -> void:
	for essai in 60:
		_combats(m)
		if m.partie.position == cible or m.partie.est_terminee():
			return
		if m.partie.horloge.actions_restantes() == 0 or _blesse(m):
			assert_eq(m.finir_journee(), "")
			continue
		assert_eq(m.marcher_vers(cible), "")


func test_la_surbrillance_est_ce_que_la_marche_accepte() -> void:
	var m := _modele()
	var cases := m.atteignables()
	assert_gt(cases.size(), 1)
	for c: Vector2i in cases:
		if c == m.partie.position:
			continue
		var ordre := OrdreMarcher.new(OrdreMarcher.chemin_dans(cases, c))
		assert_eq(ordre.verifier(m.partie), "")
		assert_eq(ordre.pas_faits(m.partie).back(), c, "on y arrive en une action")


func test_le_jour_1_se_joue_au_clic() -> void:
	var m := _modele()
	var partie := m.partie
	assert_true(partie.en_ville())
	# À l'auberge : deux compagnons ; puis la quête du tertre.
	assert_eq(_cliquer(m, "Recruter"), "")
	assert_eq(_cliquer(m, "Recruter"), "")
	assert_eq(partie.groupe.size(), 3)
	assert_eq(_cliquer(m, ": accepter"), "")
	assert_eq(partie.quetes[0]["statut"], "acceptee")
	assert_eq(_cliquer(m, "Construire Maison"), "", "gouverner depuis l'écran")
	var site := QueteJ1.case_du_site(partie.quetes[0])
	_aller(m, site)
	assert_eq(partie.position, site)
	# Le tertre se trouve en explorant si la Perception passive ne l'a pas vu.
	for essai in 4:
		if partie.lieux_trouves.has(str(partie.quetes[0]["site"]["id"])):
			break
		if partie.horloge.actions_restantes() == 0:
			m.finir_journee()
		_cliquer(m, "Explorer")
	assert_true(partie.lieux_trouves.has(str(partie.quetes[0]["site"]["id"])), "site trouvé")
	# Les salles, dans l'ordre, au calcul.
	for essai in 12:
		_combats(m)
		if str(partie.quetes[0]["statut"]) != "acceptee" or partie.est_terminee():
			break
		if partie.horloge.actions_restantes() == 0 or _blesse(m):
			# Une journée sans action repose le groupe (repos long).
			m.finir_journee()
			continue
		var ordre := m.combat_possible_ici()
		assert_not_null(ordre, "une salle à combattre")
		if ordre == null:
			break
		assert_eq(m.donner(ordre), "")
	assert_eq(partie.quetes[0]["statut"], "objectif_rempli", "le tertre est nettoyé")
	if partie.quetes[0]["statut"] != "objectif_rempli":
		print("\n".join(m.journal))
		return
	_aller(m, partie.ville.case_ville)
	assert_eq(_cliquer(m, "rendre la quête"), "")
	assert_eq(partie.quetes[0]["statut"], "reussie")
	assert_false(m.journal.is_empty())
	# La sauvegarde continue redonne la partie à l'identique.
	var relu := ModelePartie.charger(CHEMIN, catalogue)
	assert_not_null(relu)
	assert_eq(relu.partie.empreinte(), partie.empreinte())
	assert_eq(ModelePartie.derniere_partie(), CHEMIN)


func test_les_ecrans_prennent_toute_la_fenetre() -> void:
	# Sans cela, l'écran Nouvelle partie restait gris (taille nulle).
	var jeu: Jeu = load("res://scenes/jeu.tscn").instantiate()
	add_child_autofree(jeu)
	jeu.montrer_nouvelle_partie()
	await wait_process_frames(2)
	var ecran := jeu._ecran as Control
	assert_not_null(ecran)
	assert_gt(ecran.size.x, 0.0)
	assert_gt(ecran.size.y, 0.0)


func test_l_ecran_de_partie_s_ouvre_en_ville_et_ses_lieux_jouent() -> void:
	var m := _modele()
	var e := EcranPartie.new()
	add_child_autofree(e)
	e.ouvrir(m)
	assert_eq(e._vue, "ville", "on arrive dans sa ville")
	# Chaque section du modèle a sa place à l'écran.
	for s: Dictionary in m.sections():
		assert_true(s.has("id"), str(s["titre"]))
	e._ouvrir_lieu_de_la_ville("auberge")
	assert_eq(e._dialogue_ouvert.get("lieu", ""), "auberge")
	var avant := m.partie.groupe.size()
	var boutons := e._dialogue.find_children("*", "Button", true, false)
	for b: Button in boutons:
		if b.text.begins_with("Recruter"):
			b.pressed.emit()
			break
	assert_eq(m.partie.groupe.size(), avant + 1, "le dialogue de l'auberge recrute")
	e._ouvrir_lieu_de_la_ville("route")
	assert_eq(e._vue, "carte")
	assert_false(m.actions_rapides().is_empty())
	assert_false(m.infos_case(m.partie.position).is_empty())
	e._choisir_onglet("journal")
	assert_eq(e._dialogue_ouvert.get("genre", ""), "journal")
	e._choisir_onglet("carte")
	assert_true(e._dialogue_ouvert.is_empty())


## La carte ne travaille que quand on la voit : ni sous la ville, ni sous un écran plein.
func test_la_carte_couverte_ne_se_dessine_pas() -> void:
	var e := EcranPartie.new()
	add_child_autofree(e)
	e.ouvrir(_modele())
	assert_eq(e._vue, "ville")
	assert_false(e._monde.visible, "cachée sous la ville")
	assert_eq(e._monde.process_mode, Node.PROCESS_MODE_DISABLED)
	e._vue = "carte"
	e._rafraichir()
	assert_true(e._monde.visible)
	assert_eq(e._monde.process_mode, Node.PROCESS_MODE_INHERIT)
	await wait_process_frames(3)
	assert_false(e._camera.is_processing_internal(), "la caméra immobile ne fait pas redessiner la carte")
	e._ouvrir("inventaire")
	assert_false(e._monde.visible, "cachée sous le sac")
	assert_false(e._interface.visible)
	e._fermer()
	assert_true(e._monde.visible)
	assert_true(e._interface.visible)
	# Une feuille de l'histoire laisse voir la partie derrière son voile, sans qu'elle bouge.
	e._poser(Control.new(), false, false)
	assert_true(e._monde.visible)
	assert_true(e._interface.visible)
	assert_eq(e._monde.process_mode, Node.PROCESS_MODE_DISABLED)
	e._fermer()
	assert_eq(e._monde.process_mode, Node.PROCESS_MODE_INHERIT)


## Le champ de bataille a sa place dès l'ouverture, sans attendre un changement de taille.
func test_le_combat_ouvert_depuis_la_carte_montre_son_plan() -> void:
	var m := _modele()
	var p := m.partie
	var numero := p.population().ajouter_groupe(p.monde().zone_de(p.position), p.position, {&"monstres-gobelin": 1})
	p.rencontre_en_attente = numero
	var e := EcranPartie.new()
	add_child_autofree(e)
	e.ouvrir(m)
	e._ouvrir_combat(OrdreCombattre.contre_groupe(numero))
	await wait_process_frames(2)
	var combat: EcranCombat = e._ecran_ouvert.get_child(0)
	assert_gt(combat.plan.size.x, 600.0)
	assert_gt(combat.plan.size.y, 300.0)
	for c in combat.joue.combat.combattants:
		assert_true(Rect2(Vector2.ZERO, combat.plan.size).has_point(combat.plan.centre_de(c.case)), "%s est visible" % c.nom)


## L'action jouée, les jetons d'attaque se grisent et le survol le dit.
func test_les_attaques_se_grisent_quand_l_action_est_jouee() -> void:
	var c := Combattant.new()
	c.actions = 1
	c.attaques_restantes = 0
	assert_true(EcranCombat._peut_encore_attaquer(c))
	c.actions = 0
	assert_false(EcranCombat._peut_encore_attaquer(c))
	c.attaques_restantes = 1
	assert_true(EcranCombat._peut_encore_attaquer(c), "il reste une attaque de l'action")


## Jusqu'à 8 héros : leurs fiches restent à gauche des onglets.
func test_les_fiches_du_groupe_ne_passent_pas_sous_les_onglets() -> void:
	ThemeJeu.poser_partout()
	var m := _modele()
	var e := EcranPartie.new()
	add_child_autofree(e)
	e.ouvrir(m)
	for nombre in range(1, 9):
		while m.partie.groupe.size() < nombre:
			m.partie.groupe.append(Personnage.depuis_dict(m.partie.groupe[0].vers_dict()))
		e._rafraichir_groupe()
		await wait_process_frames(2)
		assert_eq(e._groupe.get_child_count(), nombre)
		assert_lt(e._groupe.position.x + e._groupe.get_combined_minimum_size().x, 570.0, "%d héros" % nombre)


## La bulle de l'aubergiste ne cache ni un lieu ni la barre du bas, quelle que soit la fenêtre.
func test_la_bulle_de_la_ville_ne_cache_rien() -> void:
	ThemeJeu.poser_partout()
	var e := EcranPartie.new()
	add_child_autofree(e)
	e.ouvrir(_modele())
	for vue: Vector2 in [Vector2(1600, 900), Vector2(1600, 1200), Vector2(1600, 1280), Vector2(2100, 900)]:
		e._vue_ville.set_anchors_preset(Control.PRESET_TOP_LEFT)
		e._vue_ville.size = vue
		e._placer_les_etiquettes()
		for id: String in ["marchand", "auberge", "route"]:
			var bulle := Rect2(e._place_de_la_bulle(e._etiquettes_ville[id]["bouton"]), Vector2(390, 168))
			assert_lt(bulle.end.y, vue.y - 116.0, "%s %s : au-dessus des onglets" % [id, vue])
			for autre: String in e._etiquettes_ville:
				var b: Button = e._etiquettes_ville[autre]["bouton"]
				assert_false(bulle.intersects(Rect2(b.position, b.custom_minimum_size)), "%s %s cache %s" % [id, vue, autre])
