class_name EcranReposLong
extends Control
## Le repos long : chaque héros qui prépare ses sorts (Magicien, [03]) choisit ceux de son
## grimoire qu'il aura en main jusqu'au prochain repos long, puis le groupe se repose
## (OrdreSeReposer « long » avec les préparations). Il ne touche la partie qu'au moment de
## se reposer ; signal repos_termine ensuite. Construit en code, sans thème.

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
	var fond := ColorRect.new()
	fond.color = Color(0.12, 0.12, 0.14)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var marges := MarginContainer.new()
	marges.set_anchors_preset(Control.PRESET_FULL_RECT)
	for cote in ["left", "right", "top", "bottom"]:
		marges.add_theme_constant_override("margin_" + cote, 24)
	add_child(marges)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	marges.add_child(colonne)
	var titre := Label.new()
	titre.text = "Repos long"
	titre.add_theme_font_size_override("font_size", 24)
	colonne.add_child(titre)
	var aide := Label.new()
	aide.text = "Repos long : 4 actions. Le mana revient en entier. Chaque lanceur prépare les sorts de son grimoire qu'il pourra lancer jusqu'au prochain repos long ; les tours de magie restent toujours disponibles."
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(aide)
	_liste = VBoxContainer.new()
	_liste.add_theme_constant_override("separation", 8)
	colonne.add_child(_liste)
	var bouton := Button.new()
	bouton.text = "Se reposer (4 actions)"
	bouton.pressed.connect(func() -> void: se_reposer())
	colonne.add_child(bouton)
	_message = Label.new()
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(_message)


func _rafraichir() -> void:
	if _liste == null or partie == null:
		return
	for enfant in _liste.get_children():
		enfant.queue_free()
	if choix.is_empty():
		var rien := Label.new()
		rien.text = "Personne dans le groupe ne prépare de sorts."
		_liste.add_child(rien)
	for id_personnage: String in choix:
		var p := partie.membre(id_personnage)
		var entete := Label.new()
		entete.text = "%s : %d / %d sorts préparés" % [p.nom, (choix[id_personnage] as Array).size(), Grimoire.nombre_prepares(p, partie.reglages)]
		_liste.add_child(entete)
		var sorts := HFlowContainer.new()
		_liste.add_child(sorts)
		for id_sort in Grimoire.grimoire(p, partie.reglages):
			var case_a_cocher := CheckBox.new()
			var fiche := partie.catalogue.fiche(StringName(id_sort)) if partie.catalogue.a(StringName(id_sort)) else null
			case_a_cocher.text = fiche.nom if fiche else id_sort
			case_a_cocher.button_pressed = (choix[id_personnage] as Array).has(id_sort)
			var qui := id_personnage
			var quoi := id_sort
			case_a_cocher.pressed.connect(func() -> void:
				var raison := basculer(qui, quoi)
				if _message:
					_message.text = raison)
			sorts.add_child(case_a_cocher)
