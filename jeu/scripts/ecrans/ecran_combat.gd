class_name EcranCombat
extends Control
## L'écran de combat (D2 : dès qu'un héros est là, le combat se joue sur le plan).
## Version minimale : plan en carrés, tour par tour, déplacement, attaque, fin de combat.
## Il joue un aperçu (CombatJoue) sans toucher la partie, puis rend l'ordre « joué » par
## le signal combat_termine : c'est à l'appelant de le donner à Partie.executer().
## Construit en code, sans thème : l'habillage viendra avec les autres écrans.

signal combat_termine(ordre: OrdreCombattre)

const ISSUES := {"victoire": "Victoire", "defaite": "Défaite", "monstres_fuient": "Les monstres fuient",
	"heros_fuient": "Les héros fuient", "interrompu": "Combat interrompu"}

var joue: CombatJoue
## Index de l'attaque choisie pour le héros actif (-1 : la meilleure qui porte).
var attaque_choisie: int = -1
## Une manœuvre visée choisie ({id, option}) : le prochain clic sur un ennemi la joue.
var manoeuvre_choisie: Dictionary = {}
## Le sort choisi (id) : le prochain clic sur une case le lance.
var sort_choisi: String = ""

var plan: PlanDeCombat
var _titre: Label
var _etat: Label
var _attaques: VBoxContainer
var _capacites: HFlowContainer
var _survol: Label
var _journal: RichTextLabel
var _message: Label
var _bouton_finir: Button
var _bouton_ia_tour: Button
var _bouton_ia_tout: Button
var _fin: VBoxContainer
var _bilan: Label


## Ouvre l'écran sur un combat de la partie. Renvoie la raison si l'ordre est refusé.
func ouvrir(partie: Partie, ordre: OrdreCombattre) -> String:
	var raison := ordre.verifier(partie)
	if not raison.is_empty():
		return raison
	joue = CombatJoue.ouvrir(partie, ordre)
	if plan == null:
		_construire()
	plan.combat = joue.combat
	_rafraichir()
	return ""


func _ready() -> void:
	if plan == null:
		_construire()
	if joue == null:
		# Lancé seul (scène d'essai) : un Guerrier contre 2 gobelins.
		var partie := Partie.lancer(Lancement.new(2024, {"nom": "Aldric", "espece": "especes-humain",
			"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), Catalogue.depuis_dossier())
		ouvrir(partie, OrdreCombattre.new([{"fiche": "monstres-gobelin", "nombre": 2}]))
		combat_termine.connect(func(o: OrdreCombattre) -> void: partie.executer(o))


func _construire() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fond := ColorRect.new()
	fond.color = Color(0.12, 0.12, 0.14)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var lignes := HBoxContainer.new()
	lignes.set_anchors_preset(Control.PRESET_FULL_RECT)
	lignes.add_theme_constant_override("separation", 12)
	add_child(lignes)
	plan = PlanDeCombat.new()
	plan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plan.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plan.size_flags_stretch_ratio = 2.0
	plan.mouse_filter = Control.MOUSE_FILTER_STOP
	plan.case_cliquee.connect(_cliquer)
	plan.case_survolee.connect(_survoler)
	lignes.add_child(plan)
	var marges := MarginContainer.new()
	marges.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for cote in ["left", "right", "top", "bottom"]:
		marges.add_theme_constant_override("margin_" + cote, 12)
	lignes.add_child(marges)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	marges.add_child(colonne)
	_titre = _label(colonne, 20)
	_etat = _label(colonne, 14)
	_attaques = VBoxContainer.new()
	colonne.add_child(_attaques)
	_capacites = HFlowContainer.new()
	colonne.add_child(_capacites)
	_bouton_finir = _bouton(colonne, "Finir le tour", func() -> void: _jouer(joue.finir_tour()))
	_bouton_ia_tour = _bouton(colonne, "L'IA joue ce tour", func() -> void: _jouer(joue.laisser_l_ia()))
	_bouton_ia_tout = _bouton(colonne, "L'IA finit le combat", func() -> void:
		joue.finir_avec_l_ia()
		_rafraichir())
	_message = _label(colonne, 13)
	_message.add_theme_color_override("font_color", Color(1, 0.6, 0.4))
	_survol = _label(colonne, 13)
	_journal = RichTextLabel.new()
	_journal.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_journal.scroll_following = true
	_journal.custom_minimum_size = Vector2(0, 160)
	colonne.add_child(_journal)
	_fin = VBoxContainer.new()
	_fin.visible = false
	colonne.add_child(_fin)
	_bilan = _label(_fin, 16)
	_bouton(_fin, "Valider", func() -> void: combat_termine.emit(joue.ordre_final()))


func _label(parent: Node, taille: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", taille)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


func _bouton(parent: Node, texte: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## Clic sur une case : attaquer l'ennemi qui l'occupe, sinon y aller.
func _cliquer(case_plan: Vector2i) -> void:
	var c := joue.heros_actif()
	if c == null:
		return
	var occupant := joue.combat.occupant(case_plan)
	if not sort_choisi.is_empty():
		var id_sort := sort_choisi
		sort_choisi = ""
		plan.zone_apercu = []
		_jouer(joue.lancer_sort(id_sort, case_plan))
	elif occupant and occupant.camp != c.camp and not manoeuvre_choisie.is_empty():
		var choix := manoeuvre_choisie
		manoeuvre_choisie = {}
		_jouer(joue.utiliser_contre(choix["id"], occupant, choix["option"]))
	elif occupant and occupant.camp != c.camp:
		_jouer(joue.attaquer(occupant, attaque_choisie))
	elif occupant == null:
		_jouer(joue.deplacer(case_plan))


func _survoler(case_plan: Vector2i) -> void:
	var c := joue.heros_actif()
	plan.zone_apercu = []
	if c and not sort_choisi.is_empty() and joue.combat.grille.contient(case_plan):
		var fiche := joue.combat.sort_de(c, StringName(sort_choisi))
		if fiche:
			plan.zone_apercu = joue.combat.cases_du_sort(c, fiche, case_plan)
			var raison := joue.combat.raison_sort(c, StringName(sort_choisi), case_plan)
			_survol.text = fiche.nom + (" : " + raison if not raison.is_empty() else "")
			return
	var occupant := joue.combat.occupant(case_plan) if joue.combat.grille.contient(case_plan) else null
	if occupant == null:
		_survol.text = ""
		return
	var texte := "%s : %d/%d PV, CA %d" % [occupant.nom, maxi(0, occupant.pv), occupant.pv_max, occupant.ca()]
	if c and occupant.camp != c.camp:
		var index := attaque_choisie if attaque_choisie >= 0 else joue.meilleure_attaque_contre(c, occupant)
		if index >= 0 and joue.combat._peut_viser(c, occupant, c.attaques[index]):
			texte += "\n%s : %d %% de toucher" % [c.attaques[index].get("nom", "Attaque"), joue.combat.chance_de_toucher(c, occupant, c.attaques[index])]
		else:
			texte += "\nHors de portée"
	_survol.text = texte


func _jouer(raison: String) -> void:
	_message.text = raison
	if joue.heros_actif() == null or raison.is_empty():
		attaque_choisie = -1 if joue.heros_actif() == null else attaque_choisie
	_rafraichir()


func _rafraichir() -> void:
	var combat := joue.combat
	var c := joue.heros_actif()
	plan.accessibles = combat.cases_accessibles(c) if c else {}
	plan.queue_redraw()
	_titre.text = "Round %d" % combat.round + {"nuit": "  ·  Nuit", "donjon": "  ·  Donjon"}.get(combat.moment, "")
	if c:
		var mana_texte := ", %d mana" % c.mana if not c.sorts.is_empty() else ""
		if c.cache > 0:
			mana_texte += ", caché (%d)" % c.cache
		if c.attaques_restantes > 0:
			mana_texte += ", encore %d attaque(s)" % c.attaques_restantes
		_etat.text = "%s : %d/%d PV%s\nDéplacement : %d case(s)  ·  Action : %s  ·  Action bonus : %s" % [c.nom,
			c.pv, c.pv_max, mana_texte, c.deplacement, "oui" if c.actions > 0 else "non", "oui" if c.actions_bonus > 0 else "non"]
	else:
		_etat.text = ""
	for enfant in _attaques.get_children():
		enfant.queue_free()
	if c:
		for i in c.attaques.size():
			var b := Button.new()
			b.toggle_mode = true
			b.text = str(c.attaques[i].get("nom", "Attaque"))
			b.button_pressed = i == attaque_choisie
			var index := i
			b.pressed.connect(func() -> void:
				attaque_choisie = index if attaque_choisie != index else -1
				_rafraichir())
			_attaques.add_child(b)
	for enfant in _capacites.get_children():
		enfant.queue_free()
	for cap in joue.capacites_jouables():
		var b := Button.new()
		var cout := {"action": "action", "action_bonus": "action bonus", "gratuit": "gratuit"}
		b.text = "%s (%s)" % [cap["nom"], cout.get(cap["cout"], cap["cout"])]
		var id_cap: String = cap["id"]
		b.pressed.connect(func() -> void: _jouer(joue.utiliser(id_cap)))
		_capacites.add_child(b)
	for s in joue.sorts_jouables():
		var b := Button.new()
		b.toggle_mode = true
		b.text = "%s (%d mana) : viser" % [s["nom"], s["cout"]]
		b.disabled = not s["possible"]
		b.button_pressed = sort_choisi == s["id"]
		var id_sort: String = s["id"]
		b.pressed.connect(func() -> void:
			sort_choisi = "" if sort_choisi == id_sort else id_sort
			manoeuvre_choisie = {}
			_rafraichir())
		_capacites.add_child(b)
	for allie in joue.allies_a_reveiller():
		var b := Button.new()
		b.text = "Réveiller %s (action)" % allie.nom
		var qui: Combattant = allie
		b.pressed.connect(func() -> void: _jouer(joue.reveiller(qui)))
		_capacites.add_child(b)
	for m in joue.manoeuvres_jouables():
		var b := Button.new()
		b.toggle_mode = true
		b.text = "%s : viser" % m["nom"]
		b.button_pressed = manoeuvre_choisie.get("id") == m["id"] and manoeuvre_choisie.get("option") == m["option"]
		var choix: Dictionary = m
		b.pressed.connect(func() -> void:
			manoeuvre_choisie = {} if manoeuvre_choisie.get("id") == choix["id"] and manoeuvre_choisie.get("option") == choix["option"] \
				else {"id": choix["id"], "option": choix["option"]}
			_rafraichir())
		_capacites.add_child(b)
	for b in [_bouton_finir, _bouton_ia_tour, _bouton_ia_tout]:
		b.disabled = c == null
	_journal.text = "\n".join(combat.journal.slice(maxi(0, combat.journal.size() - 40)))
	_fin.visible = combat.est_fini()
	if combat.est_fini():
		var bilan := combat.bilan()
		_bilan.text = "%s\nXP : %d  ·  Morts : %d" % [ISSUES.get(str(bilan["issue"]), str(bilan["issue"])), int(bilan["xp"]),
			(bilan["morts"] as Array).size()]
