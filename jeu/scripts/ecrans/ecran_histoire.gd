class_name EcranHistoire
extends Control
## Les écrans de l'histoire (« La horde en 30 jours »), d'après les maquettes du fil de
## l'interface (22 déc.) : une feuille de papier sur un voile, au-dessus de l'écran de partie.
## Genres : intrigue (le journal de l'histoire), evenement (un choix), annonce (une quête
## commence), enquete (l'espion), convaincre (clan rebelle, festin), finale (l'annonce),
## vague (le raid), fin (fin de chapitre). Chaque bouton donne un ordre par le modèle
## (OrdreChoixHistoire, OrdreParlerHistoire) : l'écran ne change jamais la partie lui-même.

signal ferme()
## « Montrer sur la carte » : l'écran se ferme et la carte se centre sur la case.
signal montrer(case_axiale: Vector2i)

var modele: ModelePartie
var quoi: Dictionary = {}
## Le dernier message (raison d'un refus), pour les tests.
var message: String = ""

var _feuille: PanelContainer
var _contenu: VBoxContainer


func ouvrir(modele_de_partie: ModelePartie, ce_qu_on_montre: Dictionary) -> void:
	modele = modele_de_partie
	quoi = ce_qu_on_montre
	if _feuille == null:
		_construire()
	_rafraichir()


func _construire() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var voile := ColorRect.new()
	voile.color = ThemeJeu.VOILE
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(voile)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	_feuille = ThemeJeu.boite()
	centre.add_child(_feuille)
	var defilement := ScrollContainer.new()
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defilement.custom_minimum_size = Vector2(1120, 0)
	_feuille.add_child(defilement)
	_contenu = ThemeJeu.colonne(14)
	_contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defilement.add_child(_contenu)
	# La feuille prend la hauteur de son contenu, au plus 820 px.
	_contenu.resized.connect(func() -> void:
		defilement.custom_minimum_size.y = minf(_contenu.get_combined_minimum_size().y, 820.0))


func _donner(ordre: Ordre) -> void:
	message = modele.donner(ordre)
	_rafraichir()


func _rafraichir() -> void:
	for enfant in _contenu.get_children():
		enfant.queue_free()
	var partie := modele.partie
	if not ModeleHistoire.active(partie):
		_fermer_bouton(_contenu, "Fermer")
		return
	match str(quoi.get("genre", "intrigue")):
		"evenement":
			_evenement(str(quoi["id"]))
		"annonce":
			_annonce(str(quoi["id"]))
		"enquete":
			_enquete(str(quoi["quete"]))
		"convaincre":
			_convaincre(str(quoi["quete"]))
		"finale":
			_finale()
		"vague":
			_vague()
		"fin":
			_fin()
		_:
			_intrigue()
	if not message.is_empty():
		_contenu.add_child(ThemeJeu.texte(message, 19, ThemeJeu.MAL, true))


# --- Petits morceaux ------------------------------------------------------------------------

func _entete(titre: String, sous_titre: String = "", coin: String = "", coin_rouge: bool = true) -> void:
	var l := ThemeJeu.ligne(16)
	var c := ThemeJeu.colonne(2)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(ThemeJeu.titre(titre, 40, ThemeJeu.TITRE))
	if not sous_titre.is_empty():
		var s := ThemeJeu.paragraphe(sous_titre, 20, ThemeJeu.TEXTE)
		s.custom_minimum_size.x = 760
		c.add_child(s)
	l.add_child(c)
	if not coin.is_empty():
		var d := ThemeJeu.paragraphe(coin, 18, ThemeJeu.MAL if coin_rouge else ThemeJeu.TEXTE_DOUX)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		d.custom_minimum_size.x = 260
		l.add_child(d)
	_contenu.add_child(l)


func _bouton(parent: Control, texte: String, action: Callable, principal: bool = false, raison: String = "") -> Button:
	var b := ThemeJeu.bouton_principal(texte, 22) if principal else ThemeJeu.bouton(texte, 19)
	b.custom_minimum_size.y = 52
	b.disabled = not raison.is_empty()
	b.tooltip_text = raison
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _fermer_bouton(parent: Control, texte: String = "Plus tard", principal: bool = false) -> Button:
	return _bouton(parent, texte, func() -> void: ferme.emit(), principal)


func _montrer_bouton(parent: Control, c: Variant) -> void:
	if c == null:
		return
	var b := _bouton(parent, "Montrer sur la carte", func() -> void: montrer.emit(c))
	b.icon = ThemeJeu.texture_icone("action_montrer")
	b.add_theme_constant_override("icon_max_width", 24)


func _case_de_papier(largeur: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size.x = largeur
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", ThemeJeu.cadre(Color(ThemeJeu.TEXTE_DOUX, 0.1), Color.TRANSPARENT, 10, 0, 14.0))
	return p


func _rond(icone: String, couleur: Color, taille: float = 96.0) -> Control:
	var j := ThemeJeu.jeton_icone(icone, taille)
	j.modulate = Color.WHITE.lerp(couleur, 0.25)
	j.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return j


static func _majuscule(texte: String) -> String:
	return texte.substr(0, 1).to_upper() + texte.substr(1)


func _groupe(numero: int) -> Dictionary:
	var groupes := modele.partie.population().groupes
	return groupes[numero] if numero >= 0 and numero < groupes.size() and Population.effectif(groupes[numero]) > 0 else {}


func _annonce_de(id_ev: String) -> Dictionary:
	var trouvee := {}
	for e: Dictionary in modele.partie.histoire.journal:
		if str(e["id"]) == id_ev and str(e["genre"]) == "annonce":
			trouvee = e
	return trouvee


# --- L'intrigue -----------------------------------------------------------------------------

func _intrigue() -> void:
	var partie := modele.partie
	var h := partie.histoire
	var i := ModeleHistoire.intrigue(partie)
	var connu := not str(i["mechant"]).is_empty()
	_entete("L'intrigue", str(i["plan"]) if connu else "Quelqu'un rassemble les orcs. Tu ne sais pas encore qui.")
	var haut := ThemeJeu.ligne(16)
	# Recherché : le méchant.
	var recherche := _case_de_papier(260)
	var c := ThemeJeu.colonne(6)
	c.add_child(ThemeJeu.titre("Recherché", 26, ThemeJeu.TEXTE))
	c.add_child(_rond("combat_capacite", ThemeJeu.MAL, 110))
	var nom := ThemeJeu.titre(str(i["mechant"]) if connu else "???", 32, ThemeJeu.TITRE)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(nom)
	recherche.add_child(c)
	haut.add_child(recherche)
	# Ce qu'il lui faut.
	var besoins := _case_de_papier(440)
	var cb := ThemeJeu.colonne(8)
	cb.add_child(ThemeJeu.titre("Ce qu'il lui faut", 26, ThemeJeu.BIEN))
	cb.add_child(ThemeJeu.texte("Chaque plan déjoué affaiblit la horde.", 17, ThemeJeu.TEXTE_DOUX))
	var lr := ThemeJeu.ligne(10)
	var ressources: Dictionary = ModeleHistoire.textes().get("ressources", {})
	var etats: Dictionary = ModeleHistoire.textes().get("etats_ressource", {})
	for r: String in i["ressources"]:
		var etat := str(i["ressources"][r])
		var cr := ThemeJeu.colonne(4)
		cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cr.add_child(_rond(str((ressources.get(r, {}) as Dictionary).get("icone", "combat_capacite")),
			ThemeJeu.BIEN if etat == "dejouee" else ThemeJeu.MAL if etat == "obtenue" else ThemeJeu.TEXTE_DOUX, 72))
		var t := ThemeJeu.texte(str((ressources.get(r, {}) as Dictionary).get("titre", r)), 18, ThemeJeu.TEXTE, true)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cr.add_child(t)
		var e := ThemeJeu.texte(str(etats.get(etat, etat)), 17,
			ThemeJeu.BIEN if etat == "dejouee" else ThemeJeu.MAL if etat == "obtenue" else ThemeJeu.TEXTE_DOUX, true)
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cr.add_child(e)
		lr.add_child(cr)
	cb.add_child(lr)
	besoins.add_child(cb)
	haut.add_child(besoins)
	# Ce qu'on sait.
	var sait := _case_de_papier(320)
	var cs := ThemeJeu.colonne(6)
	cs.add_child(ThemeJeu.titre("Ce qu'on sait", 26, ThemeJeu.BIEN))
	var faits := [
		["Son camp", h.remplir("{CAMP}") if i["camp"] != null else "Inconnu"],
		["Sa faiblesse", "Connue" if i["faiblesse_connue"] else "Encore inconnue"],
		["Le traître", str(i["traitre"]) if not str(i["traitre"]).is_empty() else "Quelqu'un le renseigne en ville" if h.faits.has("espion_connu") else "Inconnu"],
		["Un allié", h.remplir("{ALLIE}").trim_suffix(",") if h.faits.has("allie_connu") else "Personne encore"],
	]
	for f: Array in faits:
		var lf := ThemeJeu.colonne(0)
		lf.add_child(ThemeJeu.texte(str(f[0]), 18, ThemeJeu.TEXTE, true))
		lf.add_child(ThemeJeu.texte(str(f[1]), 16, ThemeJeu.TEXTE_DOUX))
		cs.add_child(lf)
	if i["camp"] != null:
		_montrer_bouton(cs, i["camp"])
	sait.add_child(cs)
	haut.add_child(sait)
	_contenu.add_child(haut)
	var bas := ThemeJeu.ligne(16)
	# Pourquoi on en est là : le journal de l'histoire.
	var pourquoi := _case_de_papier(720)
	var cp := ThemeJeu.colonne(4)
	cp.add_child(ThemeJeu.titre("Pourquoi on en est là", 26, ThemeJeu.BIEN))
	var journal: Array = i["journal"]
	if journal.is_empty():
		cp.add_child(ThemeJeu.texte("Rien encore.", 17, ThemeJeu.TEXTE_DOUX))
	for k in range(journal.size() - 1, maxi(-1, journal.size() - 9), -1):
		var e: Dictionary = journal[k]
		var le := ThemeJeu.ligne(12)
		var jour := ThemeJeu.texte("Jour %d" % int(e["jour"]), 16, ThemeJeu.MAL, true)
		jour.custom_minimum_size.x = 64
		le.add_child(jour)
		# La cause, courte comme un titre, puis l'annonce telle quelle ([04]).
		var cp2 := ThemeJeu.colonne(0)
		if not str(e["cause"]).is_empty():
			cp2.add_child(ThemeJeu.texte(_majuscule(str(e["cause"])) + ".", 15, ThemeJeu.BIEN, true))
		var p := ThemeJeu.paragraphe(str(e["texte"]), 16, ThemeJeu.TEXTE)
		p.custom_minimum_size.x = 600
		cp2.add_child(p)
		le.add_child(cp2)
		cp.add_child(le)
	pourquoi.add_child(cp)
	bas.add_child(pourquoi)
	# Le compte à rebours.
	var rebours := _case_de_papier(320)
	var cr2 := ThemeJeu.colonne(4)
	var jours := int(i["jours_avant_la_finale"])
	var mots := ThemeJeu.texte("La horde attaquera dans" if jours >= 0 else "Le jour de l'attaque", 18, ThemeJeu.TEXTE, true)
	mots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cr2.add_child(mots)
	var chiffre := ThemeJeu.chiffre(("%d jour%s" % [jours, "s" if jours > 1 else ""]) if jours >= 0 else "Inconnu", 52, ThemeJeu.MAL)
	chiffre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cr2.add_child(chiffre)
	if jours >= 0:
		var force := ThemeJeu.texte("Force de la horde : %s" % str(i["mot_force"]), 18, ThemeJeu.TITRE, true)
		force.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cr2.add_child(force)
		_ajouter_jauge(cr2, i)
	rebours.add_child(cr2)
	bas.add_child(rebours)
	_contenu.add_child(bas)
	var boutons := ThemeJeu.ligne(12)
	boutons.alignment = BoxContainer.ALIGNMENT_END
	_fermer_bouton(boutons, "Fermer", true)
	_contenu.add_child(boutons)


## La jauge de [02] face aux héros, si le moteur la donne (clé « jauge » d'intrigue()).
func _ajouter_jauge(parent: Control, i: Dictionary) -> void:
	var jauge: Dictionary = i.get("jauge", {})
	if jauge.is_empty():
		return
	var chance := int(jauge.get("chance", -1))
	var mot := str(jauge.get("mot", ""))
	var t := ThemeJeu.texte(("Tes chances : %d %%" % chance if chance >= 0 else "Tes chances") + (", " + mot if not mot.is_empty() else ""),
		19, ThemeJeu.BIEN if chance >= 60 else ThemeJeu.MAL, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(t)
	if chance >= 0:
		var barre := ThemeJeu.jauge(chance, 100, Vector2(260, 12))
		barre.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		parent.add_child(barre)
	if not str(jauge.get("detail", "")).is_empty():
		var d := ThemeJeu.paragraphe(str(jauge["detail"]), 16, ThemeJeu.TEXTE_DOUX)
		d.custom_minimum_size.x = 280
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		parent.add_child(d)


# --- Un choix -------------------------------------------------------------------------------

func _evenement(id_ev: String) -> void:
	var partie := modele.partie
	var h := partie.histoire
	var c := {}
	for x: Dictionary in ModeleHistoire.choix(partie):
		if str(x["id"]) == id_ev:
			c = x
	var annonce := _annonce_de(id_ev)
	var cause := str(annonce.get("cause", ""))
	if not cause.is_empty():
		_contenu.add_child(ThemeJeu.texte(_majuscule(cause), 17, ThemeJeu.BIEN, true))
	_entete(ModeleHistoire.titre_evenement(partie, id_ev), str(annonce.get("texte", "")))
	if c.is_empty():
		# Déjà répondu : l'issue.
		var suivi: Dictionary = h.evenements.get(id_ev, {})
		var issue := str(suivi.get("issue", ""))
		for entree: Dictionary in h.journal:
			if str(entree["id"]) == id_ev and str(entree["genre"]) == "issue":
				_contenu.add_child(ThemeJeu.paragraphe(str(entree["texte"]), 20, ThemeJeu.TEXTE))
		if issue.is_empty():
			_contenu.add_child(ThemeJeu.paragraphe("Ce choix ne se pose plus.", 18, ThemeJeu.TEXTE_DOUX))
		var l := ThemeJeu.ligne(12)
		l.alignment = BoxContainer.ALIGNMENT_END
		_fermer_bouton(l, "Continuer", true)
		_contenu.add_child(l)
		return
	for oui in [true, false]:
		var reponse := str(c["oui"] if oui else c["non"])
		var effet := ModeleHistoire.consequence(partie, id_ev, "gagne" if oui else "perd")
		var ordre := OrdreChoixHistoire.new(id_ev, oui)
		var b := _bouton(_contenu, reponse + ("    (" + effet + ")" if not effet.is_empty() and not reponse.contains("(") else ""),
			_donner.bind(ordre), oui, ordre.verifier(partie))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var bas := ThemeJeu.ligne(12)
	var echeance := ThemeJeu.paragraphe("Réponds avant la fin du jour %d. Sans réponse, c'est non." % int(c["echeance"]), 18, ThemeJeu.TEXTE)
	echeance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bas.add_child(echeance)
	_fermer_bouton(bas, "Décider plus tard")
	_contenu.add_child(bas)


# --- Une quête commence ---------------------------------------------------------------------

func _annonce(id_ev: String) -> void:
	var partie := modele.partie
	var h := partie.histoire
	var annonce := _annonce_de(id_ev)
	if not str(annonce.get("cause", "")).is_empty():
		_contenu.add_child(ThemeJeu.texte(_majuscule(str(annonce["cause"])), 17, ThemeJeu.BIEN, true))
	var q := QuetesHistoire.de(h, id_ev)
	var coin := "Dernier jour : %d" % int(q["echeance"]) if not q.is_empty() else ""
	_entete(ModeleHistoire.titre_evenement(partie, id_ev), str(annonce.get("texte", "")), coin)
	if not q.is_empty():
		_contenu.add_child(ThemeJeu.paragraphe(str(q["offre"]), 19, ThemeJeu.TEXTE))
		_contenu.add_child(ThemeJeu.texte(str((ModeleHistoire.textes().get("etapes", {}) as Dictionary).get(str(q["etape"]), "")),
			19, ThemeJeu.TITRE, true))
	var l := ThemeJeu.ligne(12)
	l.alignment = BoxContainer.ALIGNMENT_END
	if not q.is_empty() and q["statut"] == "en_cours":
		var c := QuetesHistoire.case_de(q)
		_montrer_bouton(l, c if c != partie.position else null)
	_fermer_bouton(l, "Compris", true)
	_contenu.add_child(l)


# --- L'enquête ------------------------------------------------------------------------------

func _enquete(id_quete: String) -> void:
	var partie := modele.partie
	var h := partie.histoire
	var q := QuetesHistoire.de(h, id_quete)
	_entete(str(q["titre"]), str(q["offre"]), "Dernier jour : %d\nParler ne coûte pas d'action" % int(q["echeance"]))
	var temoins := QuetesHistoire.temoins(h)
	var interroges: Array = q["interroges"]
	var ligne := ThemeJeu.ligne(14)
	for pnj in temoins:
		var t := ModeleHistoire.temoin(partie, pnj)
		var carte := _case_de_papier(330)
		var c := ThemeJeu.colonne(6)
		if t.has("buste"):
			var m := ThemeJeu.medaillon(ThemeJeu.texture_buste(str(t["buste"])), 110)
			m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			c.add_child(m)
		else:
			c.add_child(_rond(str(t.get("icone", "onglet_groupe")), ThemeJeu.TEXTE, 110))
		var n := ThemeJeu.titre(str(t["nom"]), 26, ThemeJeu.TEXTE)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(n)
		var r := ThemeJeu.texte(str(t.get("role", "")), 16, ThemeJeu.TEXTE_DOUX)
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(r)
		if interroges.has(pnj):
			var dit := ThemeJeu.manuscrit("« %s »" % QuetesHistoire.indice(h, id_quete, pnj), 22)
			dit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dit.custom_minimum_size.x = 290
			dit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.add_child(dit)
		else:
			var ordre := OrdreParlerHistoire.new("interroger", id_quete, pnj)
			var b := _bouton(c, "Interroger", _donner.bind(ordre), false, ordre.verifier(partie))
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		carte.add_child(c)
		ligne.add_child(carte)
	_contenu.add_child(ligne)
	var bas := ThemeJeu.ligne(12)
	var reste := temoins.filter(func(p: String) -> bool: return not interroges.has(p)).size()
	var accuser := OrdreParlerHistoire.new("accuser", id_quete)
	var info := ThemeJeu.paragraphe(("%d personne%s sur %d. Interroge tout le monde avant d'accuser." % [interroges.size(),
		"s" if interroges.size() > 1 else "", temoins.size()]) if reste > 0
		else "Tout désigne %s. Un seul essai : si tu rates, l'espion s'enfuit avec les plans." % h.remplir("{TRAITRE_NOM}"), 18, ThemeJeu.TEXTE)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bas.add_child(info)
	_fermer_bouton(bas)
	if q["statut"] == "en_cours":
		var texte := "Accuser" if reste > 0 else "Accuser %s : %d %%" % [h.remplir("{TRAITRE_NOM}"), accuser.chance(partie)]
		_bouton(bas, texte, _donner.bind(accuser), true, accuser.verifier(partie))
	_contenu.add_child(bas)
	if q["statut"] != "en_cours":
		_contenu.add_child(ThemeJeu.titre("L'espion est démasqué." if q["statut"] == "reussie" else "L'espion s'est enfui.", 28,
			ThemeJeu.BIEN if q["statut"] == "reussie" else ThemeJeu.MAL))


# --- Convaincre (clan rebelle, festin) -----------------------------------------------------

func _convaincre(id_quete: String) -> void:
	var partie := modele.partie
	var h := partie.histoire
	var q := QuetesHistoire.de(h, id_quete)
	var l := ThemeJeu.ligne(24)
	l.add_child(_rond("lieu_village" if id_quete == "clans" else "lieu_feu", ThemeJeu.TITRE, 150))
	var c := ThemeJeu.colonne(8)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(ThemeJeu.titre(str(q["titre"]), 38, ThemeJeu.TITRE))
	c.add_child(ThemeJeu.texte("Dernier jour : %d" % int(q["echeance"]), 17, ThemeJeu.BIEN, true))
	var offre := ThemeJeu.paragraphe(str(q["offre"]), 20, ThemeJeu.TEXTE)
	offre.custom_minimum_size.x = 780
	c.add_child(offre)
	var tests: Dictionary = q["tests"]
	if tests.has("convaincre"):
		c.add_child(ThemeJeu.titre("C'est réussi !" if tests["convaincre"] else "C'est raté.", 30,
			ThemeJeu.BIEN if tests["convaincre"] else ThemeJeu.MAL))
		if not tests["convaincre"] and q["statut"] == "en_cours":
			c.add_child(ThemeJeu.paragraphe("Il reste à battre le groupe d'à côté avant le jour %d." % int(q["echeance"]), 19, ThemeJeu.TEXTE))
		var b := ThemeJeu.ligne(12)
		if q["statut"] == "en_cours" and int(q["groupe"]) >= 0:
			var g := _groupe(int(q["groupe"]))
			if not g.is_empty():
				_montrer_bouton(b, g["case"])
		_fermer_bouton(b, "Continuer", true)
		c.add_child(b)
	else:
		var ordre := OrdreParlerHistoire.new("convaincre", id_quete)
		var boutons := ThemeJeu.ligne(14)
		var raison := ordre.verifier(partie)
		_bouton(boutons, "Convaincre : %d %%" % ordre.chance(partie) if raison.is_empty() else "Convaincre",
			_donner.bind(ordre), true, raison)
		if int(q["groupe"]) >= 0:
			var g := _groupe(int(q["groupe"]))
			if not g.is_empty():
				_bouton(boutons, "Se battre plutôt", func() -> void: montrer.emit(g["case"]))
		_fermer_bouton(boutons)
		c.add_child(boutons)
		c.add_child(ThemeJeu.texte("Un seul essai. Raté, il faut se battre.", 16, ThemeJeu.TEXTE_DOUX))
	l.add_child(c)
	_contenu.add_child(l)


# --- La finale ------------------------------------------------------------------------------

func _finale() -> void:
	var partie := modele.partie
	var h := partie.histoire
	var i := ModeleHistoire.intrigue(partie)
	var textes: Dictionary = ModeleHistoire.textes().get("finale", {})
	var l := ThemeJeu.ligne(20)
	l.add_child(_rond("combat_capacite", ThemeJeu.MAL, 120))
	var c := ThemeJeu.colonne(4)
	c.add_child(ThemeJeu.texte("Jour %d" % partie.horloge.jour, 17, ThemeJeu.MAL, true))
	c.add_child(ThemeJeu.titre(h.remplir(str(textes.get("titre", "La horde est en marche"))), 40, ThemeJeu.TITRE))
	var annonce := _annonce_de("finale")
	for e: Dictionary in h.journal:
		if str(e["genre"]) == "finale":
			annonce = e
	c.add_child(ThemeJeu.paragraphe(str(annonce.get("texte", "")), 20, ThemeJeu.TEXTE))
	l.add_child(c)
	_contenu.add_child(l)
	# Sa force : cinq mots, l'actuel en rouge.
	_contenu.add_child(ThemeJeu.titre("Sa force", 26, ThemeJeu.BIEN))
	var echelle := ModeleHistoire.echelle_de_force(partie)
	var ligne_force := ThemeJeu.ligne(10)
	for k in (echelle[0] as Array).size():
		var actuel: bool = k == int(echelle[1])
		var cm := ThemeJeu.colonne(4)
		cm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var barre := ColorRect.new()
		barre.custom_minimum_size = Vector2(0, 10)
		barre.color = ThemeJeu.MAL if actuel else Color(ThemeJeu.TEXTE_DOUX, 0.3)
		cm.add_child(barre)
		var m := ThemeJeu.texte(str(echelle[0][k]), 18 if actuel else 16, ThemeJeu.MAL if actuel else ThemeJeu.TEXTE_DOUX, actuel)
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cm.add_child(m)
		ligne_force.add_child(cm)
	_contenu.add_child(ligne_force)
	_ajouter_jauge(_contenu, i)
	var raisons := ModeleHistoire.raisons_triees(partie)
	var deux := ThemeJeu.ligne(30)
	for cote in [["Ce qui la renforce", "renforce", ThemeJeu.MAL, "combat_capacite"], ["Ce qui l'affaiblit", "affaiblit", ThemeJeu.BIEN, "res_defense"]]:
		var cc := ThemeJeu.colonne(6)
		cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cc.add_child(ThemeJeu.titre(str(cote[0]), 24, cote[2]))
		var liste: Array = raisons[cote[1]]
		if liste.is_empty():
			cc.add_child(ThemeJeu.texte("Rien pour l'instant.", 17, ThemeJeu.TEXTE_DOUX))
		for r: String in liste:
			var lr := ThemeJeu.ligne(10)
			lr.add_child(ThemeJeu.jeton_icone(str(cote[3]), 34))
			var p := ThemeJeu.paragraphe(r, 18, ThemeJeu.TEXTE)
			p.custom_minimum_size.x = 440
			lr.add_child(p)
			cc.add_child(lr)
		deux.add_child(cc)
	_contenu.add_child(deux)
	var bas := ThemeJeu.ligne(12)
	var regle := ThemeJeu.paragraphe(str(textes.get("regle", "")), 17, ThemeJeu.TEXTE_DOUX)
	regle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bas.add_child(regle)
	_bouton(bas, "Voir l'intrigue", ouvrir.bind(modele, {"genre": "intrigue"}))
	_fermer_bouton(bas, "Préparer la défense", true)
	_contenu.add_child(bas)


func _vague() -> void:
	var partie := modele.partie
	var h := partie.histoire
	var f: Dictionary = h.finale
	var total := int(f.get("nb_vagues", 0))
	var en_cours := ModeleHistoire.vague_en_cours(partie)
	_entete(h.remplir("La horde est aux portes"), "Vague %d sur %d." % [en_cours, total] if en_cours > 0 else "",
		"Force de la horde\n" + h.mot_de_la_force())
	var ligne := ThemeJeu.ligne(14)
	for k in range(1, total + 1):
		var carte := _case_de_papier(260)
		var c := ThemeJeu.colonne(4)
		var battue := en_cours == 0 or k < en_cours
		c.add_child(_rond("combat_epee", ThemeJeu.BIEN if battue else ThemeJeu.MAL, 80))
		# Le chiffre en Bree Serif : le 1 d'Almendra ressemble à un I.
		var t := ThemeJeu.ligne(6)
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		t.add_child(ThemeJeu.titre("Vague", 26, ThemeJeu.TEXTE))
		t.add_child(ThemeJeu.chiffre(str(k), 26, ThemeJeu.TEXTE))
		c.add_child(t)
		var e := ThemeJeu.texte("Battue" if battue else "Maintenant" if k == en_cours else
			("%s et sa garde" % h.remplir("{CHEF}") if k == total else "Ensuite"), 17, ThemeJeu.BIEN if battue else ThemeJeu.MAL, true)
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(e)
		carte.add_child(c)
		ligne.add_child(carte)
	_contenu.add_child(ligne)
	var bas := ThemeJeu.ligne(12)
	var regle := ThemeJeu.paragraphe(str((ModeleHistoire.textes().get("finale", {}) as Dictionary).get("regle", "")), 17, ThemeJeu.TEXTE)
	regle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bas.add_child(regle)
	_fermer_bouton(bas, "Se battre", true)
	_contenu.add_child(bas)


func _fin() -> void:
	var partie := modele.partie
	var h := partie.histoire
	var etat := str(quoi.get("etat", h.finale["etat"]))
	var pertes: Dictionary = quoi.get("pertes", h.finale.get("pertes", {}))
	var textes: Dictionary = ModeleHistoire.textes().get("fin", {})
	var victoire := etat == "victoire"
	var rond := _rond("res_defense" if victoire else "combat_capacite", ThemeJeu.BIEN if victoire else ThemeJeu.MAL, 100)
	_contenu.add_child(rond)
	var jour_fin := h.jour_de_la_finale()
	for e: Dictionary in h.journal:
		if str(e["genre"]) == "fin":
			jour_fin = int(e["jour"])
	var sous := ThemeJeu.texte(h.remplir("La horde de {CHEF}, jour %d" % jour_fin), 17, ThemeJeu.TEXTE_DOUX)
	sous.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contenu.add_child(sous)
	var cle := "victoire" if victoire else "defaite" if not pertes.is_empty() else "defaite_nomade"
	var titre := ThemeJeu.titre(h.remplir(str(textes.get(cle, ""))), 52, ThemeJeu.BIEN if victoire else ThemeJeu.MAL)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contenu.add_child(titre)
	var epilogue := ThemeJeu.paragraphe(str(quoi.get("epilogue", FinaleHistoire.epilogue(h))), 20, ThemeJeu.TEXTE)
	epilogue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contenu.add_child(epilogue)
	if not pertes.is_empty():
		var lp := ThemeJeu.ligne(24)
		lp.add_child(ThemeJeu.titre("Ce que la horde a pris", 24, ThemeJeu.MAL))
		var morceaux: Array[String] = []
		if int(pertes.get("or_pc", 0)) > 0:
			morceaux.append(Marchand.en_pieces(int(pertes["or_pc"])))
		for s: String in (pertes.get("stocks", {}) as Dictionary):
			morceaux.append("%d %s" % [int(pertes["stocks"][s]), "vivres" if s == "nourriture" else s])
		var abimes: Array = pertes.get("batiments", [])
		if not abimes.is_empty():
			var jours_arret := int(pertes.get("jours", 0))
			morceaux.append("bâtiments abîmés : %s%s" % [", ".join(abimes.map(func(b: Variant) -> String: return str(b))),
				" (arrêt %d jours)" % jours_arret if jours_arret > 0 else ""])
		lp.add_child(ThemeJeu.texte(", ".join(morceaux), 18, ThemeJeu.TEXTE, true))
		_contenu.add_child(lp)
	var raisons := ModeleHistoire.raisons_triees(partie)
	if not (raisons["renforce"] as Array).is_empty() or not (raisons["affaiblit"] as Array).is_empty():
		_contenu.add_child(ThemeJeu.titre("Ce qui a compté", 24, ThemeJeu.BIEN))
		for r: String in raisons["affaiblit"]:
			_contenu.add_child(ThemeJeu.texte("• " + r, 17, ThemeJeu.BIEN))
		for r: String in raisons["renforce"]:
			_contenu.add_child(ThemeJeu.texte("• " + r, 17, ThemeJeu.MAL))
	var b := _fermer_bouton(_contenu, "Continuer la partie", true)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var suite := ThemeJeu.texte(str(textes.get("suite", "")), 16, ThemeJeu.TEXTE_DOUX)
	suite.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contenu.add_child(suite)
