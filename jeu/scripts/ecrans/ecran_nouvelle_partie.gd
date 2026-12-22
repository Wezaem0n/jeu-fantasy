class_name EcranNouvellePartie
extends Control
## L'écran Nouvelle partie (6.3) : 5 étapes, de haut en bas, puis « Commencer ».
## Il ne fait qu'afficher ModeleNouvellePartie et lui transmettre les clics.
## Construit en code, sans thème : l'habillage viendra avec les autres écrans.

signal partie_lancee(partie: Partie)
signal retour

const NOMS_CARACS := {"force": "Force", "dexterite": "Dextérité", "constitution": "Constitution",
	"intelligence": "Intelligence", "sagesse": "Sagesse", "charisme": "Charisme"}

var modele: ModeleNouvellePartie

var _champ_seed: LineEdit
var _champ_nom: LineEdit
var _choix_espece: OptionButton
var _choix_classe: OptionButton
var _boutons_series: Array[Button] = []
var _lignes_caracs: Dictionary = {}
var _apercu: Label
var _raison: Label
var _bouton_commencer: Button


func _ready() -> void:
	if modele == null:
		modele = ModeleNouvellePartie.new(Catalogue.depuis_dossier())
	_construire()
	modele.modifie.connect(_rafraichir)
	_rafraichir()


func _construire() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var defilement := ScrollContainer.new()
	defilement.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(defilement)
	var marges := MarginContainer.new()
	marges.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for cote in ["left", "right", "top", "bottom"]:
		marges.add_theme_constant_override("margin_" + cote, 24)
	defilement.add_child(marges)
	var colonne := VBoxContainer.new()
	colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne.add_theme_constant_override("separation", 12)
	marges.add_child(colonne)

	colonne.add_child(_titre("Nouvelle partie", 28))

	# 1. Mode de jeu : seul le Monde ouvert existe en V1.
	colonne.add_child(_titre("1. Mode de jeu", 18))
	var modes := HBoxContainer.new()
	for texte in ["Monde ouvert", "Survie entre amis (plus tard)", "1 contre 1 (plus tard)"]:
		var bouton := Button.new()
		bouton.text = texte
		bouton.toggle_mode = true
		bouton.button_pressed = texte == "Monde ouvert"
		bouton.disabled = texte != "Monde ouvert"
		modes.add_child(bouton)
	colonne.add_child(modes)
	var case_nomade := CheckBox.new()
	case_nomade.text = "Partir sans ville (nomade) : un feu de camp la fondera plus tard"
	case_nomade.button_pressed = modele.nomade
	case_nomade.toggled.connect(modele.changer_nomade)
	colonne.add_child(case_nomade)

	# 2. Seed.
	colonne.add_child(_titre("2. Seed du monde", 18))
	var ligne_seed := HBoxContainer.new()
	_champ_seed = LineEdit.new()
	_champ_seed.custom_minimum_size.x = 200
	_champ_seed.tooltip_text = "Un code, un nombre ou un mot : la même seed donne toujours le même monde."
	_champ_seed.text_submitted.connect(func(texte: String) -> void: modele.taper_seed(texte))
	_champ_seed.focus_exited.connect(func() -> void: modele.taper_seed(_champ_seed.text))
	ligne_seed.add_child(_champ_seed)
	ligne_seed.add_child(_bouton("Autre seed", modele.nouvelle_seed))
	ligne_seed.add_child(_bouton("Copier", func() -> void: DisplayServer.clipboard_set(modele.code_seed())))
	colonne.add_child(ligne_seed)

	# 3. Mode de sauvegarde : attend la décision D1.
	colonne.add_child(_titre("3. Sauvegarde", 18))
	colonne.add_child(_texte("Une seule sauvegarde, réécrite en continu. Le choix d'un mode Récit dépend d'une décision encore ouverte."))

	# 4. Héros.
	colonne.add_child(_titre("4. Héros", 18))
	var grille := GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 16)
	grille.add_child(_etiquette("Nom"))
	_champ_nom = LineEdit.new()
	_champ_nom.max_length = CreationHeros.LONGUEUR_MAX_NOM
	_champ_nom.placeholder_text = "Nom du héros"
	_champ_nom.custom_minimum_size.x = 260
	_champ_nom.text_changed.connect(modele.changer_nom)
	grille.add_child(_champ_nom)
	grille.add_child(_etiquette("Espèce"))
	_choix_espece = _liste(CreationHeros.ESPECES_J1, modele.changer_espece)
	grille.add_child(_choix_espece)
	grille.add_child(_etiquette("Classe"))
	_choix_classe = _liste(CreationHeros.CLASSES_J1, modele.changer_classe)
	grille.add_child(_choix_classe)
	colonne.add_child(grille)

	colonne.add_child(_texte("Caractéristiques : la seed tire 3 séries en 4d6, en gardant les 3 meilleurs dés. Garde une série, puis déplace les valeurs."))
	var ligne_series := HBoxContainer.new()
	for numero in CreationHeros.NOMBRE_DE_SERIES:
		var bouton := Button.new()
		bouton.toggle_mode = true
		bouton.pressed.connect(modele.choisir_serie.bind(numero))
		_boutons_series.append(bouton)
		ligne_series.add_child(bouton)
	colonne.add_child(ligne_series)

	var tableau := GridContainer.new()
	tableau.columns = 4
	tableau.add_theme_constant_override("h_separation", 16)
	for i in Personnage.CARACTERISTIQUES.size():
		var carac := Personnage.CARACTERISTIQUES[i]
		tableau.add_child(_etiquette(NOMS_CARACS[carac]))
		var valeur := _etiquette("")
		valeur.custom_minimum_size.x = 220
		tableau.add_child(valeur)
		var monter := _bouton("▲", modele.echanger.bind(carac, Personnage.CARACTERISTIQUES[i - 1]))
		monter.disabled = i == 0
		monter.tooltip_text = "Échanger avec la caractéristique du dessus"
		tableau.add_child(monter)
		var descendre := _bouton("▼", modele.echanger.bind(carac, Personnage.CARACTERISTIQUES[mini(i + 1, 5)]))
		descendre.disabled = i == Personnage.CARACTERISTIQUES.size() - 1
		descendre.tooltip_text = "Échanger avec la caractéristique du dessous"
		tableau.add_child(descendre)
		_lignes_caracs[carac] = valeur
	colonne.add_child(tableau)
	_apercu = _texte("")
	colonne.add_child(_apercu)

	# 5. Résumé et lancement.
	colonne.add_child(_titre("5. Commencer", 18))
	colonne.add_child(_texte("Rien de tout cela ne pourra changer pendant la partie."))
	var ligne_fin := HBoxContainer.new()
	ligne_fin.add_child(_bouton("Retour", func() -> void: retour.emit()))
	_bouton_commencer = _bouton("Commencer", _commencer)
	ligne_fin.add_child(_bouton_commencer)
	colonne.add_child(ligne_fin)
	_raison = _texte("")
	colonne.add_child(_raison)


func _rafraichir() -> void:
	if not _champ_seed.has_focus():
		_champ_seed.text = modele.code_seed()
	if not _champ_nom.has_focus() and _champ_nom.text != modele.nom:
		_champ_nom.text = modele.nom
	_selectionner(_choix_espece, modele.espece)
	_selectionner(_choix_classe, modele.classe)
	var series := modele.series()
	for numero in _boutons_series.size():
		_boutons_series[numero].text = "Série %d : %s" % [numero + 1, ", ".join((series[numero] as Array).map(str))]
		_boutons_series[numero].set_pressed_no_signal(numero == modele.serie)
	var heros := modele.apercu()
	for carac: String in _lignes_caracs:
		var tiree := modele.valeur_tiree(carac)
		var bonus := modele.bonus_espece(carac)
		var total := tiree + bonus
		var modif := Personnage.modificateur_de(total)
		(_lignes_caracs[carac] as Label).text = ("%d + %d = %d (%+d)" % [tiree, bonus, total, modif]) if bonus \
			else ("%d (%+d)" % [total, modif])
	_apercu.text = "Points de vie au niveau 1 : %d" % heros.pv_max if heros else ""
	var raison := modele.raison()
	_raison.text = raison
	_bouton_commencer.disabled = not raison.is_empty()


func _commencer() -> void:
	# Créer le monde prend quelques secondes : on le dit avant de commencer.
	_bouton_commencer.disabled = true
	var voile := ColorRect.new()
	voile.color = Color(0.05, 0.05, 0.08, 0.92)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	var texte := Label.new()
	texte.text = "Création du monde… (quelques secondes)"
	texte.add_theme_font_size_override("font_size", 26)
	texte.set_anchors_preset(Control.PRESET_CENTER)
	texte.grow_horizontal = Control.GROW_DIRECTION_BOTH
	texte.grow_vertical = Control.GROW_DIRECTION_BOTH
	voile.add_child(texte)
	add_child(voile)
	await get_tree().process_frame
	await get_tree().process_frame
	var partie := modele.lancer()
	if partie:
		partie_lancee.emit(partie)
	else:
		voile.queue_free()
		_raison.text = "La partie n'a pas pu être créée : %s" % modele.raison()
		_bouton_commencer.disabled = false


func _titre(texte: String, taille: int) -> Label:
	var etiquette := _texte(texte)
	etiquette.add_theme_font_size_override("font_size", taille)
	return etiquette


func _texte(texte: String) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return etiquette


## Un texte court sur une ligne (dans les grilles, un texte qui passe à la ligne
## n'a aucune largeur et s'affiche lettre par lettre).
func _etiquette(texte: String) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	return etiquette


func _selectionner(liste: OptionButton, id: StringName) -> void:
	for index in liste.item_count:
		if liste.get_item_metadata(index) == id and liste.selected != index:
			liste.select(index)


func _bouton(texte: String, action: Callable) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.pressed.connect(action)
	return bouton


func _liste(ids: Array[StringName], action: Callable) -> OptionButton:
	var liste := OptionButton.new()
	for id in ids:
		var fiche := modele.catalogue.fiche(id)
		liste.add_item(fiche.nom if fiche else String(id))
		liste.set_item_metadata(liste.item_count - 1, id)
	liste.item_selected.connect(func(index: int) -> void: action.call(liste.get_item_metadata(index)))
	return liste
