extends GutTest
## Le son : fichiers présents, volumes, musique du moment, bruitages de combat.

var _sons: Sons


func before_each() -> void:
	ReglagesJoueur.oublier()
	_sons = Sons.new()
	add_child(_sons)


func after_each() -> void:
	_sons.free()
	ReglagesJoueur.oublier()
	ReglagesJoueur.appliquer()


func test_chaque_son_a_son_fichier() -> void:
	for nom: String in Sons.MUSIQUES:
		assert_true(ResourceLoader.exists(Sons.DOSSIER_MUSIQUES + nom + ".ogg"), nom)
	for nom: String in Sons.BRUITAGES:
		assert_gt((_sons._bruitages[nom] as Array).size(), 0, nom)
	for annonce: StringName in Sons.ANNONCES:
		assert_true(Sons.BRUITAGES.has(Sons.ANNONCES[annonce]), str(annonce))


func test_les_credits_citent_chaque_fichier() -> void:
	var credits := FileAccess.get_file_as_string("res://sons/CREDITS.md")
	for nom: String in Sons.MUSIQUES:
		assert_true(credits.contains("`%s.ogg`" % nom), nom)
	for nom: String in Sons.BRUITAGES:
		for n in (_sons._bruitages[nom] as Array).size():
			assert_true(credits.contains("`%s_%d.ogg`" % [nom, n + 1]), "%s %d" % [nom, n + 1])


func test_les_volumes_du_joueur_s_appliquent() -> void:
	ReglagesJoueur.regler("volume_musique", 0.0)
	ReglagesJoueur.regler("volume_bruitages", 1.0)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index("Musique")))
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index("Bruitages")))
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Bruitages")), 0.0, 0.01)
	ReglagesJoueur.regler("volume_musique", 0.5)
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index("Musique")))


func test_un_passage_eclair_ne_coupe_pas_la_musique() -> void:
	Sons.musique("combat")
	await wait_process_frames(2)
	assert_eq(_sons._musique_jouee, "combat")
	var lecteur := _sons._lecteur_actif
	Sons.musique("carte")
	Sons.musique("combat")
	await wait_process_frames(2)
	assert_eq(_sons._lecteur_actif, lecteur, "un combat qui en suit un autre garde sa musique")


func test_les_boutons_font_un_clic() -> void:
	var b := Button.new()
	add_child_autofree(b)
	b.pressed.emit()
	assert_true(_sons._derniers.has("clic"))


func test_le_meme_bruitage_ne_se_superpose_pas() -> void:
	Sons.jouer("coup")
	Sons.jouer("coup")
	assert_eq(_sons._tours.get("coup", 0), 1)


func test_un_son_inconnu_ou_sans_noeud_ne_casse_rien() -> void:
	Sons.jouer("n_existe_pas")
	_sons.free()
	Sons.jouer("coup")
	Sons.musique("ville")
	_sons = Sons.new()
	add_child(_sons)
	assert_eq(_sons._musique_voulue, "")


func test_les_bruitages_de_combat() -> void:
	assert_eq(Sons.bruitage_de_combat({"nom": &"attaque"}), "coup")
	assert_eq(Sons.bruitage_de_combat({"nom": &"attaque", "de_loin": true}), "tir")
	assert_eq(Sons.bruitage_de_combat({"nom": &"attaque", "de_loin": true, "magie": true}), "sort")
	assert_eq(Sons.bruitage_de_combat({"nom": &"sort", "type": "feu"}), "feu")
	assert_eq(Sons.bruitage_de_combat({"nom": &"degats", "degats": 4, "pv": 3}), "touche")
	assert_eq(Sons.bruitage_de_combat({"nom": &"degats", "degats": 4, "pv": 0}), "chute")
	assert_eq(Sons.bruitage_de_combat({"nom": &"degats", "degats": 0, "pv": 3}), "")
