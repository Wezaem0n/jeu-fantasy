class_name EcranReposLong
extends Control
## Le repos long : chaque héros qui prépare ses sorts (Magicien, [03]) choisit ceux de son
## grimoire qu'il aura en main jusqu'au prochain repos long, puis le groupe se repose
## (OrdreSeReposer « long » avec les préparations). Il ne touche la partie qu'au moment de
## se reposer ; signal repos_termine ensuite. Construit en code.

signal repos_termine()

var partie: Partie
## Id du personnage -> ids des sorts cochés.
var choix: Dictionary = {}

var _liste: VBoxContainer
var _message: Label


## Ouvre l'écran ; la préparation de départ est celle en cours (ou celle par défaut).
func ouvrir(partie_en_cours: Partie) -> void:
	partie = partie_en_cours
	choix = {}
	for p in partie.groupe:
		if not p.mort and Grimoire.prepare_ses_sorts(p, partie.reglages):
			choix[p.identifiant] = Grimoire.lancables(p, partie.reglages)
	if _liste == null:
		_construire()
	_rafraichir()


## Coche ou décoche un sort. Renvoie la raison si c'est refusé (plus de place).
func basculer(id_personnage: String, id_sort: String) -> String:
	var p := partie.membre(id_personnage)
	if p == null or not choix.has(id_personnage):
		return "Personnage inconnu."
	var liste: Array = choix[id_personnage]
	if liste.has(id_sort):
		liste.erase(id_sort)
	elif liste.size() >= Grimoire.nombre_prepares(p, partie.reglages):
		return "%s prépare au plus %d sorts." % [p.nom, Grimoire.nombre_prepares(p, partie.reglages)]
	else:
		liste.append(id_sort)
	_rafraichir()
	return ""


## L'ordre que donnera le bouton « Se reposer ».
func ordre() -> OrdreSeReposer:
	return OrdreSeReposer.new(&"long", choix)


## Se repose. Renvoie la raison si l'ordre est refusé.
func se_reposer() -> String:
	var raison := partie.executer(ordre())
	if _message:
		_message.text = raison if not raison.is_empty() else "Le groupe s'est reposé : mana rendu, sorts préparés."
	if raison.is_empty():
		repos_termine.emit()
	return raison


func _ready() -> void:
	if _liste == null:
		_construire()
	# Seulement lancé seul (scène d'essai, posé à la racine) : sinon l'écran attend ouvrir(),
	# et une partie d'essai coûterait une seconde à chaque ouverture.
	if partie == null and get_parent() == get_tree().root:
		# Lancé seul (scène d'essai) : un Magicien.
		ouvrir(Partie.lancer(Lancement.new(2024, {"nom": "Ilse", "espece": "especes-humain",
			"classe": "classes-magicien", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), Catalogue.depuis_dossier()))


func _construire() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var page := ThemeJeu.feuille_pleine("Repos long")
	add_child(page["fond"])
	var corps: VBoxContainer = page["corps"]
	corps.add_child(ThemeJeu.paragraphe("Le repos long prend 4 actions, toute la journée. Le mana revient en entier. "
		+ "Chaque lanceur prépare les sorts de son grimoire qu'il pourra lancer jusqu'au prochain repos long ; "
		+ "les tours de magie restent toujours disponibles.", 19, ThemeJeu.TEXTE))
	corps.add_child(ThemeJeu.pointilles())
	_liste = ThemeJeu.colonne(10)
	corps.add_child(_liste)
	var pied: HBoxContainer = page["pied"]
	_message = ThemeJeu.paragraphe("", 20, ThemeJeu.CHOISI)
	_message.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pied.add_child(_message)
	var bouton := ThemeJeu.bouton_principal("Se reposer (4 actions)")
	bouton.pressed.connect(func() -> void: se_reposer())
	pied.add_child(bouton)


func _rafraichir() -> void:
	if _liste == null or partie == null:
		return
	for enfant in _liste.get_children():
		enfant.queue_free()
	if choix.is_empty():
		_liste.add_child(ThemeJeu.paragraphe("Personne dans le groupe ne prépare de sorts.", 19, ThemeJeu.TEXTE_DOUX))
	for id_personnage: String in choix:
		var p := partie.membre(id_personnage)
		_liste.add_child(ThemeJeu.titre("%s : %d / %d sorts préparés" % [p.nom,
			(choix[id_personnage] as Array).size(), Grimoire.nombre_prepares(p, partie.reglages)], 28, ThemeJeu.TITRE))
		var sorts := HFlowContainer.new()
		sorts.add_theme_constant_override("h_separation", 10)
		sorts.add_theme_constant_override("v_separation", 10)
		_liste.add_child(sorts)
		for id_sort in Grimoire.grimoire(p, partie.reglages):
			var prepare := (choix[id_personnage] as Array).has(id_sort)
			var fiche := partie.catalogue.fiche(StringName(id_sort)) if partie.catalogue.a(StringName(id_sort)) else null
			var b := ThemeJeu.bouton(fiche.nom if fiche else id_sort, 19)
			b.toggle_mode = true
			b.button_pressed = prepare
			ThemeJeu.styler_carte(b, prepare)
			for etat in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
				b.add_theme_color_override(etat, ThemeJeu.TEXTE)
			b.custom_minimum_size = Vector2(230, 56)
			b.pressed.connect(func() -> void: _message.text = basculer(id_personnage, id_sort))
			sorts.add_child(b)
