class_name EcranPartie
extends Node
## L'écran de partie (B1) : la carte du monde, le groupe, ce qu'on peut faire là où il
## est, et le journal. Il affiche ModelePartie et lui transmet les clics ; les écrans de
## combat, d'inventaire, de repos long, de dons et le bilan s'ouvrent par-dessus.
##
## Souris : clic gauche sur une case pour y marcher (une action ; recliquer pour
## continuer), clic droit glissé ou flèches pour bouger la carte, molette pour zoomer.
## Construit en code, sans thème : l'habillage viendra plus tard.

signal retour_au_menu

var modele: ModelePartie

var _carte: Carte
var _calque: CalquePartie
var _surbrillance: Surbrillance
var _pion: Heros
var _camera: CameraCarte
var _etat: Label
var _lieu: Label
var _groupe: Label
var _quetes: Label
var _actions: VBoxContainer
var _message: Label
var _survol: Label
var _journal: RichTextLabel
var _calque_ecrans: CanvasLayer
## L'écran ouvert par-dessus (combat, inventaire…), ou null.
var _ecran_ouvert: Control
## Les cases atteignables de la prochaine action (coordonnées axiales).
var _atteignables: Dictionary = {}


func ouvrir(modele_de_partie: ModelePartie) -> void:
	modele = modele_de_partie
	if _carte == null:
		_construire()
	modele.modifie.connect(_rafraichir)
	_carte.afficher_monde(modele.partie.monde(), modele.catalogue)
	_calque.modele = modele
	_calque.peinte = _carte.peinte
	_camera.definir_limites(_carte.limites_en_pixels())
	_pion.nom_affiche = modele.partie.heros_principal().nom if modele.partie.heros_principal() else "Groupe"
	_rafraichir()
	_centrer()


func _construire() -> void:
	var monde := Node2D.new()
	add_child(monde)
	_carte = Carte.new()
	monde.add_child(_carte)
	_calque = CalquePartie.new()
	monde.add_child(_calque)
	_surbrillance = Surbrillance.new()
	monde.add_child(_surbrillance)
	_pion = Heros.new()
	monde.add_child(_pion)
	_camera = CameraCarte.new()
	monde.add_child(_camera)
	_camera.make_current()
	_camera.zoom = Vector2(0.75, 0.75)

	var interface := CanvasLayer.new()
	add_child(interface)
	var haut := PanelContainer.new()
	haut.set_anchors_preset(Control.PRESET_TOP_WIDE)
	haut.add_theme_stylebox_override("panel", _fond())
	interface.add_child(haut)
	var ligne_haut := HBoxContainer.new()
	haut.add_child(ligne_haut)
	_etat = Label.new()
	_etat.add_theme_font_size_override("font_size", 16)
	_etat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne_haut.add_child(_etat)
	var menu := Button.new()
	menu.text = "Menu"
	menu.focus_mode = Control.FOCUS_NONE
	menu.pressed.connect(func() -> void: retour_au_menu.emit())
	ligne_haut.add_child(menu)

	var cote := PanelContainer.new()
	cote.anchor_left = 1.0
	cote.anchor_right = 1.0
	cote.anchor_top = 0.0
	cote.anchor_bottom = 1.0
	cote.offset_left = -420
	cote.offset_top = 44
	cote.offset_bottom = -150
	cote.add_theme_stylebox_override("panel", _fond())
	interface.add_child(cote)
	var defilement := ScrollContainer.new()
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cote.add_child(defilement)
	var colonne := VBoxContainer.new()
	colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne.add_theme_constant_override("separation", 6)
	defilement.add_child(colonne)
	_lieu = _label(colonne, 16)
	_groupe = _label(colonne, 14)
	_quetes = _label(colonne, 13)
	_message = _label(colonne, 14)
	_message.add_theme_color_override("font_color", Color(1, 0.6, 0.4))
	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override("separation", 4)
	colonne.add_child(_actions)

	var bas := PanelContainer.new()
	bas.anchor_left = 0.0
	bas.anchor_right = 1.0
	bas.anchor_top = 1.0
	bas.anchor_bottom = 1.0
	bas.offset_top = -144
	bas.add_theme_stylebox_override("panel", _fond())
	interface.add_child(bas)
	var lignes_bas := VBoxContainer.new()
	bas.add_child(lignes_bas)
	_survol = _label(lignes_bas, 13)
	_survol.autowrap_mode = TextServer.AUTOWRAP_OFF
	_journal = RichTextLabel.new()
	_journal.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_journal.scroll_following = true
	_journal.mouse_filter = Control.MOUSE_FILTER_PASS
	lignes_bas.add_child(_journal)

	_calque_ecrans = CanvasLayer.new()
	_calque_ecrans.layer = 2
	add_child(_calque_ecrans)


static func _fond() -> StyleBoxFlat:
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(0.08, 0.08, 0.12, 0.9)
	for c in ["left", "right", "top", "bottom"]:
		fond.set("content_margin_" + c, 8.0)
	return fond


func _label(parent: Node, taille: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", taille)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 380
	parent.add_child(l)
	return l


# --- Affichage -------------------------------------------------------------------------

func _rafraichir() -> void:
	var partie := modele.partie
	var chef := partie.heros_principal()
	_pion.portrait = ImagesCombat.portrait_de(chef) if chef else null
	_pion.dans_un_lieu = _calque.lieu_dessine(partie.position)
	_etat.text = modele.ligne_d_etat()
	_lieu.text = modele.lieu_ici_texte()
	_groupe.text = "\n".join(modele.lignes_du_groupe())
	var quetes := modele.lignes_des_quetes()
	_quetes.text = "Quêtes :\n" + "\n".join(quetes) if not quetes.is_empty() else ""
	_message.text = modele.message
	_message.visible = not modele.message.is_empty()
	for enfant in _actions.get_children():
		enfant.queue_free()
	for section: Dictionary in modele.sections():
		if (section["actions"] as Array).is_empty():
			continue
		var titre := Label.new()
		titre.text = str(section["titre"])
		titre.add_theme_font_size_override("font_size", 15)
		titre.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
		_actions.add_child(titre)
		for action: Dictionary in section["actions"]:
			var b := Button.new()
			b.text = str(action["texte"])
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.focus_mode = Control.FOCUS_NONE
			b.clip_text = true
			b.custom_minimum_size.x = 380
			if not str(action["raison"]).is_empty():
				b.disabled = true
				b.tooltip_text = str(action["raison"])
			b.pressed.connect(_jouer_action.bind(action))
			_actions.add_child(b)
	_journal.text = "\n".join(modele.journal)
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
	_surbrillance.chemin = []
	_surbrillance.queue_redraw()
	_survol.text = ""
	_calque.rafraichir()
	# Une rencontre s'ouvre d'elle-même sur le plan de combat.
	if _ecran_ouvert == null and modele.combat_a_jouer() != null:
		_ouvrir_combat(modele.combat_a_jouer())
	elif _ecran_ouvert == null and partie.est_terminee():
		_ouvrir("bilan")


func _jouer_action(action: Dictionary) -> void:
	if action.has("ordre"):
		modele.donner(action["ordre"])
	else:
		_ouvrir(str(action["ecran"]))


# --- Carte -----------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if _ecran_ouvert != null or modele == null:
		return
	if event is InputEventMouseMotion:
		_survoler(_case_sous_la_souris())
	elif event is InputEventMouseButton:
		var bouton := event as InputEventMouseButton
		if bouton.button_index == MOUSE_BUTTON_LEFT and bouton.pressed:
			var cible := _case_sous_la_souris()
			if modele.partie.monde().contient(cible):
				modele.marcher_vers(cible)


## Centre la carte sur le groupe, dans la partie de l'écran que les panneaux laissent libre.
func _centrer() -> void:
	_camera.centrer_sur(_pion.position + Vector2(210, 50) / _camera.zoom.x)


func _case_sous_la_souris() -> Vector2i:
	return GrilleHex.case_vers_axial(GrilleHex.pixel_vers_case(_carte.get_global_mouse_position()))


func _survoler(c: Vector2i) -> void:
	var offset := GrilleHex.axial_vers_case(c)
	if offset == _surbrillance.case_survolee and not _survol.text.is_empty():
		return
	# Seulement quand la souris change de case : la description parcourt les groupes.
	_survol.text = modele.description_case(c)
	_surbrillance.case_survolee = offset if modele.partie.monde().contient(c) else Vector2i(-1, -1)
	var chemin: Array[Vector2i] = []
	for pas in OrdreMarcher.chemin_dans(_atteignables, c):
		chemin.append(GrilleHex.axial_vers_case(pas))
	_surbrillance.chemin = chemin
	_surbrillance.queue_redraw()


# --- Écrans par-dessus -----------------------------------------------------------------

func _ouvrir(nom: String) -> void:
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
			e.ouvrir(modele.partie)
			e.ferme.connect(_fermer)
		"repos_long":
			var e := EcranReposLong.new()
			_poser(e, true)
			e.ouvrir(modele.partie)
			e.repos_termine.connect(_fermer)
		"dons":
			var e := EcranDons.new()
			_poser(e)
			e.ouvrir(modele.partie)
			e.ferme.connect(_fermer)
		"bilan":
			_poser(_ecran_bilan())


func _ouvrir_combat(ordre: OrdreCombattre) -> void:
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


func _poser(ecran: Control, avec_annuler: bool = false) -> void:
	_fermer_sans_rafraichir()
	var fond := Control.new()
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_calque_ecrans.add_child(fond)
	ecran.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.add_child(ecran)
	if avec_annuler:
		var annuler := Button.new()
		annuler.text = "Annuler"
		annuler.anchor_left = 1.0
		annuler.anchor_right = 1.0
		annuler.offset_left = -110
		annuler.offset_top = 8
		annuler.offset_right = -10
		annuler.pressed.connect(_fermer)
		fond.add_child(annuler)
	_ecran_ouvert = fond


func _fermer_sans_rafraichir() -> void:
	if _ecran_ouvert:
		_ecran_ouvert.queue_free()
		_ecran_ouvert = null


func _fermer() -> void:
	_fermer_sans_rafraichir()
	_rafraichir()


func _ecran_bilan() -> Control:
	var bilan := BilanDeFin.ecran(modele.partie)
	var panneau := PanelContainer.new()
	panneau.add_theme_stylebox_override("panel", _fond())
	var marges := MarginContainer.new()
	for c in ["left", "right", "top", "bottom"]:
		marges.add_theme_constant_override("margin_" + c, 48)
	panneau.add_child(marges)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 12)
	marges.add_child(colonne)
	var lignes: Array[String] = [str(bilan.get("annonce", "La partie est finie.")), str(bilan.get("ville", ""))]
	lignes.append_array(bilan.get("resume", []))
	lignes.append(str(bilan.get("epitaphe", "")))
	var titre := Label.new()
	titre.text = str(bilan.get("titre", "Fin de la partie"))
	titre.add_theme_font_size_override("font_size", 28)
	colonne.add_child(titre)
	for l in lignes:
		if not l.is_empty():
			var texte := Label.new()
			texte.text = l
			texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			colonne.add_child(texte)
	var menu := Button.new()
	menu.text = "Retour au menu"
	menu.pressed.connect(func() -> void: retour_au_menu.emit())
	colonne.add_child(menu)
	return panneau
