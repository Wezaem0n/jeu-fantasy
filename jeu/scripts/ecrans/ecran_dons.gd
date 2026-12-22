class_name EcranDons
extends Control
## Le choix des dons de palier (fil [03], Proposé (provisoire)) : pour chaque personnage qui a un
## palier atteint sans don, les 3 dons du plus bas de ces paliers, chacun avec un bouton
## par caractéristique qu'il peut monter. Les dons qui demandent un second choix (compétence,
## sauvegarde, type de dégâts, faction) le prennent dans un menu. Donne OrdreChoisirDon.

signal ferme()

## Les seconds choix proposés, selon le champ « option » du don.
const OPTIONS: Dictionary = {
	"sauvegarde": ["force", "dexterite", "constitution", "intelligence", "sagesse", "charisme"],
	"competence": ["Acrobaties", "Arcanes", "Athlétisme", "Discrétion", "Dressage", "Escamotage", "Histoire",
		"Intimidation", "Investigation", "Médecine", "Nature", "Perception", "Perspicacité", "Persuasion",
		"Religion", "Représentation", "Survie", "Tromperie"],
	"type_de_degats": ["acide", "contondant", "feu", "foudre", "froid", "necrotique", "perforant", "poison", "psychique", "radiant", "tonnerre", "tranchant", "force"],
}
const NOMS_CARACS: Dictionary = {"force": "Force", "dexterite": "Dextérité", "constitution": "Constitution",
	"intelligence": "Intelligence", "sagesse": "Sagesse", "charisme": "Charisme"}

var partie: Partie
var message: String = ""
## Le second choix en cours, par id de don.
var options_choisies: Dictionary = {}

var _liste: VBoxContainer
var _message: Label


func ouvrir(partie_en_cours: Partie) -> void:
	partie = partie_en_cours
	if _liste == null:
		_construire()
	_rafraichir()


## Les personnages qui ont un don à choisir, et le palier proposé : [{personnage, palier}].
func a_choisir() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for p in partie.groupe:
		var paliers := DonsPalier.paliers_a_choisir(p, partie.reglages)
		if not paliers.is_empty():
			liste.append({"personnage": p, "palier": paliers[0]})
	return liste


## Les seconds choix possibles d'un don (compétences D&D, sauvegardes, types de dégâts,
## factions de l'app).
func options_du_don(don: Dictionary) -> Array[String]:
	var liste: Array[String] = []
	var genre := str(don.get("option", ""))
	if OPTIONS.has(genre):
		liste.assign(OPTIONS[genre])
	elif genre == "faction":
		for fiche in partie.catalogue.categorie(&"factions"):
			liste.append(String(fiche.identifiant))
	return liste


func choisir(id_personnage: String, id_don: String, caracteristique: String, option: String = "") -> String:
	var raison := partie.executer(OrdreChoisirDon.new(id_personnage, id_don, caracteristique, option))
	message = raison if not raison.is_empty() else "Don choisi."
	if _message:
		_message.text = message
	_rafraichir()
	return raison


func _ready() -> void:
	if _liste == null:
		_construire()
	# Seulement lancé seul (scène d'essai, posé à la racine) : sinon l'écran attend ouvrir(),
	# et une partie d'essai coûterait une seconde à chaque ouverture.
	if partie == null and get_parent() == get_tree().root:
		var essai := Partie.lancer(Lancement.new(2024, {"nom": "Aldric", "espece": "especes-humain",
			"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), Catalogue.depuis_dossier())
		essai.groupe[0].xp = Progression.xp_pour_niveau(10)
		Progression.appliquer(essai.groupe[0], essai.hasard.seed_partie, essai.catalogue)
		ouvrir(essai)


func _construire() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fond := ColorRect.new()
	fond.color = Color(0.12, 0.12, 0.14)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var marges := MarginContainer.new()
	marges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for cote in ["left", "right", "top", "bottom"]:
		marges.add_theme_constant_override("margin_" + cote, 24)
	add_child(marges)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	marges.add_child(colonne)
	var entete := HBoxContainer.new()
	colonne.add_child(entete)
	var titre := Label.new()
	titre.text = "Dons de palier"
	titre.add_theme_font_size_override("font_size", 24)
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entete.add_child(titre)
	var fermer := Button.new()
	fermer.text = "Fermer"
	fermer.pressed.connect(func() -> void: ferme.emit())
	entete.add_child(fermer)
	var aide := Label.new()
	aide.text = "Aux niveaux 10, 20… 100, chaque personnage choisit un don : +1 à une caractéristique (20 au plus) et un petit effet. Un don pris ne se reprend pas."
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(aide)
	_message = Label.new()
	_message.add_theme_color_override("font_color", Color(1, 0.75, 0.4))
	colonne.add_child(_message)
	_liste = VBoxContainer.new()
	_liste.add_theme_constant_override("separation", 12)
	colonne.add_child(_liste)


func _rafraichir() -> void:
	if _liste == null or partie == null:
		return
	for enfant in _liste.get_children():
		enfant.queue_free()
	var attente := a_choisir()
	if attente.is_empty():
		var rien := Label.new()
		rien.text = "Aucun don à choisir pour l'instant."
		_liste.add_child(rien)
	for ligne_attente in attente:
		var p: Personnage = ligne_attente["personnage"]
		var pal := DonsPalier.palier(int(ligne_attente["palier"]))
		var entete := Label.new()
		entete.text = "%s, niveau %d : palier %d « %s »" % [p.nom, p.niveau, int(pal["niveau"]), pal["titre"]]
		entete.add_theme_font_size_override("font_size", 18)
		_liste.add_child(entete)
		for don: Dictionary in pal["dons"]:
			_liste.add_child(_ligne_don(p, don))


func _ligne_don(p: Personnage, don: Dictionary) -> VBoxContainer:
	var boite := VBoxContainer.new()
	var texte := Label.new()
	texte.text = "%s (%s) : %s" % [don["nom"], don["caracteristique"], don["effet"]]
	texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boite.add_child(texte)
	var boutons := HFlowContainer.new()
	boite.add_child(boutons)
	var id_don := str(don["id"])
	var options := options_du_don(don)
	if not options.is_empty():
		var menu := OptionButton.new()
		for o in options:
			var fiche := partie.catalogue.fiche(StringName(o)) if partie.catalogue.a(StringName(o)) else null
			menu.add_item(fiche.nom if fiche else NOMS_CARACS.get(o, o))
		options_choisies[id_don] = options[0]
		menu.item_selected.connect(func(i: int) -> void: options_choisies[id_don] = options[i])
		boutons.add_child(menu)
	for carac in DonsPalier.caracteristiques_possibles(p, don, partie.catalogue):
		var bouton := Button.new()
		bouton.text = "+1 %s (%d)" % [NOMS_CARACS.get(carac, carac), int(p.caracteristiques.get(carac, 10))]
		bouton.disabled = not DonsPalier.raison_choisir(p, id_don, carac, "x" if not options.is_empty() else "", partie.catalogue).is_empty()
		var qui := p.identifiant
		bouton.pressed.connect(func() -> void: choisir(qui, id_don, carac, str(options_choisies.get(id_don, ""))))
		boutons.add_child(bouton)
	return boite
