extends GutTest
## Les écrans de l'histoire (« La horde en 30 jours ») : ce que le modèle met en attente, ce
## que l'écran montre, et les ordres que ses boutons donnent.

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _modele() -> ModelePartie:
	var l := Lancement.new(77, {"nom": "Aldric", "espece": "especes-humain", "classe": "classes-guerrier",
		"serie": 0, "placement": [0, 1, 2, 3, 4, 5]})
	l.histoire = &"la_horde_30j"
	return ModelePartie.depuis_partie(Partie.lancer(l, catalogue), "")


func _textes(noeud: Node) -> Array[String]:
	var liste: Array[String] = []
	if noeud is Label:
		liste.append((noeud as Label).text)
	elif noeud is Button:
		liste.append((noeud as Button).text)
	for enfant in noeud.get_children():
		if not enfant.is_queued_for_deletion():
			liste.append_array(_textes(enfant))
	return liste


func _contient(textes: Array[String], morceau: String) -> bool:
	return textes.any(func(t: String) -> bool: return t.contains(morceau))


func _bouton(noeud: Node, debut: String) -> Button:
	if noeud.is_queued_for_deletion():
		return null
	if noeud is Button and (noeud as Button).text.begins_with(debut):
		return noeud
	for enfant in noeud.get_children():
		var b := _bouton(enfant, debut)
		if b:
			return b
	return null


func test_les_nouvelles_de_l_histoire_attendent_d_etre_montrees() -> void:
	var m := _modele()
	var h := m.partie.histoire
	h._declencher(m.partie, h.evenement("refugies"), 18)
	h._declencher(m.partie, h.evenement("clans"), 18)
	assert_eq(m.histoire_a_montrer, [{"genre": "evenement", "id": "refugies"}, {"genre": "annonce", "id": "clans"}] as Array[Dictionary])
	assert_true(m.journal.any(func(t: String) -> bool: return t.contains("réfugiés")), "l'annonce va au journal")
	# Le choix se retrouve aussi par une action rapide, et la quête dans le panneau.
	assert_true(m.actions_rapides().any(func(a: Dictionary) -> bool: return a["texte"] == "Répondre"))
	assert_eq(str(ModeleHistoire.quete_en_cours(m.partie)["id"]), "clans")
	FinaleHistoire.aube(h, m.partie, 23)
	assert_eq(m.histoire_a_montrer.back(), {"genre": "finale"})


func test_le_choix_donne_l_ordre_et_montre_l_issue() -> void:
	var m := _modele()
	var h := m.partie.histoire
	h._declencher(m.partie, h.evenement("alliance"), 8)
	var e := EcranHistoire.new()
	add_child_autofree(e)
	e.ouvrir(m, {"genre": "evenement", "id": "alliance"})
	assert_true(_contient(_textes(e), "Réponds avant la fin du jour"))
	_bouton(e, "Accepter").pressed.emit()
	assert_eq(e.message, "")
	assert_eq(str(h.evenements["alliance"]["issue"]), "gagne")
	assert_true(h.faits.has("allie_ami"))
	assert_true(_contient(_textes(e), "Continuer"), "l'issue remplace les boutons")


func test_l_enquete_se_joue_temoin_par_temoin() -> void:
	var m := _modele()
	var h := m.partie.histoire
	h._declencher(m.partie, h.evenement("espion"), 18)
	m.partie.position = h.lieux["base"]
	assert_eq(ModeleHistoire.a_parler(m.partie), {"genre": "enquete", "quete": "espion"})
	assert_true(m.actions_rapides().any(func(a: Dictionary) -> bool: return a["texte"] == "Parler"))
	var e := EcranHistoire.new()
	add_child_autofree(e)
	e.ouvrir(m, {"genre": "enquete", "quete": "espion"})
	assert_true(_bouton(e, "Accuser").disabled, "il reste des témoins")
	for i in QuetesHistoire.temoins(h).size():
		_bouton(e, "Interroger").pressed.emit()
		assert_eq(e.message, "")
	assert_null(_bouton(e, "Interroger"))
	var accuser := _bouton(e, "Accuser")
	assert_false(accuser.disabled)
	assert_true(accuser.text.ends_with("%"), "la chance est montrée : " + accuser.text)
	accuser.pressed.emit()
	assert_ne(str(QuetesHistoire.de(h, "espion")["statut"]), "en_cours", "un seul essai")


func test_la_finale_et_la_fin_se_lisent() -> void:
	var m := _modele()
	var h := m.partie.histoire
	h.faits.append_array(["armes_dejouees", "allies_obtenus"])
	FinaleHistoire.aube(h, m.partie, 23)
	var e := EcranHistoire.new()
	add_child_autofree(e)
	e.ouvrir(m, {"genre": "finale"})
	var textes := _textes(e)
	assert_true(_contient(textes, "est en marche"))
	assert_true(_contient(textes, h.mot_de_la_force()))
	var tri := ModeleHistoire.raisons_triees(m.partie)
	assert_true((tri["affaiblit"] as Array).has("Les orcs manquent d'armes"))
	assert_true((tri["renforce"] as Array).has("Les gobelours marchent avec la horde"))
	e.ouvrir(m, {"genre": "fin", "etat": "defaite", "pertes": {"or_pc": 17000, "stocks": {"nourriture": 30}, "batiments": ["ferme"], "jours": 3}})
	textes = _textes(e)
	assert_true(_contient(textes, "pillée"))
	assert_true(_contient(textes, "30 vivres"))
	e.ouvrir(m, {"genre": "intrigue"})
	assert_true(_contient(_textes(e), "Pourquoi on en est là"))


func test_l_ecran_de_partie_ouvre_les_nouvelles_une_a_une() -> void:
	var m := _modele()
	var h := m.partie.histoire
	var ecran := EcranPartie.new()
	add_child_autofree(ecran)
	ecran.ouvrir(m)
	await wait_process_frames(2)
	h._declencher(m.partie, h.evenement("alliance"), 8)
	m.modifie.emit()
	await wait_process_frames(2)
	assert_true(ecran._ecran_ouvert != null and not ecran._ecran_ouvert.find_children("*", "EcranHistoire", true, false).is_empty(),
		"le choix s'ouvre de lui-même")
	assert_true(m.histoire_a_montrer.is_empty())
	ecran._fermer()
	await wait_process_frames(2)
	assert_null(ecran._ecran_ouvert, "rien d'autre à montrer")
