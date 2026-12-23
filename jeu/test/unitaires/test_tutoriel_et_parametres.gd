extends GutTest
## Les paramètres du joueur (enregistrés, relus, touches) et le tutoriel (visites, livret).

const FICHIER := "user://tests_reglages.cfg"

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	ThemeJeu.poser_partout()


func before_each() -> void:
	ReglagesJoueur.oublier()


func after_each() -> void:
	ReglagesJoueur.oublier()
	ReglagesJoueur.appliquer()
	if FileAccess.file_exists(FICHIER):
		DirAccess.remove_absolute(FICHIER)


func _modele() -> ModelePartie:
	var partie := Partie.lancer(Lancement.new(20261207, {"nom": "Aldric", "espece": "especes-nain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	return ModelePartie.depuis_partie(partie, "user://tests_tuto/partie.sav")


func _touche(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	return e


func _ecran_de_partie() -> EcranPartie:
	var e := EcranPartie.new()
	add_child_autofree(e)
	e.ouvrir(_modele())
	return e


# --- Paramètres ---------------------------------------------------------------------------

func test_les_parametres_se_relisent() -> void:
	ReglagesJoueur.charger(FICHIER)
	ReglagesJoueur.regler("vitesse_carte", 1.7)
	ReglagesJoueur.regler("animations_reduites", true)
	ReglagesJoueur.changer_touche("sac", KEY_B)
	ReglagesJoueur.marquer_lu("visite_sac")
	ReglagesJoueur.charger(FICHIER)
	assert_eq(ReglagesJoueur.valeur("vitesse_carte"), 1.7)
	assert_true(ThemeJeu.animations_reduites, "appliqué au chargement")
	assert_eq(ReglagesJoueur.touche("sac"), KEY_B)
	assert_false(ReglagesJoueur.a_lire("visite_sac"))
	ReglagesJoueur.reinitialiser()
	assert_eq(ReglagesJoueur.valeur("vitesse_carte"), 1.0)
	assert_eq(ReglagesJoueur.touche("sac"), KEY_I)
	assert_false(ReglagesJoueur.a_lire("visite_sac"), "les conseils lus restent lus")


func test_un_fichier_abime_ne_casse_rien() -> void:
	var f := ConfigFile.new()
	f.set_value("parametres", "vitesse_carte", "vite")
	f.set_value("touches", "sac", "x")
	f.set_value("conseils", "lus", 3)
	f.save(FICHIER)
	ReglagesJoueur.charger(FICHIER)
	assert_eq(ReglagesJoueur.valeur("vitesse_carte"), 1.0)
	assert_eq(ReglagesJoueur.touche("sac"), KEY_I)


func test_sans_chargement_rien_n_est_ecrit() -> void:
	ReglagesJoueur.regler("vitesse_carte", 0.6)
	assert_false(FileAccess.file_exists(FICHIER))
	assert_eq(ReglagesJoueur._fichier, "")


func test_deux_actions_n_ont_jamais_la_meme_touche() -> void:
	assert_eq(ReglagesJoueur.changer_touche("sac", KEY_J), "")
	assert_eq(ReglagesJoueur.touche("sac"), KEY_J)
	assert_eq(ReglagesJoueur.touche("journal"), KEY_I, "le journal prend l'ancienne touche du sac")
	assert_ne(ReglagesJoueur.changer_touche("sac", KEY_ESCAPE), "", "Échap est réservée")
	assert_eq(ReglagesJoueur.action_de(_touche(KEY_J)), "sac")


func test_chaque_choix_de_l_ecran_existe_et_s_applique() -> void:
	var e := EcranParametres.new()
	add_child_autofree(e)
	for groupe: Array in EcranParametres.PARAMETRES:
		for p: Array in groupe[1]:
			assert_true(ReglagesJoueur.DEFAUTS.has(p[0]), str(p[0]))
			var valeurs: Array = (p[3] as Array).map(func(c: Array) -> Variant: return c[1])
			assert_has(valeurs, ReglagesJoueur.DEFAUTS[p[0]], "la valeur de départ est un des choix")
			for v: Variant in valeurs:
				assert_eq(typeof(v), typeof(ReglagesJoueur.DEFAUTS[p[0]]), "sinon il ne se relirait pas")
				e.regler(p[0], v)
				assert_eq(ReglagesJoueur.valeur(p[0]), v)


func test_on_change_une_touche_a_l_ecran() -> void:
	var e := EcranParametres.new()
	add_child_autofree(e)
	e.ouvrir("touches")
	e._attend = "carte"
	e._unhandled_key_input(_touche(KEY_X))
	assert_eq(ReglagesJoueur.touche("carte"), KEY_X)
	assert_eq(e._attend, "")
	watch_signals(e)
	e._unhandled_key_input(_touche(KEY_ESCAPE))
	assert_signal_emitted(e, "ferme")


# --- Textes ---------------------------------------------------------------------------------

func test_les_textes_du_tutoriel_sont_complets() -> void:
	for id: String in ["interface", "carte", "heros", "sac", "combat"]:
		assert_false(TextesPriseEnMain.visite(id).is_empty(), id)
		for etape: Dictionary in TextesPriseEnMain.visite(id):
			assert_false(str(etape["titre"]).is_empty())
			assert_false(TextesPriseEnMain.avec_les_touches(str(etape["texte"])).contains("{"), "touches remplacées")
	for mot: String in TextesPriseEnMain.infobulles():
		assert_false(TextesPriseEnMain.infobulle(mot).to_lower().contains("vous"), "on tutoie : " + mot)
	for id: String in ["marcher", "entrer", "repos", "retour"]:
		assert_false(TextesPriseEnMain.conseil(id).is_empty(), id)
	for page: Dictionary in TextesPriseEnMain.livret():
		assert_false((page["entrees"] as Array).is_empty(), str(page["titre"]))
		for e: Array in page["entrees"]:
			assert_false(str(e[1]).is_empty(), "%s est expliqué" % e[0])
			if e.size() > 2:
				assert_not_null(ThemeJeu.texture_icone(str(e[2])), "icône %s" % e[2])


# --- Visites --------------------------------------------------------------------------------

func test_les_visites_s_enchainent_puis_ne_reviennent_plus() -> void:
	var e := _ecran_de_partie()
	assert_not_null(e._visite)
	assert_eq(e._visite.id, "interface")
	assert_null(e._bulle, "pas de bulle sous la visite")
	await wait_process_frames(4)
	for i in 20:
		if e._visite == null:
			break
		e._visite.suivant()
	assert_null(e._visite, "finie")
	assert_not_null(e._bulle, "l'aubergiste prend la suite en ville")
	e._ouvrir_lieu_de_la_ville("route")
	assert_eq(e._visite.id, "carte")
	e._visite.finir()
	e._choisir_onglet("groupe")
	assert_eq(e._visite.id, "heros")
	e._visite.finir()
	assert_eq(str(e._dialogue_ouvert.get("genre", "")), "groupe", "l'onglet reste ouvert")
	e._choisir_onglet("carte")
	assert_null(e._visite)


func test_chaque_zone_des_visites_est_a_l_ecran() -> void:
	var e := _ecran_de_partie()
	e._visite.finir()
	for id: String in ["interface", "carte", "heros"]:
		ReglagesJoueur.revoir_les_conseils()
		if id != "interface":
			ReglagesJoueur.marquer_lu("visite_interface")
		e._vue = "carte"
		if id == "heros":
			e._ouvrir_dialogue({"genre": "groupe"})
		else:
			e._rafraichir()
		assert_eq(e._visite.id, id)
		await wait_process_frames(4)
		for etape: Dictionary in TextesPriseEnMain.visite(id):
			if etape.has("zone"):
				assert_true(e._visite._zones.has(etape["zone"]), str(etape["zone"]))
				assert_true((e._visite._zones[etape["zone"]] as Callable).call().has_area(), "%s : %s" % [id, etape["zone"]])
		e._visite.finir()


func test_sans_conseils_ni_visite_ni_bulle() -> void:
	ReglagesJoueur.regler("conseils", false)
	var e := _ecran_de_partie()
	assert_null(e._visite)
	assert_null(e._bulle)


func test_la_bulle_de_la_visite_ne_couvre_pas_sa_zone() -> void:
	var vue := Vector2(1600, 900)
	var taille := Vector2(480, 220)
	for zone: Rect2 in [Rect2(10, 5, 700, 70), Rect2(20, 790, 500, 90), Rect2(1270, 800, 310, 80),
			Rect2(1220, 90, 370, 400), Rect2(276, 112, 590, 740)]:
		var bulle := Rect2(VisiteGuidee.place_de_la_bulle(zone, taille, vue), taille)
		assert_false(bulle.intersects(zone), str(zone))
		assert_true(Rect2(Vector2.ZERO, vue).encloses(bulle), str(zone))


func test_la_visite_du_combat_et_l_aide() -> void:
	var m := _modele()
	var p := m.partie
	var numero := p.population().ajouter_groupe(p.monde().zone_de(p.position), p.position, {&"monstres-gobelin": 1})
	p.rencontre_en_attente = numero
	var c := EcranCombat.new()
	add_child_autofree(c)
	c.set_deferred("size", Vector2(1600, 900))
	assert_eq(c.ouvrir(p, OrdreCombattre.contre_groupe(numero)), "")
	assert_not_null(c._visite)
	await wait_process_frames(4)
	for etape: Dictionary in TextesPriseEnMain.visite("combat"):
		if etape.has("zone"):
			assert_true((c._visite._zones[etape["zone"]] as Callable).call().has_area(), str(etape["zone"]))
	c._visite.finir()
	c._ouvrir_l_aide()
	assert_not_null(c._parametres)
	c._parametres.ferme.emit()
	assert_null(c._parametres)


func test_la_visite_du_sac() -> void:
	var e := EcranInventaire.new()
	add_child_autofree(e)
	e.ouvrir(_modele().partie)
	assert_not_null(e._visite)
	await wait_process_frames(4)
	for etape: Dictionary in TextesPriseEnMain.visite("sac"):
		assert_true((e._visite._zones[etape["zone"]] as Callable).call().has_area(), str(etape["zone"]))


# --- Pause, clavier et fin de journée ---------------------------------------------------------

func test_echap_et_les_touches_en_partie() -> void:
	ReglagesJoueur.regler("conseils", false)
	var e := _ecran_de_partie()
	e._unhandled_key_input(_touche(KEY_ESCAPE))
	assert_true(e._ecran_ouvert.get_child(0) is MenuPause)
	(e._ecran_ouvert.get_child(0) as MenuPause).ferme.emit()
	assert_null(e._ecran_ouvert)
	e._unhandled_key_input(_touche(KEY_I))
	assert_true(e._ecran_ouvert.get_child(0) is EcranInventaire)
	e._unhandled_key_input(_touche(KEY_ESCAPE))
	assert_null(e._ecran_ouvert, "Échap ferme le sac")
	e._unhandled_key_input(_touche(KEY_J))
	assert_eq(str(e._dialogue_ouvert.get("genre", "")), "journal")
	e._unhandled_key_input(_touche(KEY_ESCAPE))
	assert_true(e._dialogue_ouvert.is_empty())


func test_finir_la_journee_demande_s_il_reste_des_actions() -> void:
	ReglagesJoueur.regler("conseils", false)
	var e := _ecran_de_partie()
	var jour := e.modele.partie.horloge.jour
	e._finir_la_journee()
	assert_eq(str(e._dialogue_ouvert.get("genre", "")), "finir")
	assert_eq(e.modele.partie.horloge.jour, jour, "rien n'est joué avant la réponse")
	e._fermer_dialogue()
	ReglagesJoueur.regler("confirmer_fin_journee", false)
	e._finir_la_journee()
	assert_eq(e.modele.partie.horloge.jour, jour + 1)
