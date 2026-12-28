class_name EcranPartie
extends Node
## L'écran de partie, d'après les maquettes du 22 déc. (style « la table de la taverne ») :
## la carte du monde en plein écran, ou la ville quand le groupe y est ; le bandeau du
## jour en haut, la quête en haut à gauche, les actions de tous les jours en haut à droite,
## le groupe en bas à gauche, les onglets (Ville, Carte, Groupe, Sac, Journal) en bas au
## centre et « Finir la journée » en bas à droite. Ce qu'on sait d'une case s'affiche près
## de la souris. Les lieux de la ville ouvrent un dialogue avec leurs actions.
##
## Il affiche ModelePartie et lui transmet les clics ; les écrans de combat, d'inventaire,
## de repos long, de dons et le bilan s'ouvrent par-dessus. Tout l'habillage vient de ThemeJeu.
##
## Clavier : les touches de ReglagesJoueur (onglets, revenir sur le groupe) ; Échap ferme ce
## qui est ouvert, sinon ouvre le menu de pause.
## Souris : clic gauche sur une case pour y marcher (le groupe continue tout seul, action après
## action, tant que rien ne l'arrête) ; clic gauche glissé, deux doigts ou bord de l'écran pour
## bouger la carte ; molette, pincement ou boutons pour zoomer (CameraCarte, GestesSouris).

signal retour_au_menu

const ONGLETS := [
	["ville", "Ville", "onglet_ville"], ["carte", "Carte", "onglet_carte"], ["groupe", "Groupe", "onglet_groupe"],
	["sac", "Sac", "onglet_sac"], ["journal", "Journal", "onglet_journal"],
]
## Les lieux de la ville, posés sur le décor (coin haut gauche de l'étiquette, en 1600 x 900),
## et les sections du modèle qu'ils ouvrent.
## « ancre » : [centre x, haut y] de l'étiquette sur le décor de 1600 x 900
## (theme_taverne.json, images.lieux_de_la_ville, fil de l'interface, 22 déc.).
const LIEUX_DE_LA_VILLE := [
	{"id": "route", "nom": "Partir sur la carte", "icone": "onglet_carte", "ancre": Vector2(840, 206)},
	{"id": "auberge", "nom": "Auberge", "icone": "lieu_auberge", "ancre": Vector2(480, 430), "sections": ["auberge"]},
	{"id": "feu", "nom": "Feu de camp", "icone": "lieu_feu", "ancre": Vector2(805, 585), "sections": ["gouverner"]},
	{"id": "marchand", "nom": "Marchand", "icone": "lieu_marchand", "ancre": Vector2(400, 668),
		"sections": ["quetes", "marchand", "vendre"]},
]
## Largeur libre à gauche des onglets, pour les fiches du groupe.
const PLACE_DU_GROUPE := 530.0
const DECOR_VILLE := "res://images/interface/taverne/decors/ville.jpg"

var modele: ModelePartie

## La carte et tout ce qui est posé dessus (caméra comprise).
var _monde: Node2D
var _carte: Carte
var _calque: CalquePartie
var _surbrillance: Surbrillance
var _pion: Heros
var _camera: CameraCarte
var _calque_ecrans: CanvasLayer
## L'écran ouvert par-dessus (combat, inventaire…), ou null.
var _ecran_ouvert: Control
## Faux pour une feuille posée sur un voile (histoire) : la partie se voit derrière.
var _ecran_couvrant: bool = true
## Vrai quand cet écran est un combat (pour la musique).
var _en_combat: bool = false
## Les cases atteignables de la prochaine action (coordonnées axiales).
var _atteignables: Dictionary = {}

var _interface: CanvasLayer
var _vue_ville: Control
var _etiquettes_ville: Dictionary = {}
var _jour: Label
var _jour_numero: Label
var _soleils: HBoxContainer
var _reste: Label
var _or: Label
var _vivres: Label
var _quete: PanelContainer
var _quete_contenu: VBoxContainer
var _rapides: VBoxContainer
var _groupe: HBoxContainer
var _onglets: Dictionary = {}
var _bouton_finir: Button
var _message: PanelContainer
var _texte_message: Label
var _info: PanelContainer
var _bulle: Control
var _dialogue: Control
## Ce que montre le dialogue ouvert : {genre: "lieu"|"groupe"|"journal"|"attaquer"|"chef", lieu}.
var _dialogue_ouvert: Dictionary = {}
## « carte » ou « ville ».
var _vue: String = "carte"
## La visite guidée en cours, au-dessus de tout, ou null. Les conseils déjà lus sont dans
## ReglagesJoueur : ils suivent le joueur d'une partie à l'autre.
var _visite: VisiteGuidee
var _calque_visite: CanvasLayer
## Vrai si Échap peut fermer l'écran ouvert (sac, dons, repos long ; pas un combat).
var _echap_ferme: bool = false
## Les zones que montrent les visites.
var _zone_jour: Control
var _bouton_menu: Button
var _zone_caracteristiques: Control
var _zone_chiffres: Control
var _bouton_explications: Button
var _depart: Vector2i
## La case où le groupe se rend (coordonnées axiales), ou null.
var _destination: Variant = null
## Vrai quand la route s'est arrêtée d'elle-même (monstres en vue) : le joueur décide de la suite.
var _route_en_pause: bool = false
## Vrai entre l'appui et le relâchement du clic gauche sur la carte.
var _appui_sur_la_carte: bool = false
## La caméra suit la marche, sauf si le joueur regarde ailleurs.
var _camera_suit: bool = true
var _bouton_route: Button
var _boutons_de_vue: HBoxContainer


func ouvrir(modele_de_partie: ModelePartie) -> void:
	modele = modele_de_partie
	if _carte == null:
		_construire()
	modele.modifie.connect(_rafraichir)
	modele.partie.bus.evenement.connect(Sons.sur_annonce)
	_carte.afficher_monde(modele.partie.monde(), modele.catalogue)
	_calque.modele = modele
	_calque.peinte = _carte.peinte
	_camera.definir_limites(_carte.limites_en_pixels())
	_pion.nom_affiche = modele.partie.heros_principal().nom if modele.partie.heros_principal() else "Groupe"
	_depart = modele.partie.position
	# On arrive dans sa ville : on la voit d'abord.
	_vue = "ville" if modele.partie.en_ville() else "carte"
	_rafraichir()
	_centrer()


func _construire() -> void:
	_monde = Node2D.new()
	add_child(_monde)
	_carte = Carte.new()
	_monde.add_child(_carte)
	_calque = CalquePartie.new()
	_monde.add_child(_calque)
	_surbrillance = Surbrillance.new()
	_monde.add_child(_surbrillance)
	_pion = Heros.new()
	_pion.a_avance.connect(func() -> void:
		if _camera_suit:
			_camera.centrer_sur(_pion.position))
	_pion.est_arrive.connect(_continuer_la_route)
	_monde.add_child(_pion)
	_camera = CameraCarte.new()
	_monde.add_child(_camera)
	_camera.make_current()
	_camera.zoom = Vector2(1.0, 1.0)
	_camera.deplacee_par_le_joueur.connect(func() -> void:
		_camera_suit = false
		_info.visible = false)

	_interface = CanvasLayer.new()
	add_child(_interface)
	_vue_ville = _construire_ville()
	_interface.add_child(_vue_ville)
	_interface.add_child(_construire_bandeau())
	_quete = ThemeJeu.boite()
	_quete.position = Vector2(24, 92)
	_quete.custom_minimum_size.x = 372
	_quete.rotation_degrees = -0.6
	_quete_contenu = ThemeJeu.colonne(6)
	_quete.add_child(_quete_contenu)
	_interface.add_child(_quete)
	_rapides = ThemeJeu.colonne(12)
	_rapides.anchor_left = 1.0
	_rapides.anchor_right = 1.0
	_rapides.offset_left = -380
	_rapides.offset_right = -24
	_rapides.offset_top = 96
	_interface.add_child(_rapides)
	_groupe = ThemeJeu.ligne(16)
	_groupe.anchor_top = 1.0
	_groupe.anchor_bottom = 1.0
	_groupe.offset_left = 24
	_groupe.offset_top = -104
	_groupe.offset_bottom = -20
	_interface.add_child(_groupe)
	_interface.add_child(_construire_onglets())
	_bouton_finir = ThemeJeu.bouton_principal("Finir la journée", 28)
	_bouton_finir.icon = ThemeJeu.texture_icone("action_finir_journee")
	_bouton_finir.add_theme_constant_override("icon_max_width", 34)
	_bouton_finir.anchor_left = 1.0
	_bouton_finir.anchor_right = 1.0
	_bouton_finir.anchor_top = 1.0
	_bouton_finir.anchor_bottom = 1.0
	_bouton_finir.offset_left = -330
	_bouton_finir.offset_right = -24
	_bouton_finir.offset_top = -100
	_bouton_finir.offset_bottom = -28
	_bouton_finir.pressed.connect(_finir_la_journee)
	_interface.add_child(_bouton_finir)
	_construire_les_boutons_de_la_carte()
	_message = ThemeJeu.etiquette()
	_message.anchor_left = 0.5
	_message.anchor_right = 0.5
	_message.offset_left = -360
	_message.offset_right = 360
	_message.offset_top = 92
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texte_message = ThemeJeu.paragraphe("", 19, ThemeJeu.MAL)
	_texte_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_child(_texte_message)
	_interface.add_child(_message)
	_info = ThemeJeu.boite()
	_info.custom_minimum_size.x = 320
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.z_index = 10
	_info.visible = false
	_interface.add_child(_info)

	_calque_ecrans = CanvasLayer.new()
	_calque_ecrans.layer = 2
	add_child(_calque_ecrans)
	_calque_visite = CanvasLayer.new()
	_calque_visite.layer = 3
	add_child(_calque_visite)


## Au-dessus de « Finir la journée » : reprendre la route. Au-dessus du groupe : zoomer et
## revenir sur le groupe, sans clavier ni molette.
func _construire_les_boutons_de_la_carte() -> void:
	_bouton_route = ThemeJeu.bouton("", 19)
	_bouton_route.anchor_left = 1.0
	_bouton_route.anchor_right = 1.0
	_bouton_route.anchor_top = 1.0
	_bouton_route.anchor_bottom = 1.0
	_bouton_route.offset_left = -330
	_bouton_route.offset_right = -24
	_bouton_route.offset_top = -158
	_bouton_route.offset_bottom = -110
	_bouton_route.visible = false
	_bouton_route.pressed.connect(func() -> void:
		if _destination != null:
			_marcher_vers(_destination))
	_interface.add_child(_bouton_route)
	_boutons_de_vue = ThemeJeu.ligne(8)
	_boutons_de_vue.anchor_top = 1.0
	_boutons_de_vue.anchor_bottom = 1.0
	_boutons_de_vue.offset_left = 24
	_boutons_de_vue.offset_top = -162
	_boutons_de_vue.offset_bottom = -116
	for b: Array in [["+", "Zoomer", func() -> void: _camera.zoomer(1.25)],
			["–", "Dézoomer", func() -> void: _camera.zoomer(0.8)],
			["Mon groupe", "Revenir sur le groupe", _centrer]]:
		var bouton := ThemeJeu.bouton(str(b[0]), 20)
		bouton.custom_minimum_size.x = 48
		bouton.tooltip_text = b[1]
		bouton.pressed.connect(b[2])
		_boutons_de_vue.add_child(bouton)
	_interface.add_child(_boutons_de_vue)


## Le bandeau en bois du haut : jour et moment, soleils des actions, or, vivres, menu.
func _construire_bandeau() -> Control:
	var bandeau := PanelContainer.new()
	bandeau.add_theme_stylebox_override("panel", ThemeJeu.cadre_image("bandeau_bois"))
	bandeau.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bandeau.custom_minimum_size.y = 74
	var ligne := ThemeJeu.ligne(18)
	bandeau.add_child(ligne)
	_zone_jour = ThemeJeu.ligne(18)
	_zone_jour.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	TextesPriseEnMain.expliquer(_zone_jour, "Journée")
	ligne.add_child(_zone_jour)
	# « Jour 1, matin » : le chiffre en Bree Serif (le 1 d'Almendra ressemble à un I).
	var jour := ThemeJeu.ligne(0)
	jour.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	jour.add_child(ThemeJeu.titre("Jour ", 36))
	_jour_numero = ThemeJeu.chiffre("", 34, ThemeJeu.TITRE_SUR_BOIS)
	jour.add_child(_jour_numero)
	_jour = ThemeJeu.titre("", 36)
	jour.add_child(_jour)
	_zone_jour.add_child(jour)
	_soleils = ThemeJeu.ligne(4)
	_soleils.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_zone_jour.add_child(_soleils)
	_reste = ThemeJeu.texte("", 19, ThemeJeu.SUR_BOIS)
	_reste.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_zone_jour.add_child(_reste)
	var espace := Control.new()
	espace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(espace)
	_or = _ressource(ligne, "res_or", "Or")
	_vivres = _ressource(ligne, "res_vivres", "Vivres")
	var menu := ThemeJeu.bouton("Menu", 20)
	menu.custom_minimum_size.x = 100
	menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu.pressed.connect(_ouvrir.bind("pause"))
	_bouton_menu = menu
	ligne.add_child(menu)
	return bandeau


func _ressource(parent: Control, icone: String, mot: String) -> Label:
	var l := ThemeJeu.ligne(6)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	TextesPriseEnMain.expliquer(l, mot)
	var ic := ThemeJeu.icone(icone, 28, ThemeJeu.CHOISI)
	if ic:
		l.add_child(ic)
	var t := ThemeJeu.texte("", 21, ThemeJeu.SUR_BOIS, true)
	l.add_child(t)
	parent.add_child(l)
	return t


## Les onglets en bas au centre : jetons ronds avec leur nom en dessous.
func _construire_onglets() -> Control:
	var ligne := ThemeJeu.ligne(14)
	ligne.anchor_left = 0.5
	ligne.anchor_right = 0.5
	ligne.anchor_top = 1.0
	ligne.anchor_bottom = 1.0
	ligne.offset_left = -230
	ligne.offset_right = 230
	ligne.offset_top = -116
	ligne.offset_bottom = -12
	ligne.alignment = BoxContainer.ALIGNMENT_CENTER
	for o: Array in ONGLETS:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size = Vector2(80, 104)
		b.tooltip_text = _aide_de_l_onglet(o)
		b.pressed.connect(_choisir_onglet.bind(o[0]))
		var c := ThemeJeu.colonne(0)
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var centre := CenterContainer.new()
		centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		centre.add_child(ThemeJeu.jeton_icone(o[2], 72))
		c.add_child(centre)
		var nom := ThemeJeu.etiquette()
		nom.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		nom.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := ThemeJeu.texte(o[1], 17, ThemeJeu.TEXTE, true)
		nom.add_child(l)
		c.add_child(nom)
		b.add_child(c)
		ligne.add_child(b)
		_onglets[o[0]] = b
	return ligne


## « Sac (I) » : le nom de l'onglet et sa touche.
func _aide_de_l_onglet(o: Array) -> String:
	return "%s (%s)" % [o[1], ReglagesJoueur.nom_de_touche(ReglagesJoueur.touche(o[0]))]


## La ville : le décor plein écran et une étiquette par lieu.
func _construire_ville() -> Control:
	var vue := Control.new()
	vue.set_anchors_preset(Control.PRESET_FULL_RECT)
	vue.mouse_filter = Control.MOUSE_FILTER_STOP
	var decor := TextureRect.new()
	decor.texture = load(DECOR_VILLE) if ResourceLoader.exists(DECOR_VILLE) else null
	decor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	decor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	decor.set_anchors_preset(Control.PRESET_FULL_RECT)
	decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vue.add_child(decor)
	for lieu: Dictionary in LIEUX_DE_LA_VILLE:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size = Vector2(250, 64)
		ThemeJeu.styler_carte(b, false)
		b.pressed.connect(_ouvrir_lieu_de_la_ville.bind(str(lieu["id"])))
		var l := ThemeJeu.ligne(10)
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.offset_left = 6
		l.offset_right = -14
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var j := ThemeJeu.jeton_icone(str(lieu["icone"]), 56)
		j.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(j)
		var c := ThemeJeu.colonne(0)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(ThemeJeu.titre(str(lieu["nom"]), 26, ThemeJeu.TEXTE))
		var sous := ThemeJeu.texte("", 16, ThemeJeu.TEXTE)
		c.add_child(sous)
		l.add_child(c)
		b.add_child(l)
		vue.add_child(b)
		_etiquettes_ville[lieu["id"]] = {"bouton": b, "sous": sous, "ancre": lieu["ancre"]}
	vue.resized.connect(func() -> void:
		if modele and _vue == "ville":
			_placer_les_etiquettes()
			_rafraichir_bulle())
	return vue


# --- Affichage -------------------------------------------------------------------------

## Sous la ville ou un écran plein, la carte ne se voit pas : elle ne se dessine plus et
## la caméra ne bouge plus. Pareil pour l'interface de la carte sous un écran plein.
func _cacher_ce_qui_est_couvert() -> void:
	var couvert := _ecran_ouvert != null and _ecran_couvrant
	_monde.visible = not couvert and _vue == "carte"
	_monde.process_mode = Node.PROCESS_MODE_INHERIT if _monde.visible and _ecran_ouvert == null else Node.PROCESS_MODE_DISABLED
	_interface.visible = not couvert
	Sons.musique(_musique_du_moment())


func _musique_du_moment() -> String:
	if _en_combat:
		return "finale" if ModeleHistoire.vague_en_cours(modele.partie) > 0 else "combat"
	return _vue


func _rafraichir() -> void:
	var partie := modele.partie
	var chef := partie.heros_principal()
	_pion.portrait = ImagesCombat.portrait_de(chef) if chef else null
	_pion.planche = Personnage3D.planche_de(chef)
	_pion.dans_un_lieu = _calque.lieu_dessine(partie.position)
	if _vue == "ville" and not partie.en_ville():
		_vue = "carte"
	_rafraichir_bandeau()
	_rafraichir_quete()
	_rafraichir_rapides()
	_rafraichir_groupe()
	_rafraichir_onglets()
	_rafraichir_ville()
	_cacher_ce_qui_est_couvert()
	_texte_message.text = modele.message
	_message.visible = not modele.message.is_empty()
	var finir := modele.action_finir_journee()
	_bouton_finir.disabled = not str(finir["raison"]).is_empty()
	_bouton_finir.tooltip_text = str(finir["raison"])
	var case_pion := GrilleHex.axial_vers_case(partie.position)
	if case_pion != _pion.case_actuelle or _pion.position == Vector2.ZERO:
		_pion.placer(case_pion)
		_centrer()
	_pion.placer(case_pion)
	_atteignables = modele.atteignables()
	var en_offset := {}
	for c: Vector2i in _atteignables:
		var d: Dictionary = _atteignables[c]
		en_offset[GrilleHex.axial_vers_case(c)] = {"cout": d["cout"], "depuis": GrilleHex.axial_vers_case(d["depuis"])}
	_surbrillance.atteignables = en_offset
	_montrer_la_route()
	_surbrillance.queue_redraw()
	_info.visible = false
	_calque.rafraichir()
	if partie.position != _depart:
		ReglagesJoueur.marquer_lu("marcher")
	# Le dialogue ouvert suit la partie (un achat retire l'objet de la liste…).
	# La succession et l'héritage réglés, leur dialogue se ferme de lui-même.
	var genre_ouvert := str(_dialogue_ouvert.get("genre", ""))
	if (genre_ouvert == "chef" and not partie.chef_a_choisir) or (genre_ouvert == "heritage" and partie.heritage_a_choisir.is_empty()):
		_fermer_dialogue(false)
	if not _dialogue_ouvert.is_empty():
		_ouvrir_dialogue(_dialogue_ouvert)
	_rafraichir_bulle()
	# Une nouvelle importante (quête finie, mort…) passe avant tout, une à la fois ; le dialogue
	# d'où elle vient (le marchand…) revient ensuite.
	if genre_ouvert == "nouvelle" and not _dialogue_ouvert.is_empty():
		return
	if _ecran_ouvert == null and not modele.nouvelles.is_empty():
		_ouvrir_dialogue({"genre": "nouvelle", "nouvelle": modele.nouvelles.pop_front(), "avant": _dialogue_ouvert})
		return
	# Les nouvelles de l'histoire d'abord (un choix, une quête, la finale…), une à la fois ;
	# puis une rencontre s'ouvre d'elle-même sur le plan de combat ; la succession et la fin aussi.
	if _ecran_ouvert == null and _dialogue_ouvert.is_empty() and not modele.histoire_a_montrer.is_empty():
		_ouvrir_histoire.call_deferred(modele.histoire_a_montrer.pop_front())
	elif _ecran_ouvert == null and modele.combat_a_jouer() != null:
		_ouvrir_combat(modele.combat_a_jouer())
	elif _ecran_ouvert == null and partie.est_terminee():
		_ouvrir("bilan")
	elif partie.chef_a_choisir and _dialogue_ouvert.get("genre", "") != "chef":
		_ouvrir_dialogue({"genre": "chef"})
	elif not partie.chef_a_choisir and not partie.heritage_a_choisir.is_empty() and _dialogue_ouvert.get("genre", "") != "heritage":
		_ouvrir_dialogue({"genre": "heritage"})
	else:
		_proposer_la_visite()


# --- Visites guidées --------------------------------------------------------------------

## La prochaine visite à faire ici : l'interface d'abord, puis la carte la première fois
## qu'on la voit, et les chiffres du héros à la première ouverture de l'onglet Groupe.
func _proposer_la_visite() -> void:
	if _visite != null or _ecran_ouvert != null:
		return
	if not _dialogue_ouvert.is_empty():
		if str(_dialogue_ouvert.get("genre", "")) == "groupe":
			_visite = VisiteGuidee.proposer(_calque_visite, "heros", {
				"caracteristiques": func() -> Rect2: return VisiteGuidee.zone_des([_zone_caracteristiques]),
				"chiffres": func() -> Rect2: return VisiteGuidee.zone_des([_zone_chiffres]),
				"explications": func() -> Rect2: return VisiteGuidee.zone_des([_bouton_explications])})
	else:
		_visite = VisiteGuidee.proposer(_calque_visite, "interface", {
			"jour": func() -> Rect2: return VisiteGuidee.zone_des([_zone_jour]),
			"ressources": func() -> Rect2: return VisiteGuidee.zone_des([_or.get_parent(), _vivres.get_parent()]),
			"groupe": func() -> Rect2: return VisiteGuidee.zone_des(_groupe.get_children()),
			"onglets": func() -> Rect2: return VisiteGuidee.zone_des(_onglets.values()),
			"finir": func() -> Rect2: return VisiteGuidee.zone_des([_bouton_finir]),
			"menu": func() -> Rect2: return VisiteGuidee.zone_des([_bouton_menu])})
		if _visite == null and _vue == "carte":
			_visite = VisiteGuidee.proposer(_calque_visite, "carte", {
				"pion": _zone_du_pion,
				"rapides": func() -> Rect2: return VisiteGuidee.zone_des(_rapides.get_children()),
				"quete": func() -> Rect2: return VisiteGuidee.zone_des([_quete])})
	if _visite:
		_visite.finie.connect(func() -> void:
			_visite = null
			_rafraichir())
		_rafraichir_bulle()


## Le groupe et les cases autour, à l'écran.
func _zone_du_pion() -> Rect2:
	var centre := _pion.get_global_transform_with_canvas().origin
	return Rect2(centre - Vector2(150, 130), Vector2(300, 260))


func _rafraichir_bandeau() -> void:
	var etat := modele.etat_du_jour()
	_jour_numero.text = str(int(etat["jour"]))
	_jour.text = ", " + str(etat["moment"])
	for enfant in _soleils.get_children():
		enfant.queue_free()
	for i in int(etat["actions_max"]):
		var reste := i < int(etat["actions"])
		var s := ThemeJeu.icone("res_soleil", 28, ThemeJeu.CHOISI if reste else Color(ThemeJeu.SUR_BOIS_DOUX, 0.35))
		if s:
			_soleils.add_child(s)
	var n := int(etat["actions"])
	_reste.text = "la nuit tombe" if n == 0 else "1 action avant la nuit" if n == 1 else "%d actions avant la nuit" % n
	if int(etat["marche"]) > 0:
		_reste.text += "  ·  %d case%s de marche en réserve" % [int(etat["marche"]), "s" if int(etat["marche"]) > 1 else ""]
	_or.text = str(etat["or"])
	_vivres.text = "%d vivres" % int(etat["vivres"])


## En haut à gauche : « Pour commencer » en ville au début, sinon la quête en cours.
func _rafraichir_quete() -> void:
	for enfant in _quete_contenu.get_children():
		enfant.queue_free()
	var partie := modele.partie
	var pas := modele.premiers_pas()
	var debut := partie.en_ville() and int(pas["etape"]) < 2 and partie.horloge.jour <= 3
	if debut:
		_quete_contenu.add_child(ThemeJeu.titre("Pour commencer", 30, ThemeJeu.TITRE))
		var objectifs: Array = (TextesPriseEnMain.aubergiste().get("ville", {}) as Dictionary).get("pour_commencer", [])
		for i in objectifs.size():
			var fait: bool = (pas["faits"] as Array)[i]
			var actuel := i == int(pas["etape"])
			var l := ThemeJeu.ligne(10)
			var numero := ThemeJeu.chiffre("✓" if fait else str(i + 1), 18, ThemeJeu.BIEN if fait else ThemeJeu.TEXTE)
			numero.custom_minimum_size.x = 22
			numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_child(numero)
			l.add_child(ThemeJeu.texte(str(objectifs[i]), 19, ThemeJeu.TEXTE if actuel else ThemeJeu.TEXTE_DOUX, actuel))
			_quete_contenu.add_child(l)
		_quete.visible = true
		return
	var q := modele.quete_en_cours()
	if q.is_empty():
		var objectif := TextesPriseEnMain.objectif_de_depart(true) if partie.est_nomade() else {}
		_quete.visible = not objectif.is_empty()
		if _quete.visible:
			_quete_contenu.add_child(ThemeJeu.titre(str(objectif.get("titre", "")), 28, ThemeJeu.TITRE))
			_quete_contenu.add_child(ThemeJeu.paragraphe(str(objectif.get("texte", "")), 18))
		return
	_quete.visible = true
	_quete_contenu.add_child(ThemeJeu.titre("Quête en cours", 30, ThemeJeu.TITRE))
	_quete_contenu.add_child(ThemeJeu.paragraphe(str(q["titre"]), 19, ThemeJeu.TEXTE))
	_quete_contenu.add_child(ThemeJeu.paragraphe(str(q["etape"]), 18, ThemeJeu.TEXTE))
	if not str(q.get("echeance", "")).is_empty():
		_quete_contenu.add_child(ThemeJeu.texte(str(q["echeance"]), 18, ThemeJeu.MAL, true))
	_quete_contenu.add_child(ThemeJeu.texte("Récompense : " + str(q["recompense"]), 18, ThemeJeu.TITRE))
	if q["cible"] != null:
		var montrer := ThemeJeu.bouton("Montrer sur la carte", 18)
		montrer.icon = ThemeJeu.texture_icone("action_montrer")
		montrer.add_theme_constant_override("icon_max_width", 24)
		montrer.pressed.connect(_montrer.bind(q["cible"]))
		_quete_contenu.add_child(montrer)


func _rafraichir_rapides() -> void:
	for enfant in _rapides.get_children():
		enfant.queue_free()
	_rapides.visible = _vue == "carte"
	for action in modele.actions_rapides():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size = Vector2(356, 66)
		b.flat = true
		var raison := str(action["raison"])
		b.disabled = not raison.is_empty()
		b.tooltip_text = raison
		b.pressed.connect(_jouer_action.bind(action))
		var l := ThemeJeu.ligne(10)
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.alignment = BoxContainer.ALIGNMENT_END
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var etiquette := ThemeJeu.etiquette()
		etiquette.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		etiquette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		etiquette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var c := ThemeJeu.colonne(0)
		var t := ThemeJeu.titre(str(action["texte"]), 22, ThemeJeu.TEXTE)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		c.add_child(t)
		var d := ThemeJeu.texte(raison if not raison.is_empty() else str(action.get("detail", "")), 16,
			ThemeJeu.MAL if not raison.is_empty() else ThemeJeu.TEXTE_DOUX)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		c.add_child(d)
		etiquette.add_child(c)
		l.add_child(etiquette)
		var j := ThemeJeu.jeton_icone(str(action.get("icone", "")), 60)
		j.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(j)
		b.add_child(l)
		b.modulate.a = 0.6 if b.disabled else 1.0
		_rapides.add_child(b)


## En bas à gauche : une fiche par héros (portrait, nom, vie, niveau).
func _rafraichir_groupe() -> void:
	for enfant in _groupe.get_children():
		enfant.queue_free()
	# Jusqu'à 8 héros tiennent à gauche des onglets : à deux, de grandes fiches ; à trois ou
	# quatre, de petites ; au-delà, le portrait, la jauge et les points de vie (le reste au survol).
	var nombre := modele.partie.groupe.size()
	_groupe.add_theme_constant_override("separation", 16 if nombre <= 2 else 6)
	for p in modele.partie.groupe:
		var fiche := ThemeJeu.etiquette()
		if nombre > 2:
			_petite_fiche(fiche, p, nombre)
			_groupe.add_child(fiche)
			continue
		fiche.custom_minimum_size = Vector2(230, 80)
		var l := ThemeJeu.ligne(10)
		var anneau := ThemeJeu.MAL if p.mort or p.pv <= 0 else ThemeJeu.CHOISI
		l.add_child(ThemeJeu.medaillon(ImagesCombat.portrait_de(p), 64, anneau))
		var c := ThemeJeu.colonne(2)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.add_child(ThemeJeu.manuscrit(p.nom, 26, ThemeJeu.TEXTE))
		c.add_child(ThemeJeu.jauge(p.pv, p.pv_max, Vector2(130, 12)))
		var etat := "mort" if p.mort else "à terre" if p.pv <= 0 else "%d / %d PV, niv. %d" % [p.pv, p.pv_max, p.niveau]
		c.add_child(ThemeJeu.texte(etat, 16, ThemeJeu.MAL if p.mort or p.pv <= 0 else ThemeJeu.TEXTE))
		l.add_child(c)
		fiche.add_child(l)
		fiche.tooltip_text = _ligne_du_heros(p)
		_groupe.add_child(fiche)


func _petite_fiche(fiche: PanelContainer, p: Personnage, nombre: int) -> void:
	var serree := nombre > 4
	var tombe := p.mort or p.pv <= 0
	var large := floorf((PLACE_DU_GROUPE - 6.0 * (nombre - 1)) / nombre)
	fiche.custom_minimum_size = Vector2(large, 80)
	fiche.size_flags_vertical = Control.SIZE_SHRINK_END
	var cadre := fiche.get_theme_stylebox("panel").duplicate() as StyleBox
	cadre.content_margin_left = 5
	cadre.content_margin_right = 5
	fiche.add_theme_stylebox_override("panel", cadre)
	fiche.tooltip_text = _ligne_du_heros(p)
	var c := ThemeJeu.colonne(2)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var portrait := ThemeJeu.medaillon(ImagesCombat.portrait_de(p), 40, ThemeJeu.MAL if tombe else ThemeJeu.CHOISI)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var points := ThemeJeu.texte("mort" if p.mort else "à terre" if tombe else str(p.pv) if serree
		else "%d / %d PV" % [p.pv, p.pv_max], 15, ThemeJeu.MAL if tombe else ThemeJeu.TEXTE)
	points.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var jauge := ThemeJeu.jauge(p.pv, p.pv_max, Vector2(large - 16.0, 9))
	if serree:
		c.add_child(portrait)
		c.add_child(jauge)
		c.add_child(points)
	else:
		var haut := ThemeJeu.ligne(4)
		haut.add_child(portrait)
		var nom := ThemeJeu.manuscrit(p.nom, 20, ThemeJeu.TEXTE)
		nom.clip_text = true
		nom.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		haut.add_child(nom)
		c.add_child(haut)
		c.add_child(jauge)
		c.add_child(points)
	fiche.add_child(c)


func _ligne_du_heros(p: Personnage) -> String:
	var i := modele.partie.groupe.find(p)
	var lignes := modele.lignes_du_groupe()
	return lignes[i] if i >= 0 and i < lignes.size() else p.nom


func _rafraichir_onglets() -> void:
	var partie := modele.partie
	var actuel := "ville" if _vue == "ville" else "carte"
	if _dialogue_ouvert.get("genre", "") in ["groupe", "journal"]:
		actuel = str(_dialogue_ouvert["genre"])
	for nom: String in _onglets:
		var b: Button = _onglets[nom]
		var centre := b.get_child(0).get_child(0) as CenterContainer
		(centre.get_child(0) as TextureRect).texture = ThemeJeu.texture_jeton(nom == actuel)
	var ville: Button = _onglets["ville"]
	var lieu := modele.lieu_ici()
	ville.disabled = not partie.en_ville() and lieu.is_empty()
	for o: Array in ONGLETS:
		(_onglets[o[0]] as Button).tooltip_text = _aide_de_l_onglet(o)
	ville.tooltip_text = _aide_de_l_onglet(ONGLETS[0]) if partie.en_ville() else str(lieu.get("nom", "Ville")) if not lieu.is_empty() \
		else "Ta ville est loin : marche jusqu'à elle."
	ville.modulate.a = 0.55 if ville.disabled else 1.0


func _rafraichir_ville() -> void:
	_vue_ville.visible = _vue == "ville"
	if not _vue_ville.visible:
		return
	var partie := modele.partie
	var candidats := partie.candidats_auberge.size()
	var offerte := partie.quetes.any(func(q: Dictionary) -> bool: return str(q["statut"]) == "offerte")
	var a_rendre := partie.quetes.any(func(q: Dictionary) -> bool: return str(q["statut"]) == "objectif_rempli")
	var sous := {
		"route": "Retour à la carte du monde",
		"auberge": "Personne à recruter" if candidats == 0 else "1 compagnon à recruter" if candidats == 1
			else "%d compagnons à recruter" % candidats,
		"feu": "Construire, impôts",
		"marchand": "Une quête à te proposer" if offerte else "Ta prime t'attend" if a_rendre else "Acheter et vendre",
	}
	var guide := _lieu_guide_en_ville()
	for id: String in _etiquettes_ville:
		(_etiquettes_ville[id]["sous"] as Label).text = sous.get(id, "")
		var b: Button = _etiquettes_ville[id]["bouton"]
		ThemeJeu.styler_carte(b, id == guide)
		b.custom_minimum_size.x = maxf(250.0, (b.get_child(0) as Control).get_combined_minimum_size().x + 26.0)
	_placer_les_etiquettes()


## Les étiquettes suivent le décor : il couvre toute la vue, donc il grandit et se recentre
## quand la fenêtre n'a pas la forme 16/9 pour laquelle les ancres sont notées.
func _placer_les_etiquettes() -> void:
	var vue := _taille_de_la_vue()
	var decor := Vector2(1600, 900)
	if ResourceLoader.exists(DECOR_VILLE):
		decor = (load(DECOR_VILLE) as Texture2D).get_size()
	var echelle := maxf(vue.x / decor.x, vue.y / decor.y) / maxf(1600.0 / decor.x, 900.0 / decor.y)
	for id: String in _etiquettes_ville:
		var b: Button = _etiquettes_ville[id]["bouton"]
		var ancre: Vector2 = (_etiquettes_ville[id]["ancre"] - Vector2(800, 450)) * echelle + vue / 2.0
		var large := b.custom_minimum_size.x
		b.position = Vector2(clampf(ancre.x - large / 2.0, 16.0, maxf(16.0, vue.x - large - 16.0)), ancre.y)


func _taille_de_la_vue() -> Vector2:
	return _vue_ville.size if _vue_ville.size.x > 0.0 else Vector2(1600, 900)


## Le lieu de la ville que l'aubergiste montre (premiers pas), ou "".
func _lieu_guide_en_ville() -> String:
	var bulles: Array = (TextesPriseEnMain.aubergiste().get("ville", {}) as Dictionary).get("bulles", [])
	var etape := int(modele.premiers_pas()["etape"])
	if modele.partie.horloge.jour > 3 or etape >= bulles.size():
		return ""
	return str((bulles[etape] as Dictionary).get("lieu", ""))


# --- Bulles d'aide ------------------------------------------------------------------------

## Une bulle à la fois : en ville, l'aubergiste montre le prochain lieu ; sur la carte,
## les conseils (marcher, entrer, se reposer, rendre la quête) tant qu'ils ne sont pas lus.
func _rafraichir_bulle() -> void:
	if _bulle:
		_bulle.queue_free()
		_bulle = null
	if _visite != null or _ecran_ouvert != null or not _dialogue_ouvert.is_empty() or not bool(ReglagesJoueur.valeur("conseils")):
		return
	if _vue == "ville":
		var lieu := _lieu_guide_en_ville()
		var bulles: Array = (TextesPriseEnMain.aubergiste().get("ville", {}) as Dictionary).get("bulles", [])
		for b: Dictionary in bulles:
			if str(b.get("lieu", "")) == lieu and not lieu.is_empty():
				var etiquette: Button = _etiquettes_ville.get(lieu, {}).get("bouton")
				_bulle = _bulle_aubergiste(str(b["titre"]), str(b["texte"]), str(b.get("humeur", "moqueur")))
				_bulle.position = _place_de_la_bulle(etiquette)
				_interface.add_child(_bulle)
				return
		return
	var id := _bulle_de_la_carte()
	if id.is_empty():
		return
	var texte := TextesPriseEnMain.conseil(id)
	if texte.is_empty():
		return
	_bulle = _bulle_conseil(id, texte)
	_interface.add_child(_bulle)


## Où poser la bulle de l'aubergiste : à droite, à gauche, au-dessus ou au-dessous du lieu,
## la première place qui ne cache ni un autre lieu, ni la quête, ni la barre du bas.
func _place_de_la_bulle(etiquette: Button) -> Vector2:
	var taille := Vector2(390, 168)
	var vue := _taille_de_la_vue()
	var lieu := Rect2(etiquette.position, etiquette.custom_minimum_size)
	var permis := Rect2(8, 84, vue.x - 16, vue.y - 84 - 124)
	var pris: Array[Rect2] = [Rect2(24, 92, 372, 190)]
	for id: String in _etiquettes_ville:
		var b: Button = _etiquettes_ville[id]["bouton"]
		pris.append(Rect2(b.position, b.custom_minimum_size))
	var places: Array[Vector2] = []
	for y: float in [-10.0, lieu.size.y - taille.y + 10.0, -taille.y]:
		places.append(lieu.position + Vector2(lieu.size.x + 36, y))
		places.append(lieu.position + Vector2(-taille.x - 20, y))
	for x: float in [0.0, lieu.size.x - taille.x, -taille.x + 40.0]:
		places.append(lieu.position + Vector2(x, lieu.size.y + 16))
		places.append(lieu.position + Vector2(x, -taille.y - 3))
	for place in places:
		var r := Rect2(place, taille)
		if permis.encloses(r) and not pris.any(func(autre: Rect2) -> bool: return autre.intersects(r)):
			return place
	return places[0].clamp(permis.position, permis.end - taille)


func _bulle_de_la_carte() -> String:
	var partie := modele.partie
	var candidates: Array[String] = []
	if partie.quetes.any(func(q: Dictionary) -> bool: return str(q["statut"]) == "objectif_rempli"):
		candidates.append("retour")
	if partie.groupe.any(func(p: Personnage) -> bool: return not p.mort and p.pv < p.pv_max):
		candidates.append("repos")
	if not partie.en_ville() and not modele.lieu_ici().is_empty():
		candidates.append("entrer")
	if partie.position == _depart:
		candidates.append("marcher")
	for id in candidates:
		if ReglagesJoueur.a_lire(id):
			return id
	return ""


func _bulle_aubergiste(titre: String, texte: String, humeur: String = "moqueur") -> Control:
	var feuille := ThemeJeu.boite()
	feuille.custom_minimum_size.x = 390
	feuille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := ThemeJeu.ligne(8)
	var c := ThemeJeu.colonne(4)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(ThemeJeu.titre(titre, 26, ThemeJeu.TEXTE))
	c.add_child(ThemeJeu.paragraphe(texte, 22, ThemeJeu.TEXTE))
	(c.get_child(1) as Label).add_theme_font_override("font", ThemeJeu.police_manuscrite())
	l.add_child(c)
	var buste := TextureRect.new()
	buste.texture = ThemeJeu.texture_aubergiste(humeur)
	buste.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	buste.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	buste.custom_minimum_size = Vector2(96, 96)
	buste.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	l.add_child(buste)
	feuille.add_child(l)
	return feuille


func _bulle_conseil(id: String, texte: String) -> Control:
	var feuille := ThemeJeu.boite()
	feuille.anchor_left = 0.5
	feuille.anchor_right = 0.5
	feuille.anchor_top = 1.0
	feuille.anchor_bottom = 1.0
	feuille.offset_left = -300
	feuille.offset_right = 300
	feuille.offset_top = -290
	feuille.offset_bottom = -140
	var c := ThemeJeu.colonne(6)
	var p := ThemeJeu.paragraphe(texte, 22, ThemeJeu.TEXTE)
	p.add_theme_font_override("font", ThemeJeu.police_manuscrite())
	c.add_child(p)
	var compris := ThemeJeu.bouton("Compris", 18)
	compris.size_flags_horizontal = Control.SIZE_SHRINK_END
	compris.pressed.connect(func() -> void:
		ReglagesJoueur.marquer_lu(id)
		_rafraichir_bulle())
	c.add_child(compris)
	feuille.add_child(c)
	return feuille


# --- Actions -------------------------------------------------------------------------------

func _jouer_action(action: Dictionary) -> void:
	if action.has("ordre"):
		if action["ordre"] is OrdreSeReposer:
			ReglagesJoueur.marquer_lu("repos")
		modele.donner(action["ordre"])
	elif str(action["ecran"]) == "attaquer":
		_ouvrir_dialogue({"genre": "attaquer"})
	else:
		_ouvrir(str(action["ecran"]))


## Finir la journée ; s'il reste des actions, on demande d'abord (paramètre du joueur).
func _finir_la_journee() -> void:
	if modele.partie.horloge.actions_restantes() > 0 and bool(ReglagesJoueur.valeur("confirmer_fin_journee")):
		_ouvrir_dialogue({"genre": "finir"})
	else:
		_jouer_action(modele.action_finir_journee())


func _choisir_onglet(nom: String) -> void:
	match nom:
		"ville":
			_fermer_dialogue()
			if modele.partie.en_ville():
				_vue = "ville"
				_rafraichir()
			elif not modele.lieu_ici().is_empty():
				_ouvrir_dialogue({"genre": "lieu_du_monde"})
		"carte":
			_fermer_dialogue()
			_vue = "carte"
			_rafraichir()
		"groupe", "journal":
			if _dialogue_ouvert.get("genre", "") == nom:
				_fermer_dialogue()
			else:
				_ouvrir_dialogue({"genre": nom})
		"sac":
			_fermer_dialogue()
			_ouvrir("inventaire")


func _ouvrir_lieu_de_la_ville(id: String) -> void:
	if id == "route":
		_vue = "carte"
		_rafraichir()
		_centrer()
		return
	_ouvrir_dialogue({"genre": "lieu", "lieu": id})


## Centre la carte sur une case (bouton « Montrer sur la carte »).
func _montrer(c: Vector2i) -> void:
	_fermer_dialogue(false)
	_vue = "carte"
	_camera_suit = false
	_rafraichir()
	_camera.centrer_sur(GrilleHex.case_vers_pixel(GrilleHex.axial_vers_case(c)))


# --- Dialogues ------------------------------------------------------------------------------

## Ouvre (ou refait) le dialogue : un lieu de la ville, un lieu du monde, le groupe, le
## journal, l'attaque ou la succession. Une feuille de papier au centre, sur un voile.
func _ouvrir_dialogue(quoi: Dictionary) -> void:
	_fermer_dialogue(false)
	_dialogue_ouvert = quoi
	var genre := str(quoi.get("genre", ""))
	var titre := ""
	var icone := ""
	var sections: Array[Dictionary] = []
	var par_id := {}
	for s: Dictionary in modele.sections():
		par_id[str(s.get("id", ""))] = s
	match genre:
		"lieu":
			for lieu: Dictionary in LIEUX_DE_LA_VILLE:
				if lieu["id"] == quoi.get("lieu", ""):
					titre = str(lieu["nom"])
					icone = str(lieu["icone"])
					for id: String in lieu.get("sections", []):
						if par_id.has(id):
							sections.append(par_id[id])
		"lieu_du_monde":
			titre = str(modele.lieu_ici().get("nom", "Lieu"))
			icone = "lieu_village"
			for id in ["lieu", "quetes"]:
				if par_id.has(id):
					sections.append(par_id[id])
		"attaquer":
			titre = "Des monstres ici"
			icone = "action_combat"
			sections.append(modele.section_attaquer())
		"chef":
			titre = "Qui prend la tête ?"
			icone = "onglet_groupe"
			if par_id.has("chef"):
				sections.append(par_id["chef"])
		"heritage":
			titre = "Héritage"
			icone = "onglet_groupe"
			if par_id.has("heritage"):
				sections.append(par_id["heritage"])
		"groupe":
			titre = "Ton groupe"
			icone = "onglet_groupe"
		"journal":
			titre = "Journal"
			icone = "onglet_journal"
		"finir":
			titre = "Finir la journée ?"
			icone = "action_finir_journee"
		"nouvelle":
			titre = str(quoi["nouvelle"]["titre"])
			icone = str(quoi["nouvelle"]["icone"])
	var voile := ColorRect.new()
	voile.color = ThemeJeu.VOILE
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and not genre in ["chef", "heritage"]:
			_fermer_dialogue())
	var feuille := ThemeJeu.boite()
	feuille.position = Vector2(200, 150)
	feuille.custom_minimum_size = Vector2(1200, 0)
	voile.add_child(feuille)
	var col := ThemeJeu.colonne(10)
	feuille.add_child(col)
	var tete := ThemeJeu.ligne(14)
	if not icone.is_empty():
		tete.add_child(ThemeJeu.jeton_icone(icone, 60))
	var t := ThemeJeu.titre(titre, 38, ThemeJeu.TITRE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tete.add_child(t)
	if not genre in ["chef", "heritage"]:
		var fermer := ThemeJeu.bouton("Fermer", 18)
		fermer.custom_minimum_size.x = 110
		fermer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fermer.pressed.connect(_fermer_dialogue)
		tete.add_child(fermer)
	col.add_child(tete)
	var defilement := ScrollContainer.new()
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defilement.custom_minimum_size.y = 420
	var corps := ThemeJeu.colonne(8)
	corps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defilement.add_child(corps)
	col.add_child(defilement)
	match genre:
		"groupe":
			_contenu_groupe(corps)
		"journal":
			_contenu_journal(corps, defilement)
		"finir":
			defilement.custom_minimum_size.y = 170
			_contenu_finir(corps)
		"nouvelle":
			feuille.position = Vector2(400, 220)
			feuille.custom_minimum_size.x = 800
			defilement.custom_minimum_size.y = 270
			_contenu_nouvelle(corps, quoi["nouvelle"])
		_:
			var rien := true
			for s in sections:
				if (s["actions"] as Array).is_empty():
					continue
				rien = false
				corps.add_child(ThemeJeu.titre(_titre_de_section(s), 26, ThemeJeu.TITRE))
				for action: Dictionary in s["actions"]:
					corps.add_child(_ligne_d_action(action))
			if rien:
				corps.add_child(ThemeJeu.paragraphe("Rien à faire ici pour l'instant.", 19, ThemeJeu.TEXTE_DOUX))
	_dialogue = voile
	_camera.defile_au_bord = false
	_interface.add_child(voile)
	if _bulle:
		_bulle.queue_free()
		_bulle = null
	_rafraichir_onglets()
	if genre == "groupe":
		_proposer_la_visite()


func _contenu_finir(corps: VBoxContainer) -> void:
	var n := modele.partie.horloge.actions_restantes()
	corps.add_child(ThemeJeu.paragraphe("Il te reste %s aujourd'hui. Si tu finis maintenant, le groupe s'en sert pour se reposer." \
		% ("1 action" if n == 1 else "%d actions" % n), 21, ThemeJeu.TEXTE))
	var l := ThemeJeu.ligne(14)
	var oui := ThemeJeu.bouton_principal("Finir la journée", 24)
	oui.custom_minimum_size.x = 260
	oui.pressed.connect(func() -> void:
		_fermer_dialogue(false)
		_jouer_action(modele.action_finir_journee()))
	l.add_child(oui)
	var non := ThemeJeu.bouton("Continuer la journée", 20)
	non.pressed.connect(_fermer_dialogue)
	l.add_child(non)
	var jamais := ThemeJeu.bouton("Finir, et ne plus demander", 20)
	jamais.pressed.connect(func() -> void:
		ReglagesJoueur.regler("confirmer_fin_journee", false)
		_fermer_dialogue(false)
		_jouer_action(modele.action_finir_journee()))
	l.add_child(jamais)
	corps.add_child(l)


## Une nouvelle importante, dite par l'aubergiste : ce qui s'est passé et ce qu'il reste à faire.
func _contenu_nouvelle(corps: VBoxContainer, nouvelle: Dictionary) -> void:
	var l := ThemeJeu.ligne(16)
	var c := ThemeJeu.colonne(10)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for texte: String in nouvelle["textes"]:
		c.add_child(ThemeJeu.paragraphe(texte, 22, ThemeJeu.TEXTE))
	l.add_child(c)
	var buste := TextureRect.new()
	buste.texture = ThemeJeu.texture_aubergiste(str(nouvelle.get("humeur", "accueillant")))
	buste.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	buste.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	buste.custom_minimum_size = Vector2(150, 150)
	buste.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	l.add_child(buste)
	corps.add_child(l)
	var boutons := ThemeJeu.ligne(14)
	var compris := ThemeJeu.bouton_principal("Compris", 24)
	compris.custom_minimum_size.x = 200
	compris.pressed.connect(_fermer_dialogue)
	boutons.add_child(compris)
	if nouvelle.get("cible") != null:
		var montrer := ThemeJeu.bouton("Montrer sur la carte", 20)
		montrer.pressed.connect(_montrer.bind(nouvelle["cible"]))
		boutons.add_child(montrer)
	corps.add_child(boutons)


func _titre_de_section(s: Dictionary) -> String:
	match str(s.get("id", "")):
		"marchand": return str(s["titre"]).replace("Marchand", "Acheter")
		"auberge": return "Recruter"
	return str(s["titre"])


## Une action du dialogue : un bouton en bois, et la raison quand elle est impossible.
func _ligne_d_action(action: Dictionary) -> Control:
	var l := ThemeJeu.ligne(14)
	var b := ThemeJeu.bouton(str(action["texte"]), 19)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var raison := str(action["raison"])
	b.disabled = not raison.is_empty()
	b.tooltip_text = raison
	b.pressed.connect(_jouer_action.bind(action))
	l.add_child(b)
	if not raison.is_empty():
		var r := ThemeJeu.paragraphe(raison, 17, ThemeJeu.MAL)
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.custom_minimum_size.x = 380
		r.size_flags_horizontal = Control.SIZE_FILL
		l.add_child(r)
	return l


func _contenu_groupe(corps: VBoxContainer) -> void:
	var aide := ThemeJeu.bouton("Que veulent dire ces chiffres ?", 18)
	aide.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	aide.pressed.connect(func() -> void: _ouvrir_parametres("aide", "Les chiffres du héros"))
	corps.add_child(aide)
	_bouton_explications = aide
	for i in modele.partie.groupe.size():
		var fiche := _fiche_du_heros(modele.partie.groupe[i])
		corps.add_child(fiche["fiche"])
		if i == 0:
			_zone_caracteristiques = fiche["caracteristiques"]
			_zone_chiffres = fiche["chiffres"]
	for s: Dictionary in modele.sections():
		if str(s.get("id", "")) != "journee":
			continue
		for action: Dictionary in s["actions"]:
			if str(action.get("ecran", "")) == "dons":
				corps.add_child(_ligne_d_action(action))


const NOMS_CARACTERISTIQUES := {"force": "Force", "dexterite": "Dextérité", "constitution": "Constitution",
	"intelligence": "Intelligence", "sagesse": "Sagesse", "charisme": "Charisme"}


## La fiche d'un héros : portrait, nom, ses chiffres et ses six caractéristiques, chacun
## expliqué au survol. Rend {fiche, chiffres, caracteristiques}.
func _fiche_du_heros(p: Personnage) -> Dictionary:
	var partie := modele.partie
	var l := ThemeJeu.ligne(16)
	var portrait := ThemeJeu.medaillon(ImagesCombat.portrait_de(p), 96, ThemeJeu.MAL if p.mort or p.pv <= 0 else ThemeJeu.CHOISI)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_child(portrait)
	var c := ThemeJeu.colonne(8)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(c)
	var classe := modele.catalogue.fiche(p.classe).nom if modele.catalogue.a(p.classe) else ""
	var etat := ", mort" if p.mort else ", à terre" if p.pv <= 0 else ""
	c.add_child(ThemeJeu.manuscrit("%s, %s%s" % [p.nom, classe, etat], 28, ThemeJeu.TEXTE))
	var combattant := Combattant.depuis_personnage(p, partie.catalogue, partie.reglages)
	var chiffres := ThemeJeu.ligne(10)
	chiffres.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chiffres.add_child(_chiffre_du_heros("PV", "%d / %d" % [p.pv, p.pv_max], "res_vie"))
	chiffres.add_child(_chiffre_du_heros("Défense", str(combattant.ca()), "res_defense"))
	var reserve := Mana.reserve(p, partie.catalogue, partie.reglages)
	if reserve > 0:
		chiffres.add_child(_chiffre_du_heros("Mana", "%d / %d" % [Mana.disponible(p, partie.catalogue, partie.reglages), reserve], "combat_sort"))
	chiffres.add_child(_chiffre_du_heros("Niveau", str(p.niveau), ""))
	var suivant := Progression.xp_pour_niveau(p.niveau + 1)
	chiffres.add_child(_chiffre_du_heros("XP", "%d / %d" % [p.xp, suivant] if suivant > p.xp else str(p.xp), ""))
	if p.epuisement > 0:
		chiffres.add_child(_chiffre_du_heros("Épuisement", str(p.epuisement), ""))
	c.add_child(chiffres)
	var caracs := ThemeJeu.ligne(10)
	caracs.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for id: String in Personnage.CARACTERISTIQUES:
		caracs.add_child(_chiffre_du_heros(NOMS_CARACTERISTIQUES[id],
			"%d (%+d)" % [int(p.caracteristiques[id]), p.modificateur(id)], "carac_" + id))
	c.add_child(caracs)
	return {"fiche": l, "chiffres": chiffres, "caracteristiques": caracs}


func _chiffre_du_heros(mot: String, valeur: String, icone: String) -> Control:
	var boite := PanelContainer.new()
	boite.custom_minimum_size.x = 150
	boite.add_theme_stylebox_override("panel", ThemeJeu.cadre(Color(ThemeJeu.TEXTE_DOUX, 0.12), Color.TRANSPARENT, 8, 0, 6.0))
	TextesPriseEnMain.expliquer(boite, mot)
	var l := ThemeJeu.ligne(8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := ThemeJeu.icone(icone, 26, ThemeJeu.TITRE) if not icone.is_empty() else null
	if ic:
		l.add_child(ic)
	var c := ThemeJeu.colonne(-4)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(ThemeJeu.chiffre(valeur, 21, ThemeJeu.TEXTE))
	c.add_child(ThemeJeu.texte(mot, 16, ThemeJeu.TEXTE_DOUX))
	l.add_child(c)
	boite.add_child(l)
	return boite


func _contenu_journal(corps: VBoxContainer, defilement: ScrollContainer) -> void:
	if ModeleHistoire.active(modele.partie):
		var intrigue := ThemeJeu.bouton("L'intrigue : ce qu'on sait de la horde", 19)
		intrigue.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		intrigue.pressed.connect(_ouvrir.bind("histoire_intrigue"))
		corps.add_child(intrigue)
	if modele.journal.is_empty():
		corps.add_child(ThemeJeu.paragraphe("Rien encore : ton histoire commence.", 19, ThemeJeu.TEXTE_DOUX))
	for ligne in modele.journal:
		corps.add_child(ThemeJeu.paragraphe(ligne, 19, ThemeJeu.TEXTE))
	# Les dernières lignes en bas, visibles d'abord.
	defilement.ready.connect(func() -> void:
		await get_tree().process_frame
		defilement.scroll_vertical = int(defilement.get_v_scroll_bar().max_value))


func _fermer_dialogue(rafraichir: bool = true) -> void:
	if _dialogue:
		_dialogue.queue_free()
		_dialogue = null
	_camera.defile_au_bord = _visite == null
	var ferme := _dialogue_ouvert
	_dialogue_ouvert = {}
	if rafraichir and str(ferme.get("genre", "")) == "nouvelle":
		# La suite de ce qui attendait : le dialogue d'avant, une autre nouvelle, la succession…
		_dialogue_ouvert = ferme.get("avant", {})
		_rafraichir()
	elif rafraichir and not ferme.is_empty():
		_rafraichir_onglets()
		_rafraichir_bulle()


# --- Carte -----------------------------------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	var touche := event as InputEventKey
	if modele == null or not touche.pressed or touche.echo:
		return
	if touche.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _ecran_ouvert != null:
			if _echap_ferme:
				_fermer()
		elif not _dialogue_ouvert.is_empty():
			if not str(_dialogue_ouvert.get("genre", "")) in ["chef", "heritage"]:
				_fermer_dialogue()
		else:
			_ouvrir("pause")
		return
	var action := ReglagesJoueur.action_de(touche)
	if action.is_empty() or _ecran_ouvert != null or str(_dialogue_ouvert.get("genre", "")) in ["chef", "heritage"]:
		return
	if action == "recentrer" and _vue == "carte":
		_centrer()
	elif _onglets.has(action) and not (_onglets[action] as Button).disabled:
		_choisir_onglet(action)


func _unhandled_input(event: InputEvent) -> void:
	if _ecran_ouvert != null or modele == null or _vue != "carte" or _dialogue != null:
		return
	if event is InputEventMouseMotion:
		_survoler(_case_sous_la_souris(), (event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton:
		var bouton := event as InputEventMouseButton
		if bouton.button_index != MOUSE_BUTTON_LEFT:
			return
		# On marche au relâchement : un clic glissé déplace la carte (CameraCarte) et rien d'autre.
		if bouton.pressed:
			_appui_sur_la_carte = true
		elif _appui_sur_la_carte:
			_appui_sur_la_carte = false
			var cible := _case_sous_la_souris()
			if not _camera.a_glisse and modele.partie.monde().contient(cible):
				_marcher_vers(cible)


## Le groupe part vers cette case et continue tout seul, action après action. Un clic ailleurs
## change la route ; un clic sur le groupe l'arrête.
func _marcher_vers(cible: Vector2i) -> void:
	_destination = cible if cible != modele.partie.position else null
	_route_en_pause = false
	_camera_suit = true
	if _pion.est_en_marche():
		_montrer_la_route()
		return
	if _destination != null:
		_avancer_d_une_action(cible)


## Appelé quand le personnage a fini les pas d'une action : la suivante, si rien n'arrête le groupe.
func _continuer_la_route() -> void:
	var partie := modele.partie
	if _destination == partie.position:
		_destination = null
	if _destination == null or _route_en_pause or _ecran_ouvert != null or _dialogue != null or _visite != null or _vue != "carte" \
			or partie.horloge.actions_restantes() < 1 or partie.rencontre_en_attente >= 0 or partie.est_terminee():
		_montrer_la_route()
		return
	_avancer_d_une_action(_destination)


func _avancer_d_une_action(cible: Vector2i) -> void:
	var vus := {}
	for g in modele.groupes_visibles():
		vus[int(g["id"])] = true
	var actions := modele.partie.horloge.actions_restantes()
	_faire_marcher(cible)
	if not modele.message.is_empty():
		# Refusé : on n'insiste pas. Faute d'action, la route reste prête pour demain.
		if actions > 0:
			_destination = null
		_montrer_la_route()
		return
	for g in modele.groupes_visibles():
		if not vus.has(int(g["id"])):
			_route_en_pause = true
			modele.message = "Des monstres en vue : le groupe s'arrête."
			_texte_message.text = modele.message
			_message.visible = true
			break
	if not _pion.est_en_marche() and is_inside_tree():
		get_tree().create_timer(0.35).timeout.connect(_continuer_la_route)
	_montrer_la_route()


## Le trajet prévu sur la carte et le bouton pour le reprendre.
func _montrer_la_route() -> void:
	if _destination == modele.partie.position:
		_destination = null
	var trajet := modele.trajet_vers(_destination) if _destination != null else {}
	_tracer(trajet)
	_boutons_de_vue.visible = _vue == "carte"
	_bouton_route.visible = _vue == "carte" and not trajet.is_empty()
	if _bouton_route.visible:
		var n := int(trajet["actions"])
		_bouton_route.text = "Continuer la route (%s)" % ("1 action" if n == 1 else "%d actions" % n)
		_bouton_route.disabled = modele.partie.horloge.actions_restantes() < 1 or _pion.est_en_marche()
		_bouton_route.tooltip_text = "Plus d'action aujourd'hui : finis la journée, la route reprend demain." \
			if modele.partie.horloge.actions_restantes() < 1 else "Clique sur ton groupe pour oublier cette route."


func _tracer(trajet: Dictionary) -> void:
	var cases: Array[Vector2i] = []
	for pas: Vector2i in trajet.get("chemin", []):
		cases.append(GrilleHex.axial_vers_case(pas))
	_surbrillance.chemin = cases
	_surbrillance.depart_du_chemin = GrilleHex.axial_vers_case(modele.partie.position)
	var n := int(trajet.get("actions", 1))
	_surbrillance.texte_arrivee = "1 action" if n == 1 else "%d actions" % n
	_surbrillance.queue_redraw()


## Marche, puis montre le personnage 3D parcourir les cases vraiment franchies.
func _faire_marcher(cible: Vector2i) -> void:
	var chemin := OrdreMarcher.chemin_vers(modele.partie, cible) if cible != modele.partie.position else []
	var depart := _pion.position
	modele.marcher_vers(cible)
	var franchies: Array[Vector2i] = []
	for c: Vector2i in chemin:
		franchies.append(GrilleHex.axial_vers_case(c))
		if c == modele.partie.position:
			if _ecran_ouvert == null and _vue == "carte":
				_pion.montrer_la_marche(depart, franchies)
				if _camera_suit:
					_camera.centrer_sur(_pion.position)
			return


## Centre la carte sur le groupe.
func _centrer() -> void:
	_camera_suit = true
	_camera.centrer_sur(_pion.position)


func _case_sous_la_souris() -> Vector2i:
	return GrilleHex.case_vers_axial(GrilleHex.pixel_vers_case(_carte.get_global_mouse_position()))


## La souris passe sur une case : le chemin s'allume et l'info de la case la suit.
func _survoler(c: Vector2i, souris: Vector2 = Vector2.ZERO) -> void:
	var offset := GrilleHex.axial_vers_case(c)
	if offset != _surbrillance.case_survolee or not _info.visible:
		# Seulement quand la souris change de case : la description parcourt les groupes.
		_remplir_info(modele.infos_case(c))
		_surbrillance.case_survolee = offset if modele.partie.monde().contient(c) else Vector2i(-1, -1)
		var visible_ici := modele.partie.monde().contient(c) and c != modele.partie.position and not _atteignables.is_empty()
		_tracer(modele.trajet_vers(c) if visible_ici else {})
	if _info.visible:
		var taille := _info.get_combined_minimum_size()
		var ecran := _info.get_viewport_rect().size
		var p := souris + Vector2(28, 28)
		if p.x + taille.x > ecran.x - 12:
			p.x = souris.x - taille.x - 20
		if p.y + taille.y > ecran.y - 130:
			p.y = souris.y - taille.y - 20
		_info.position = p


func _remplir_info(infos: Dictionary) -> void:
	for enfant in _info.get_children():
		enfant.queue_free()
	_info.visible = not infos.is_empty()
	if infos.is_empty():
		return
	var c := ThemeJeu.colonne(4)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(ThemeJeu.titre(str(infos["titre"]), 26, ThemeJeu.BIEN))
	if not str(infos.get("note", "")).is_empty():
		var note := ThemeJeu.paragraphe(str(infos["note"]), 18, ThemeJeu.TEXTE)
		note.custom_minimum_size.x = 300
		c.add_child(note)
	for ligne: Array in infos.get("lignes", []):
		var l := ThemeJeu.ligne(12)
		var cle := ThemeJeu.texte(str(ligne[0]), 18, ThemeJeu.TEXTE)
		cle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(cle)
		var valeur := ThemeJeu.texte(str(ligne[1]), 18, ThemeJeu.MAL if ligne[2] else ThemeJeu.TEXTE, true)
		valeur.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		valeur.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		valeur.custom_minimum_size.x = 160
		l.add_child(valeur)
		c.add_child(l)
	_info.add_child(c)
	_info.reset_size()


# --- Écrans par-dessus -----------------------------------------------------------------

func _ouvrir(nom: String) -> void:
	_fermer_dialogue(false)
	match nom:
		"combat":
			var ordre := modele.combat_a_jouer()
			if ordre:
				_ouvrir_combat(ordre)
		"combat_ici":
			var ordre := modele.combat_possible_ici()
			if ordre:
				_ouvrir_combat(ordre)
		"inventaire":
			var e := EcranInventaire.new()
			_poser(e)
			_echap_ferme = true
			e.ouvrir(modele.partie)
			e.ferme.connect(_fermer)
		"repos_long":
			var e := EcranReposLong.new()
			_poser(e, true)
			_echap_ferme = true
			e.ouvrir(modele.partie)
			e.repos_termine.connect(_fermer)
			ReglagesJoueur.marquer_lu("repos")
		"dons":
			var e := EcranDons.new()
			_poser(e)
			_echap_ferme = true
			e.ouvrir(modele.partie)
			e.ferme.connect(_fermer)
		"pause":
			var e := MenuPause.new()
			_poser(e, false, false)
			e.ferme.connect(_fermer)
			e.parametres.connect(_ouvrir_parametres)
			e.menu_principal.connect(func() -> void: retour_au_menu.emit())
		"bilan":
			_poser(_ecran_bilan())
		"histoire_intrigue":
			_ouvrir_histoire({"genre": "intrigue"})
		"histoire_parler":
			_ouvrir_histoire(ModeleHistoire.a_parler(modele.partie))
		"histoire_choix":
			var choix := ModeleHistoire.choix(modele.partie)
			if not choix.is_empty():
				_ouvrir_histoire({"genre": "evenement", "id": choix[0]["id"]})


## Les paramètres, les touches ou une page du livret, par-dessus la partie.
func _ouvrir_parametres(onglet: String, page: String = "") -> void:
	_fermer_dialogue(false)
	var e := EcranParametres.new()
	_poser(e)
	e.ouvrir(onglet, page)
	e.ferme.connect(_fermer)


## Un écran de l'histoire (EcranHistoire) au-dessus de la partie.
func _ouvrir_histoire(quoi: Dictionary) -> void:
	if quoi.is_empty() or _ecran_ouvert != null:
		return
	_fermer_dialogue(false)
	var e := EcranHistoire.new()
	_poser(e, false, false)
	e.ouvrir(modele, quoi)
	e.ferme.connect(_fermer)
	e.montrer.connect(func(c: Vector2i) -> void:
		_fermer()
		_montrer(c))


func _ouvrir_combat(ordre: OrdreCombattre) -> void:
	_fermer_dialogue(false)
	var e := EcranCombat.new()
	_poser(e)
	var raison := e.ouvrir(modele.partie, ordre)
	if not raison.is_empty():
		_fermer()
		modele.message = raison
		_rafraichir()
		return
	e.combat_termine.connect(func(o: OrdreCombattre) -> void:
		_fermer_sans_rafraichir()
		modele.combat_termine(o))


func _poser(ecran: Control, avec_annuler: bool = false, couvrant: bool = true) -> void:
	_fermer_sans_rafraichir()
	if _visite:
		# Interrompue par un écran : elle n'est pas lue, elle reviendra.
		_visite.queue_free()
		_visite = null
	if _bulle:
		_bulle.queue_free()
		_bulle = null
	_info.visible = false
	var fond := Control.new()
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_calque_ecrans.add_child(fond)
	ecran.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.add_child(ecran)
	if avec_annuler:
		var annuler := ThemeJeu.bouton("Annuler")
		annuler.anchor_left = 1.0
		annuler.anchor_right = 1.0
		annuler.offset_left = -130
		annuler.offset_top = 10
		annuler.offset_right = -12
		annuler.pressed.connect(_fermer)
		fond.add_child(annuler)
	_ecran_ouvert = fond
	_echap_ferme = false
	_ecran_couvrant = couvrant
	_en_combat = ecran is EcranCombat
	_cacher_ce_qui_est_couvert()


func _fermer_sans_rafraichir() -> void:
	if _ecran_ouvert:
		_ecran_ouvert.queue_free()
		_ecran_ouvert = null
		_en_combat = false
		_cacher_ce_qui_est_couvert()


func _fermer() -> void:
	_fermer_sans_rafraichir()
	_rafraichir()


## Le bilan de fin : une feuille au centre de la table.
func _ecran_bilan() -> Control:
	var bilan := BilanDeFin.ecran(modele.partie)
	var fond := Control.new()
	fond.add_child(ThemeJeu.fond())
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.add_child(centre)
	var feuille := ThemeJeu.boite()
	feuille.custom_minimum_size.x = 1000
	centre.add_child(feuille)
	var colonne := ThemeJeu.colonne(12)
	feuille.add_child(colonne)
	colonne.add_child(ThemeJeu.titre(str(bilan.get("titre", "Fin de la partie")), 44, ThemeJeu.TITRE))
	var lignes: Array[String] = [str(bilan.get("annonce", "La partie est finie.")), str(bilan.get("ville", ""))]
	lignes.append_array(bilan.get("resume", []))
	lignes.append(str(bilan.get("epitaphe", "")))
	for l in lignes:
		if not l.is_empty():
			colonne.add_child(ThemeJeu.paragraphe(l, 20, ThemeJeu.TEXTE))
	var menu := ThemeJeu.bouton_principal("Retour au menu")
	menu.size_flags_horizontal = Control.SIZE_SHRINK_END
	menu.pressed.connect(func() -> void: retour_au_menu.emit())
	colonne.add_child(menu)
	return fond
