class_name EcranCombat
extends Control
## L'écran de combat, d'après la maquette du 22 déc. (style « la table de la taverne ») :
## le plan en plein écran ; en haut à gauche le tour et qui joue, en haut au centre l'ordre
## de passage, en haut à droite l'ordinateur et le journal ; en bas la barre du héros
## actif (portrait, vie, actions en jetons, « Finir le tour ») ; au-dessus à gauche ce que
## fait l'action choisie ; près de l'ennemi survolé, ses PV et la chance de le toucher.
##
## Il joue un aperçu (CombatJoue) sans toucher la partie, puis rend l'ordre « joué » par
## le signal combat_termine : c'est à l'appelant de le donner à Partie.executer().

signal combat_termine(ordre: OrdreCombattre)

const ISSUES := {"victoire": "Victoire", "defaite": "Défaite", "monstres_fuient": "Les monstres fuient",
	"heros_fuient": "Les héros fuient", "interrompu": "Combat interrompu"}
## Les actions communes : leur icône et ce qu'elles font, en une phrase (D&D 2024).
const ACTIONS_COMMUNES := {
	"capacites-se-cacher": ["combat_cacher", "Personne ne te voit plus : ta prochaine attaque a l'avantage."],
	"capacites-esquiver": ["combat_esquiver", "Jusqu'à ton prochain tour, les attaques contre toi ont le désavantage."],
	"capacites-foncer": ["combat_foncer", "Tu gagnes autant de déplacement en plus pour ce tour."],
	"capacites-se-desengager": ["combat_degager", "Tu t'éloignes sans attaque d'opportunité pour ce tour."],
	"capacites-aider": ["combat_aider", "Un allié aura l'avantage à sa prochaine attaque contre l'ennemi choisi."],
	"capacites-agripper": ["combat_agripper", "L'ennemi choisi ne peut plus bouger s'il rate sa sauvegarde."],
	"capacites-bousculer": ["combat_bousculer", "Tu repousses l'ennemi choisi d'une case, ou tu le fais tomber."],
	"capacites-conduit-divin": ["combat_capacite", "Un allié à 6 cases ou moins regagne des PV, ou un ennemi subit des dégâts radiants (la moitié s'il réussit sa sauvegarde de Constitution)."],
}
const ALLIES := Color("#4a7fb5")

var joue: CombatJoue
## Index de l'attaque choisie pour le héros actif (-1 : la meilleure qui porte).
var attaque_choisie: int = -1
## Une manœuvre visée choisie ({id, option}) : le prochain clic sur un ennemi la joue.
var manoeuvre_choisie: Dictionary = {}
## Le sort choisi (id) : le prochain clic sur une case le lance.
var sort_choisi: String = ""

var plan: PlanDeCombat
var _tour: Label
var _qui: Label
var _ordre: HBoxContainer
var _portrait: CenterContainer
var _nom: Label
var _vie: CenterContainer
var _pv: Label
var _details: Label
var _disponibles: Label
var _actions: HBoxContainer
var _description: PanelContainer
var _cible: PanelContainer
var _message: PanelContainer
var _texte_message: Label
var _journal: PanelContainer
var _texte_journal: RichTextLabel
var _visite: VisiteGuidee
var _parametres: EcranParametres
var _defilement_actions: Control
var _bouton_finir: Button
var _bouton_ia_tour: Button
var _bouton_ia_tout: Button
var _fin: VBoxContainer
var _voile_fin: Control
var _bilan: VBoxContainer
## Les dernières lignes du journal, toujours visibles, au rythme de ce qu'on voit.
var _recit: PanelContainer
var _texte_recit: Label
## Le bord rouge quand le héros actif est presque à terre.
var _alerte: Panel
## Le jeton d'action sous la souris : son explication, ou {}.
var _aide_survolee: Dictionary = {}
var _titre_fin: Label


## Ouvre l'écran sur un combat de la partie. Renvoie la raison si l'ordre est refusé.
func ouvrir(partie: Partie, ordre: OrdreCombattre) -> String:
	var raison := ordre.verifier(partie)
	if not raison.is_empty():
		return raison
	joue = CombatJoue.ouvrir(partie, ordre)
	if plan == null:
		_construire()
	plan.combat = joue.combat
	if not plan.scene.evenement_joue.is_connected(Sons.sur_evenement_de_combat):
		plan.scene.evenement_joue.connect(Sons.sur_evenement_de_combat)
	_rafraichir()
	_proposer_la_visite()
	return ""


## La visite guidée du premier combat, au tour d'un héros.
func _proposer_la_visite() -> void:
	if _visite != null or joue.combat.est_fini() or joue.heros_actif() == null:
		return
	_visite = VisiteGuidee.proposer(self, "combat", {
		"ordre": func() -> Rect2: return VisiteGuidee.zone_des(_ordre.get_children()),
		"heros": _zone_du_heros,
		"barre": func() -> Rect2: return VisiteGuidee.zone_des([_portrait, _nom, _details]),
		"actions": func() -> Rect2: return VisiteGuidee.zone_des([_disponibles, _defilement_actions]),
		"finir": func() -> Rect2: return VisiteGuidee.zone_des([_bouton_finir]),
		"ordinateur": func() -> Rect2: return VisiteGuidee.zone_des([_bouton_ia_tour, _bouton_ia_tout])})


## Le héros qui joue et les cases autour, sur le plan.
func _zone_du_heros() -> Rect2:
	var c := joue.heros_actif()
	if c == null:
		return Rect2()
	var cote := plan.taille_de_case() * 5.0
	return Rect2(plan.global_position + plan.centre_de(c.case) - Vector2(cote, cote) / 2.0, Vector2(cote, cote)) \
		.intersection(plan.get_global_rect())


## Le livret (page du combat) et les paramètres, par-dessus le combat.
func _ouvrir_l_aide(onglet: String = "aide") -> void:
	if _parametres:
		return
	_parametres = EcranParametres.new()
	_parametres.z_index = 30
	add_child(_parametres)
	_parametres.ouvrir(onglet, "Le combat")
	_parametres.ferme.connect(func() -> void:
		_parametres.queue_free()
		_parametres = null
		_proposer_la_visite())


## Échap annule le sort ou la manœuvre choisie, sinon ouvre les paramètres.
func _unhandled_key_input(event: InputEvent) -> void:
	var touche := event as InputEventKey
	if joue == null or not touche.pressed or touche.echo or touche.keycode != KEY_ESCAPE:
		return
	get_viewport().set_input_as_handled()
	if sort_choisi.is_empty() and manoeuvre_choisie.is_empty():
		_ouvrir_l_aide("parametres")
		return
	sort_choisi = ""
	manoeuvre_choisie = {}
	plan.zone_apercu = []
	_rafraichir()


func _ready() -> void:
	if plan == null:
		_construire()
	# Seulement lancé seul (scène d'essai, posé à la racine) : sinon l'écran attend ouvrir(),
	# et une partie d'essai coûterait une seconde à chaque ouverture.
	if joue == null and get_parent() == get_tree().root:
		# Lancé seul (scène d'essai) : un Guerrier contre 2 gobelins.
		var partie := Partie.lancer(Lancement.new(2024, {"nom": "Aldric", "espece": "especes-humain",
			"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), Catalogue.depuis_dossier())
		ouvrir(partie, OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 2}]))
		combat_termine.connect(func(o: OrdreCombattre) -> void: partie.executer(o))


## Le plan prend tout l'écran au-dessus de la barre du héros.
func _placer_le_plan() -> void:
	plan.size = Vector2(size.x, maxf(0.0, size.y - 160.0))


func _construire() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ThemeJeu.fond())
	plan = PlanDeCombat.new()
	# Le plan prend tout l'écran au-dessus de la barre (taille posée à chaque redimension :
	# pas d'ancres, pour qu'on puisse aussi lui donner une taille à la main).
	resized.connect(_placer_le_plan)
	plan.mouse_filter = Control.MOUSE_FILTER_STOP
	plan.case_cliquee.connect(_cliquer)
	plan.case_survolee.connect(_survoler)
	plan.animations_finies.connect(_rafraichir_fin)
	plan.scene.acteur_change.connect(_annoncer_l_acteur)
	plan.scene.evenement_joue.connect(func(_e: Dictionary) -> void: _rafraichir_recit())
	add_child(plan)
	# L'écran a souvent déjà sa taille à ce moment : « resized » ne viendra plus.
	_placer_le_plan()

	# En haut à gauche : le tour et qui joue.
	var feuille := ThemeJeu.boite()
	feuille.position = Vector2(24, 16)
	feuille.rotation_degrees = -1.0
	feuille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := ThemeJeu.colonne(0)
	# « Tour 1 » : le chiffre en Bree Serif (le 1 d'Almendra ressemble à un I).
	var ligne_tour := ThemeJeu.ligne(0)
	ligne_tour.add_child(ThemeJeu.titre("Tour ", 36, ThemeJeu.TITRE))
	_tour = ThemeJeu.chiffre("", 34, ThemeJeu.TITRE)
	ligne_tour.add_child(_tour)
	c.add_child(ligne_tour)
	_qui = ThemeJeu.texte("", 19, ThemeJeu.TEXTE)
	c.add_child(_qui)
	feuille.add_child(c)
	add_child(feuille)

	# En dessous : ce qui vient de se passer.
	_recit = ThemeJeu.etiquette()
	_recit.position = Vector2(24, 128)
	_recit.custom_minimum_size.x = 400
	_recit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texte_recit = ThemeJeu.paragraphe("", 17, ThemeJeu.TEXTE)
	_texte_recit.custom_minimum_size.x = 376
	_recit.add_child(_texte_recit)
	add_child(_recit)
	_alerte = Panel.new()
	_alerte.set_anchors_preset(Control.PRESET_FULL_RECT)
	_alerte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_alerte.add_theme_stylebox_override("panel", ThemeJeu.cadre(Color.TRANSPARENT, Color(0.8, 0.12, 0.08, 0.75), 0, 8, 0.0))
	_alerte.visible = false
	add_child(_alerte)

	# En haut au centre : l'ordre de passage.
	_ordre = ThemeJeu.ligne(8)
	_ordre.anchor_left = 0.5
	_ordre.anchor_right = 0.5
	_ordre.offset_left = -380
	_ordre.offset_right = 380
	_ordre.offset_top = 10
	_ordre.alignment = BoxContainer.ALIGNMENT_CENTER
	_ordre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ordre)

	# En haut à droite : l'ordinateur et le journal.
	var droite := ThemeJeu.ligne(10)
	droite.anchor_left = 1.0
	droite.anchor_right = 1.0
	droite.offset_left = -640
	droite.offset_right = -20
	droite.offset_top = 16
	droite.alignment = BoxContainer.ALIGNMENT_END
	_bouton_ia_tour = _bouton_haut(droite, "L'ordinateur joue ce tour", "combat_ordinateur",
		func() -> void: _jouer(joue.laisser_l_ia()))
	_bouton_ia_tout = _bouton_haut(droite, "Finir avec l'ordinateur", "combat_ordinateur", func() -> void:
		joue.finir_avec_l_ia()
		_rafraichir())
	_bouton_haut(droite, "", "onglet_journal", func() -> void: _journal.visible = not _journal.visible).tooltip_text = "Journal du combat"
	var aide := _bouton_haut(droite, "?", "", _ouvrir_l_aide)
	aide.custom_minimum_size.x = 48
	aide.tooltip_text = "L'aide du combat"
	add_child(droite)

	_journal = ThemeJeu.boite()
	_journal.anchor_left = 1.0
	_journal.anchor_right = 1.0
	_journal.offset_left = -560
	_journal.offset_right = -20
	_journal.offset_top = 80
	_journal.offset_bottom = 560
	_journal.visible = false
	_texte_journal = RichTextLabel.new()
	_texte_journal.scroll_following = true
	_texte_journal.add_theme_color_override("default_color", ThemeJeu.TEXTE)
	_texte_journal.add_theme_font_size_override("normal_font_size", 17)
	_journal.add_child(_texte_journal)
	add_child(_journal)

	# Au-dessus de la barre, à gauche : ce que fait l'action choisie.
	_description = ThemeJeu.boite()
	_description.anchor_top = 1.0
	_description.anchor_bottom = 1.0
	_description.offset_left = 24
	_description.offset_right = 520
	_description.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_description.offset_top = -180
	_description.offset_bottom = -180
	_description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_description)

	_cible = ThemeJeu.boite()
	_cible.custom_minimum_size.x = 330
	_cible.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cible.visible = false
	_cible.z_index = 5
	add_child(_cible)

	_message = ThemeJeu.etiquette()
	_message.anchor_left = 0.5
	_message.anchor_right = 0.5
	_message.anchor_top = 1.0
	_message.anchor_bottom = 1.0
	_message.offset_left = -330
	_message.offset_right = 330
	_message.offset_top = -236
	_message.offset_bottom = -180
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texte_message = ThemeJeu.paragraphe("", 19, ThemeJeu.MAL)
	_texte_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_child(_texte_message)
	add_child(_message)

	add_child(_construire_barre())
	_construire_fin()


func _bouton_haut(parent: Control, texte: String, icone: String, action: Callable) -> Button:
	var b := ThemeJeu.bouton(texte, 18)
	if not icone.is_empty():
		b.icon = ThemeJeu.texture_icone(icone)
	b.add_theme_constant_override("icon_max_width", 24)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## La barre du bas : portrait, nom, vie, déplacement et défense ; les actions ; Finir le tour.
func _construire_barre() -> Control:
	var barre := PanelContainer.new()
	var style := ThemeJeu.cadre_image("bandeau_bois")
	style.content_margin_top = 16
	style.content_margin_bottom = 12
	barre.add_theme_stylebox_override("panel", style)
	barre.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	barre.offset_top = -172
	var ligne := ThemeJeu.ligne(16)
	barre.add_child(ligne)
	_portrait = CenterContainer.new()
	ligne.add_child(_portrait)
	var heros := ThemeJeu.colonne(2)
	heros.custom_minimum_size.x = 220
	heros.alignment = BoxContainer.ALIGNMENT_CENTER
	_nom = ThemeJeu.manuscrit("", 38, ThemeJeu.TITRE_SUR_BOIS)
	heros.add_child(_nom)
	_vie = CenterContainer.new()
	_vie.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	heros.add_child(_vie)
	_pv = ThemeJeu.texte("", 18, ThemeJeu.SUR_BOIS, true)
	TextesPriseEnMain.expliquer(_pv, "PV")
	heros.add_child(_pv)
	_details = ThemeJeu.texte("", 17, ThemeJeu.SUR_BOIS_DOUX)
	TextesPriseEnMain.expliquer(_details, "Défense")
	heros.add_child(_details)
	ligne.add_child(heros)
	var milieu := ThemeJeu.colonne(4)
	milieu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_disponibles = ThemeJeu.texte("", 17, ThemeJeu.SUR_BOIS)
	TextesPriseEnMain.expliquer(_disponibles, "Action bonus")
	milieu.add_child(_disponibles)
	var defilement := ScrollContainer.new()
	defilement.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Un lanceur de sorts a plus d'actions que de place : la barre de défilement le montre.
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_actions = ThemeJeu.ligne(6)
	defilement.add_child(_actions)
	_defilement_actions = defilement
	milieu.add_child(defilement)
	ligne.add_child(milieu)
	_bouton_finir = ThemeJeu.bouton_principal("Finir le tour", 30)
	_bouton_finir.icon = ThemeJeu.texture_icone("combat_finir_tour")
	_bouton_finir.add_theme_constant_override("icon_max_width", 34)
	_bouton_finir.custom_minimum_size = Vector2(290, 76)
	_bouton_finir.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bouton_finir.pressed.connect(func() -> void: _jouer(joue.finir_tour()))
	ligne.add_child(_bouton_finir)
	return barre


## La fin du combat : une feuille au centre, le bilan et « Valider ».
func _construire_fin() -> void:
	_voile_fin = ColorRect.new()
	(_voile_fin as ColorRect).color = ThemeJeu.VOILE
	_voile_fin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile_fin.visible = false
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile_fin.add_child(centre)
	var feuille := ThemeJeu.boite()
	feuille.custom_minimum_size.x = 560
	centre.add_child(feuille)
	var col := ThemeJeu.colonne(10)
	_titre_fin = ThemeJeu.titre("", 48, ThemeJeu.TITRE)
	_titre_fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_titre_fin)
	_fin = ThemeJeu.colonne(16)
	_fin.visible = false
	_bilan = ThemeJeu.colonne(10)
	_fin.add_child(_bilan)
	var valider := ThemeJeu.bouton_principal("Continuer", 28)
	valider.pressed.connect(func() -> void: combat_termine.emit(joue.ordre_final()))
	_fin.add_child(valider)
	col.add_child(_fin)
	feuille.add_child(col)
	add_child(_voile_fin)


# --- Clics -------------------------------------------------------------------------------

## Clic sur une case : attaquer l'ennemi qui l'occupe, sinon y aller.
func _cliquer(case_plan: Vector2i) -> void:
	# Le jeu n'attend pas les animations : un clic les passe et joue tout de suite.
	plan.passer_les_animations()
	# La fiche de l'ennemi montrait l'état d'avant ce coup.
	_cible.visible = false
	var c := joue.heros_actif()
	if c == null:
		return
	var occupant := joue.combat.occupant(case_plan)
	if not sort_choisi.is_empty():
		var id_sort := sort_choisi
		sort_choisi = ""
		plan.zone_apercu = []
		_jouer(joue.lancer_sort(id_sort, case_plan))
	elif occupant and not manoeuvre_choisie.is_empty() and (occupant.camp != c.camp or manoeuvre_choisie.get("id") == String(Combat.CONDUIT_DIVIN)):
		var choix := manoeuvre_choisie
		manoeuvre_choisie = {}
		_jouer(joue.utiliser_contre(choix["id"], occupant, choix["option"]))
	elif occupant and occupant.camp != c.camp:
		_attaquer(c, occupant)
	elif occupant == null:
		_jouer(joue.deplacer(case_plan))


## Attaque ; si l'ennemi est trop loin mais qu'on peut l'atteindre ce tour, s'approche d'abord.
## On ne quitte jamais un ennemi au contact sans que le joueur le demande : cela lui donne un coup.
func _attaquer(c: Combattant, cible: Combattant) -> void:
	var porte := joue.meilleure_attaque_contre(c, cible) if attaque_choisie < 0 \
		else attaque_choisie if joue.combat._peut_viser(c, cible, c.attaques[attaque_choisie]) else -1
	if porte < 0 and _peut_encore_attaquer(c):
		var approche := joue.approche_vers(cible, attaque_choisie)
		if not approche.is_empty() and joue.risque_en_partant():
			_jouer("Trop loin. Si tu pars, l'ennemi à côté de toi te frappe : désengage-toi, ou déplace-toi toi-même.")
			return
		if not approche.is_empty():
			var raison := joue.deplacer(approche["case"])
			if raison.is_empty() and joue.heros_actif() == c and joue.combat._peut_viser(c, cible, c.attaques[approche["attaque"]]):
				raison = joue.attaquer(cible, approche["attaque"])
			_jouer(raison)
			return
	_jouer(joue.attaquer(cible, attaque_choisie))


## À l'écran, un autre combattant prend la main : on dit qui.
func _annoncer_l_acteur(c: Combattant) -> void:
	_qui.text = "%s agit…" % c.nom


## Les dernières lignes du journal, jusqu'à ce que l'image a déjà montré.
func _rafraichir_recit() -> void:
	var journal := joue.combat.journal
	var fin := mini(plan.scene.lignes_montrees, journal.size())
	_texte_recit.text = "\n".join(journal.slice(maxi(0, fin - 4), fin))
	_recit.visible = not _texte_recit.text.is_empty() and not _journal.visible
	_recit.reset_size()


## La souris passe sur une case : la zone du sort, ou l'ennemi et la chance de le toucher.
func _survoler(case_plan: Vector2i) -> void:
	var c := joue.heros_actif()
	plan.zone_apercu = []
	_cible.visible = false
	if c and not sort_choisi.is_empty() and joue.combat.grille.contient(case_plan):
		var fiche := joue.combat.sort_de(c, StringName(sort_choisi))
		if fiche:
			plan.zone_apercu = joue.combat.cases_du_sort(c, fiche, case_plan)
			var raison := joue.combat.raison_sort(c, StringName(sort_choisi), case_plan)
			_montrer_cible(case_plan, fiche.nom, [], raison if not raison.is_empty() else "Clique pour lancer le sort ici.", "")
			return
	var occupant := joue.combat.occupant(case_plan) if joue.combat.grille.contient(case_plan) else null
	if occupant == null:
		return
	var chance := ""
	var note := ""
	if c and occupant.camp != c.camp and not _peut_encore_attaquer(c):
		note = "Tu as déjà joué ton action ce tour."
	elif c and occupant.camp != c.camp:
		var index := attaque_choisie if attaque_choisie >= 0 else joue.meilleure_attaque_contre(c, occupant)
		if index >= 0 and joue.combat._peut_viser(c, occupant, c.attaques[index]):
			var attaque: Dictionary = c.attaques[index]
			chance = "%d %%" % joue.combat.chance_de_toucher(c, occupant, attaque)
			note = "de toucher (%s)" % str(attaque.get("nom", "attaque")).to_lower()
			var des: Vector3i = attaque.get("des", Vector3i.ZERO)
			if des.x * des.y + des.z >= occupant.pv:
				note += ", peut le tuer"
			var raisons := AideCombat.raisons(joue.combat, c, occupant, attaque)
			if not (raisons["pour"] as Array).is_empty():
				note += "\nPlus facile : " + ", ".join(raisons["pour"]) + "."
			if not (raisons["contre"] as Array).is_empty():
				note += "\nPlus dur : " + ", ".join(raisons["contre"]) + "."
		elif joue.approche_vers(occupant, attaque_choisie).is_empty():
			note = "Trop loin ou caché pour ce tour : approche-toi."
		elif joue.risque_en_partant():
			note = "Trop loin. Attention : si tu pars, l'ennemi à côté de toi te frappe."
		else:
			note = "Clique : tu t'approches et tu attaques."
	_montrer_cible(case_plan, occupant.nom, [occupant], note, chance)


static func _peut_encore_attaquer(c: Combattant) -> bool:
	return c.actions > 0 or c.attaques_restantes > 0


func _montrer_cible(case_plan: Vector2i, titre: String, qui: Array, note: String, chance: String) -> void:
	for enfant in _cible.get_children():
		enfant.queue_free()
	var l := ThemeJeu.ligne(12)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not qui.is_empty():
		var o: Combattant = qui[0]
		l.add_child(ThemeJeu.medaillon(ImagesCombat.portrait(o), 72, ThemeJeu.MAL if o.camp == Combattant.MONSTRES else ALLIES))
	var c := ThemeJeu.colonne(4)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(ThemeJeu.texte(titre, 22, ThemeJeu.TEXTE, true))
	if not qui.is_empty():
		var o: Combattant = qui[0]
		c.add_child(ThemeJeu.jauge(o.pv, o.pv_max, Vector2(190, 12)))
		c.add_child(ThemeJeu.texte("%d / %d PV, défense %d" % [maxi(0, o.pv), o.pv_max, o.ca()], 17, ThemeJeu.TEXTE))
	if not chance.is_empty():
		var ligne := ThemeJeu.ligne(10)
		ligne.add_child(ThemeJeu.chiffre(chance, 40, ThemeJeu.MAL))
		var n := ThemeJeu.paragraphe(note, 18, ThemeJeu.TEXTE)
		n.custom_minimum_size.x = 150
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ligne.add_child(n)
		c.add_child(ligne)
	elif not note.is_empty():
		var n := ThemeJeu.paragraphe(note, 18, ThemeJeu.TEXTE)
		n.custom_minimum_size.x = 200
		c.add_child(n)
	l.add_child(c)
	_cible.add_child(l)
	_cible.reset_size()
	var point := plan.position + plan.centre_de(case_plan)
	var taille := _cible.get_combined_minimum_size()
	var p := point + Vector2(plan.taille_de_case() * 0.7, -taille.y / 2.0)
	if p.x + taille.x > size.x - 16:
		p.x = point.x - plan.taille_de_case() * 0.7 - taille.x
	p.y = clampf(p.y, 90.0, size.y - 180.0 - taille.y)
	_cible.position = p
	_cible.visible = true


func _jouer(raison: String) -> void:
	_texte_message.text = AideCombat.refus(raison)
	if not raison.is_empty():
		_secouer_le_message()
	if joue.heros_actif() == null or raison.is_empty():
		attaque_choisie = -1 if joue.heros_actif() == null else attaque_choisie
	_rafraichir()


## Un refus doit se voir : le message grossit un instant, avec un bruit sourd.
func _secouer_le_message() -> void:
	Sons.jouer("coup")
	if ThemeJeu.animations_reduites or not is_inside_tree():
		return
	_message.pivot_offset = _message.size / 2.0
	_message.scale = Vector2(1.12, 1.12)
	create_tween().tween_property(_message, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Affichage -------------------------------------------------------------------------

func _rafraichir() -> void:
	var combat := joue.combat
	var c := joue.heros_actif()
	plan.accessibles = combat.cases_accessibles(c) if c else {}
	plan.chances = _chances_de_toucher(c)
	_aide_survolee = {}
	plan.rafraichir()
	_message.visible = not _texte_message.text.is_empty()
	_tour.text = str(combat.round)
	if not plan.scene.est_animee():
		_dire_qui_joue()
	_alerte.visible = c != null and c.pv * 3 <= c.pv_max
	_rafraichir_recit()
	_rafraichir_ordre()
	_rafraichir_barre(c)
	_rafraichir_description(c)
	for b in [_bouton_finir, _bouton_ia_tour, _bouton_ia_tout]:
		b.disabled = c == null
	_texte_journal.text = "\n".join(combat.journal.slice(maxi(0, combat.journal.size() - 60)))
	_rafraichir_fin()


func _dire_qui_joue() -> void:
	var c := joue.heros_actif()
	_qui.text = ("C'est à %s de jouer" % c.nom if c else "Les autres jouent…") \
		+ {"nuit": ", de nuit", "donjon": ", sous terre"}.get(joue.combat.moment, "")
	# La finale de l'histoire : « Vague 2 sur 3 » sous le tour.
	var vague := ModeleHistoire.vague_en_cours(joue.partie)
	if vague > 0:
		_qui.text += "\nVague %d sur %d" % [vague, int(joue.partie.histoire.finale.get("nb_vagues", vague))]


## La chance de toucher chaque ennemi à portée, pour l'écrire au-dessus de lui.
func _chances_de_toucher(c: Combattant) -> Dictionary:
	var chances := {}
	if c == null or not _peut_encore_attaquer(c) or not sort_choisi.is_empty() or not manoeuvre_choisie.is_empty():
		return chances
	for e in joue.combat.ennemis_de(c):
		if not e.est_debout():
			continue
		var index := attaque_choisie if attaque_choisie >= 0 else joue.meilleure_attaque_contre(c, e)
		if index >= 0 and not c.attaques[index].has("sauvegarde"):
			var chance := joue.combat.chance_de_toucher(c, e, c.attaques[index])
			if chance > 0:
				chances[e.id] = "%d %%" % chance
	return chances


## La feuille de fin attend que le dernier coup soit montré.
func _rafraichir_fin() -> void:
	var combat := joue.combat
	var finie := combat.est_fini() and not plan.scene.est_animee()
	if not plan.scene.est_animee():
		_dire_qui_joue()
		_rafraichir_recit()
	if finie and not _fin.visible:
		Sons.musique("")
		var issue := str(combat.bilan()["issue"])
		if issue in ["victoire", "monstres_fuient"]:
			Sons.jouer("victoire")
		elif issue == "defaite":
			Sons.jouer("defaite")
	_fin.visible = finie
	_voile_fin.visible = finie
	if finie:
		_cible.visible = false
		var bilan := combat.bilan()
		var modele := ModelePartie.new()
		modele.partie = joue.partie
		var fin := AideCombat.fin(combat, ISSUES.get(str(bilan["issue"]), str(bilan["issue"])), modele.apres_une_mort())
		_titre_fin.text = fin["titre"]
		for enfant in _bilan.get_children():
			_bilan.remove_child(enfant)
			enfant.queue_free()
		for ligne: Array in [["%d XP gagnée%s." % [int(bilan["xp"]), "s" if int(bilan["xp"]) > 1 else ""], false]] + fin["lignes"]:
			var p := ThemeJeu.paragraphe(str(ligne[0]), 22, ThemeJeu.MAL if ligne[1] else ThemeJeu.TEXTE)
			p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_bilan.add_child(p)


## L'ordre de passage : un médaillon par combattant debout, celui qui joue en premier et en grand.
func _rafraichir_ordre() -> void:
	for enfant in _ordre.get_children():
		enfant.queue_free()
	var combat := joue.combat
	var n := combat.ordre.size()
	if n == 0:
		return
	var depart := maxi(0, combat.index_tour)
	var montres := 0
	for k in n:
		var o: Combattant = combat.ordre[(depart + k) % n]
		if not o.est_debout() and o.pv <= 0 and not o.est_personnage:
			continue
		var actif := k == 0 and combat.index_tour >= 0
		var col := ThemeJeu.colonne(0)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var centre := CenterContainer.new()
		centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var anneau := ThemeJeu.CHOISI if actif else ThemeJeu.MAL if o.camp == Combattant.MONSTRES else ALLIES
		centre.add_child(ThemeJeu.medaillon(ImagesCombat.portrait(o), 70 if actif else 54, anneau))
		col.add_child(centre)
		var nom := ThemeJeu.texte(o.nom.get_slice(" ", 0), 16, ThemeJeu.SUR_BOIS, true)
		nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nom.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		nom.add_theme_constant_override("shadow_offset_y", 2)
		col.add_child(nom)
		_ordre.add_child(col)
		montres += 1
		if montres >= 10:
			break


func _rafraichir_barre(c: Combattant) -> void:
	for enfant in _portrait.get_children():
		enfant.queue_free()
	for enfant in _vie.get_children():
		enfant.queue_free()
	for enfant in _actions.get_children():
		enfant.queue_free()
	if c == null:
		_nom.text = ""
		_pv.text = ""
		_details.text = ""
		_disponibles.text = ""
		return
	_portrait.add_child(ThemeJeu.medaillon(ImagesCombat.portrait(c), 128, ThemeJeu.CHOISI))
	_nom.text = c.nom
	_vie.add_child(ThemeJeu.jauge(c.pv, c.pv_max, Vector2(200, 14)))
	var etat := ""
	if not c.sorts.is_empty():
		etat += "  ·  %d mana" % c.mana
	if c.cache > 0:
		etat += "  ·  caché"
	var danger := c.pv * 3 <= c.pv_max
	_pv.text = "%d / %d PV%s%s" % [c.pv, c.pv_max, "  ·  en danger !" if danger else "", etat]
	_pv.add_theme_color_override("font_color", Color("#ff8a70") if danger else ThemeJeu.SUR_BOIS)
	_details.text = "%d case%s de déplacement  ·  défense %d" % [c.deplacement, "s" if c.deplacement > 1 else "", c.ca()]
	var dispo: Array[String] = []
	dispo.append("1 action disponible" if c.actions > 0 else "action jouée")
	dispo.append("1 action bonus disponible" if c.actions_bonus > 0 else "action bonus jouée")
	if c.attaques_restantes > 0:
		dispo.append("encore %d attaque%s" % [c.attaques_restantes, "s" if c.attaques_restantes > 1 else ""])
	_disponibles.text = "      ".join(dispo)

	# L'action jouée, les attaques se grisent comme les sorts.
	var peut_attaquer := _peut_encore_attaquer(c)
	for i in c.attaques.size():
		var attaque: Dictionary = c.attaques[i]
		var index := i
		_jeton_action(_icone_attaque(attaque), str(attaque.get("nom", "Attaque")), i == attaque_choisie and peut_attaquer, peut_attaquer,
			func() -> void:
				attaque_choisie = index if attaque_choisie != index else -1
				sort_choisi = ""
				manoeuvre_choisie = {}
				_rafraichir(), "", AideCombat.attaque(c, attaque), "" if peut_attaquer else "Tu as déjà joué ton action ce tour.")
	for s in joue.sorts_jouables():
		var id_sort: String = s["id"]
		_jeton_action("combat_sort", str(s["nom"]) + (" (%d mana)" % s["cout"] if int(s["cout"]) > 0 else ""), sort_choisi == id_sort, s["possible"],
			func() -> void:
				sort_choisi = "" if sort_choisi == id_sort else id_sort
				manoeuvre_choisie = {}
				_rafraichir(), "", AideCombat.sort(joue.combat.sort_de(c, StringName(id_sort)), int(s["cout"])),
			"" if s["possible"] else "Tu as déjà joué ton action ce tour." if c.actions <= 0 else "Pas assez de mana.")
	for cap in joue.capacites_jouables():
		var id_cap: String = cap["id"]
		var icone: String = ACTIONS_COMMUNES.get(id_cap, ["combat_capacite"])[0]
		_jeton_action(icone, str(cap["nom"]), false, true, func() -> void: _jouer(joue.utiliser(id_cap)),
			{"action": "1 action", "action_bonus": "action bonus", "gratuit": "gratuit"}.get(cap["cout"], ""),
			AideCombat.capacite(joue.combat.catalogue.fiche(StringName(id_cap)), str(cap["cout"]), str(ACTIONS_COMMUNES.get(id_cap, ["", ""])[1])))
	for allie in joue.allies_a_reveiller():
		var qui: Combattant = allie
		_jeton_action("combat_reveiller", "Réveiller %s" % allie.nom, false, true, func() -> void: _jouer(joue.reveiller(qui)))
	for m in joue.manoeuvres_jouables():
		var choix: Dictionary = m
		var choisie: bool = manoeuvre_choisie.get("id") == m["id"] and manoeuvre_choisie.get("option") == m["option"]
		var icone: String = ACTIONS_COMMUNES.get(str(m["id"]), ["combat_capacite"])[0]
		_jeton_action(icone, str(m["nom"]), choisie, true, func() -> void:
			manoeuvre_choisie = {} if choisie else {"id": choix["id"], "option": choix["option"]}
			sort_choisi = ""
			_rafraichir(), "", {"titre": str(m["nom"]), "cout": AideCombat.COUTS["action"],
				"texte": str(ACTIONS_COMMUNES.get(str(m["id"]), ["", ""])[1]), "details": [] as Array[String]})


## « aide » : l'explication montrée quand la souris passe dessus (AideCombat) ; « refus » :
## pourquoi le jeton est gris.
func _jeton_action(icone: String, nom: String, choisi: bool, possible: bool, action: Callable, cout: String = "",
		aide: Dictionary = {}, refus: String = "") -> void:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(92, 104)
	b.disabled = not possible
	b.tooltip_text = nom + (" (%s)" % cout if not cout.is_empty() else "")
	b.pressed.connect(action)
	if not aide.is_empty():
		var montree := aide.merged({"refus": refus})
		b.mouse_entered.connect(func() -> void:
			_aide_survolee = montree
			_rafraichir_description(joue.heros_actif()))
		b.mouse_exited.connect(func() -> void:
			if _aide_survolee == montree:
				_aide_survolee = {}
				_rafraichir_description(joue.heros_actif()))
	var c := ThemeJeu.colonne(2)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centre := CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(ThemeJeu.jeton_icone(icone, 54, choisi))
	c.add_child(centre)
	var l := ThemeJeu.texte(nom, 16, ThemeJeu.CHOISI if choisi else ThemeJeu.SUR_BOIS, choisi)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 92
	c.add_child(l)
	b.add_child(c)
	b.modulate.a = 0.5 if b.disabled else 1.0
	_actions.add_child(b)


static func _icone_attaque(attaque: Dictionary) -> String:
	var nom := str(attaque.get("nom", "")).to_lower()
	if nom.contains("arbalète"):
		return "combat_arbalete"
	if nom.contains("arc"):
		return "combat_arc"
	if nom.contains("lancé") or nom.contains("lancer") or nom.contains("javeline"):
		return "combat_lancer"
	if nom.contains("poing") or nom.contains("mains nues"):
		return "combat_poing"
	return "combat_epee"


## Au-dessus à gauche : ce que fait l'action sous la souris, sinon l'action choisie (ou
## l'attaque proposée), et ce que le joueur doit faire ensuite.
func _rafraichir_description(c: Combattant) -> void:
	for enfant in _description.get_children():
		_description.remove_child(enfant)
		enfant.queue_free()
	_description.visible = c != null
	if c == null:
		return
	var aide := _aide_survolee
	var suite := ""
	if aide.is_empty() and not sort_choisi.is_empty():
		var fiche := joue.combat.sort_de(c, StringName(sort_choisi))
		if fiche:
			aide = AideCombat.sort(fiche, Mana.cout(int(fiche.valeur("niveau", 1)), joue.combat.reglages))
		suite = "Clique sur la case visée : la zone touchée s'allume. Échap pour annuler."
	elif aide.is_empty() and not manoeuvre_choisie.is_empty():
		var id := str(manoeuvre_choisie["id"])
		var etincelle := id == String(Combat.CONDUIT_DIVIN)
		aide = {"titre": "Étincelle divine" if etincelle else joue.combat.catalogue.fiche(StringName(id)).nom if joue.combat.catalogue.a(StringName(id)) else id,
			"cout": AideCombat.COUTS["action"], "texte": str(ACTIONS_COMMUNES.get(id, ["", ""])[1])}
		suite = "Clique sur un allié ou un ennemi." if etincelle else "Clique sur l'ennemi."
	elif aide.is_empty() and not _peut_encore_attaquer(c):
		aide = {"titre": "Action jouée", "cout": "",
			"texte": "Tu peux encore te déplacer." if c.deplacement > 0 else "Tu n'as plus de déplacement non plus."}
		suite = "Ensuite, finis ton tour : les ennemis jouent, puis ça revient à toi."
	elif aide.is_empty() and not c.attaques.is_empty():
		aide = AideCombat.attaque(c, c.attaques[attaque_choisie if attaque_choisie >= 0 else 0])
		suite = "Clique sur un ennemi." if attaque_choisie >= 0 else "Clique sur un ennemi : l'attaque qui a le plus de chances part."
	elif aide.is_empty():
		aide = {"titre": "Ton tour", "cout": "", "texte": "Déplace-toi, puis choisis une action en bas."}
	var col := ThemeJeu.colonne(4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tete := ThemeJeu.ligne(12)
	var t := ThemeJeu.titre(str(aide["titre"]), 30, ThemeJeu.TITRE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(t)
	if not str(aide["cout"]).is_empty():
		tete.add_child(ThemeJeu.texte(str(aide["cout"]), 18, ThemeJeu.BIEN, true))
	col.add_child(tete)
	var lignes: Array = [[str(aide["texte"]), ThemeJeu.TEXTE]]
	for detail: String in aide.get("details", []):
		lignes.append(["•  " + detail, ThemeJeu.TEXTE])
	lignes.append([str(aide.get("refus", "")), ThemeJeu.MAL])
	lignes.append([suite, ThemeJeu.TITRE])
	for ligne: Array in lignes:
		if str(ligne[0]).is_empty():
			continue
		var p := ThemeJeu.paragraphe(str(ligne[0]), 18, ligne[1])
		p.custom_minimum_size.x = 440
		col.add_child(p)
	_description.add_child(col)
