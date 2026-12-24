class_name EcranNouvellePartie
extends Control
## L'écran Nouvelle partie, d'après les maquettes du 22 déc. dans le style « la table de
## la taverne » : 4 étapes (ta classe, ton peuple, tes dés, le départ), la fiche du héros
## punaisée à gauche qui se remplit au fil des choix, l'aubergiste qui commente en bas,
## « Retour » et l'étape suivante.
## Il ne fait qu'afficher ModeleNouvellePartie et lui transmettre les clics ; tout
## l'habillage vient de ThemeJeu, les textes de [04] (TextesPriseEnMain).

signal partie_lancee(partie: Partie)
signal retour

const ETAPES := ["Ta classe", "Ton peuple", "Tes dés", "Le départ"]
const TITRES := ["Qui pousse la porte ?", "D'où viens-tu ?", "Lance les dés !", "Où commence l'histoire ?"]
const SUITES := ["Choisir mon peuple", "Lancer mes dés", "Choisir mon départ", "Pousser la porte"]
const NOMS_CARACS := {"force": "Force", "dexterite": "Dextérité", "constitution": "Constitution",
	"intelligence": "Intelligence", "sagesse": "Sagesse", "charisme": "Charisme"}
const COURTS := {"force": "For", "dexterite": "Dex", "constitution": "Con",
	"intelligence": "Int", "sagesse": "Sag", "charisme": "Cha"}
const AIDES := {"force": "Frapper au corps à corps", "dexterite": "Viser, esquiver",
	"constitution": "Points de vie", "intelligence": "Magie savante", "sagesse": "Soins, perception",
	"charisme": "Parler, négocier"}
## Une phrase d'accroche par classe (maquettes) ; la description vient de [04].
const ACCROCHES := {
	&"classes-guerrier": "Solide, simple, toujours devant.",
	&"classes-magicien": "Fragile, mais ses sorts changent un combat.",
	&"classes-roublard": "Discret, précis, jamais là où on l'attend.",
	&"classes-clerc": "Protège, soigne et tient la ligne.",
	&"classes-rodeur": "Le meilleur archer du départ.",
	&"classes-occultiste-warlock": "Un pacte, peu de sorts, beaucoup de dégâts.",
}
## Le buste de chaque classe (images/interface/taverne/bustes/).
const BUSTES := {
	&"classes-guerrier": "guerrier", &"classes-magicien": "magicien", &"classes-roublard": "roublard",
	&"classes-clerc": "clerc", &"classes-rodeur": "rodeur", &"classes-occultiste-warlock": "occultiste",
}
## L'icône des atouts qui n'ont pas la leur (clé du nom -> icône).
const ICONES_ATOUTS := {
	"solide": "atout_la_meilleure_armure_du_depart", "maitrise_des_armes": "atout_toutes_les_armes",
	"fougue": "atout_recharge_rapide", "sorts": "atout_projectile_magique", "restauration_arcanique": "objet_grimoire",
	"fragile": "carac_constitution", "archer": "atout_tir_a_distance", "esquive": "carac_dexterite",
	"bien_arme": "objet_bouclier", "ennemi_jure": "atout_marque_du_chasseur", "attaque_supplementaire": "atout_arc_long",
	"magie_de_pacte": "atout_malefice", "benediction_du_tenebreux": "atout_un_peu_de_soin",
}
const CLASSE_CONSEILLEE := &"classes-guerrier"
## Durée de l'animation des dés (secondes) et nombre de faces montrées avant les vraies.
const DUREE_ROULEMENT := 0.7
const IMAGES_ROULEMENT := 10

var modele: ModeleNouvellePartie

var _titre: Label
var _etapes: HBoxContainer
var _contenu: MarginContainer
var _champ_nom: LineEdit
var _resume: Label
var _boite_buste: CenterContainer
var _vie: Label
var _defense: Label
var _mini_caracs: Dictionary = {}
var _replique: Label
var _aubergiste: TextureRect
var _bouton_retour: Button
var _bouton_suite: Button
var _raison: Label
## Étape 2 : les dés en train de rouler (vide quand ils sont posés).
var _roulement: Array = []
var _faces_des: Array = []
var _totaux_des: Array[Label] = []
## Caractéristique choisie pour un échange, "" sinon.
var _a_echanger: String = ""
var _champ_seed: LineEdit
var _construit_pour: int = -1


func _ready() -> void:
	if modele == null:
		modele = ModeleNouvellePartie.new(Catalogue.depuis_dossier())
	_construire()
	modele.modifie.connect(_rafraichir)
	_rafraichir()


func _construire() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ThemeJeu.fond())
	var marges := ThemeJeu.marges(48, 14, 48, 0)
	marges.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(marges)
	var page := ThemeJeu.colonne(8)
	marges.add_child(page)

	var haut := ThemeJeu.ligne(16)
	haut.custom_minimum_size.y = 84
	_titre = ThemeJeu.titre("", 56)
	haut.add_child(_titre)
	var espace := Control.new()
	espace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	haut.add_child(espace)
	_etapes = ThemeJeu.ligne(14)
	_etapes.alignment = BoxContainer.ALIGNMENT_END
	haut.add_child(_etapes)
	page.add_child(haut)

	var corps := ThemeJeu.ligne(34)
	corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(corps)
	corps.add_child(_fiche_du_heros())
	_contenu = MarginContainer.new()
	_contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contenu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corps.add_child(_contenu)
	page.add_child(_bas_de_page())


## La fiche punaisée à gauche : buste, nom, résumé, vie, défense et les 6 caractéristiques.
func _fiche_du_heros() -> Control:
	var feuille := ThemeJeu.boite()
	var col := ThemeJeu.colonne(6)
	feuille.add_child(col)
	_boite_buste = CenterContainer.new()
	col.add_child(_boite_buste)
	_champ_nom = LineEdit.new()
	_champ_nom.max_length = CreationHeros.LONGUEUR_MAX_NOM
	_champ_nom.placeholder_text = "Écris un nom"
	_champ_nom.tooltip_text = "Le nom de ton héros : clique pour le changer."
	_champ_nom.add_theme_font_override("font", ThemeJeu.police_manuscrite())
	_champ_nom.add_theme_font_size_override("font_size", 40)
	_champ_nom.add_theme_color_override("font_color", ThemeJeu.TEXTE)
	_champ_nom.add_theme_color_override("font_placeholder_color", Color(ThemeJeu.TEXTE_DOUX, 0.6))
	_champ_nom.add_theme_color_override("caret_color", ThemeJeu.TITRE)
	var souligne := ThemeJeu.cadre(Color.TRANSPARENT, ThemeJeu.TEXTE_DOUX, 0, 0, 2.0)
	souligne.border_width_bottom = 2
	for etat in ["normal", "focus", "read_only"]:
		_champ_nom.add_theme_stylebox_override(etat, souligne)
	_champ_nom.text_changed.connect(modele.changer_nom)
	col.add_child(_champ_nom)
	_resume = ThemeJeu.texte("", 18, ThemeJeu.TEXTE, true)
	col.add_child(_resume)
	var deux := ThemeJeu.ligne(10)
	_vie = _chiffre_de_fiche(deux, "carac_constitution", "Vie", ThemeJeu.MAL)
	deux.add_child(Control.new())
	_defense = _chiffre_de_fiche(deux, "objet_bouclier", "Défense", ThemeJeu.TEXTE)
	col.add_child(deux)
	var grille := ThemeJeu.ligne(0)
	for carac in Personnage.CARACTERISTIQUES:
		var c := ThemeJeu.colonne(0)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var court := ThemeJeu.texte(COURTS[carac], 17, ThemeJeu.TEXTE, true)
		court.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(court)
		var valeur := ThemeJeu.manuscrit("?", 32, ThemeJeu.TITRE)
		valeur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(valeur)
		grille.add_child(c)
		_mini_caracs[carac] = valeur
	col.add_child(grille)
	# Posée de travers sur la table, avec sa punaise.
	var support := ThemeJeu.poser_de_travers(feuille, ThemeJeu.ROTATIONS_FEUILLES[0], false, Vector2(360, 0))
	support.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	feuille.mouse_filter = Control.MOUSE_FILTER_PASS
	var pointe := ThemeJeu.punaise()
	pointe.position = Vector2(158, -14)
	support.add_child(pointe)
	return support


func _chiffre_de_fiche(parent: Control, nom_icone: String, legende: String, couleur: Color) -> Label:
	var l := ThemeJeu.ligne(8)
	var ic := ThemeJeu.icone(nom_icone, 30, couleur)
	if ic:
		l.add_child(ic)
	l.add_child(ThemeJeu.texte(legende, 19, ThemeJeu.TEXTE, true))
	var chiffre := ThemeJeu.chiffre("?", 26, ThemeJeu.TEXTE)
	l.add_child(chiffre)
	parent.add_child(l)
	return chiffre


## En bas : l'aubergiste et sa bulle, la raison qui bloque, Retour et l'étape suivante.
func _bas_de_page() -> Control:
	var bas := ThemeJeu.ligne(20)
	bas.custom_minimum_size.y = 168
	# L'aubergiste dépasse vers le haut, comme penché sur la table.
	var place := Control.new()
	place.custom_minimum_size = Vector2(230, 168)
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var buste := TextureRect.new()
	_aubergiste = buste
	buste.texture = ThemeJeu.texture_aubergiste()
	buste.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	buste.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	buste.position = Vector2(-10, -40)
	buste.size = Vector2(240, 220)
	buste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.add_child(buste)
	bas.add_child(place)
	var bulle := ThemeJeu.boite()
	bulle.custom_minimum_size = Vector2(600, 0)
	bulle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_replique = ThemeJeu.manuscrit("", 26, ThemeJeu.TEXTE)
	_replique.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bulle.add_child(_replique)
	bas.add_child(bulle)
	var colonne_droite := ThemeJeu.colonne(4)
	colonne_droite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne_droite.alignment = BoxContainer.ALIGNMENT_CENTER
	_raison = ThemeJeu.paragraphe("", 18, ThemeJeu.TITRE_SUR_BOIS)
	_raison.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	colonne_droite.add_child(_raison)
	var boutons := ThemeJeu.ligne(18)
	boutons.alignment = BoxContainer.ALIGNMENT_END
	_bouton_retour = ThemeJeu.bouton("Retour")
	_bouton_retour.custom_minimum_size.x = 110
	_bouton_retour.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bouton_retour.pressed.connect(_retour)
	boutons.add_child(_bouton_retour)
	_bouton_suite = ThemeJeu.bouton_principal("")
	_bouton_suite.custom_minimum_size.x = 330
	_bouton_suite.pressed.connect(_suite)
	boutons.add_child(_bouton_suite)
	colonne_droite.add_child(boutons)
	bas.add_child(colonne_droite)
	return bas


# --- Rafraîchir ------------------------------------------------------------------------

func _rafraichir() -> void:
	_titre.text = TITRES[modele.etape]
	_rafraichir_etapes()
	_rafraichir_fiche()
	if _construit_pour != modele.etape:
		_construire_etape()
	else:
		_mettre_a_jour_etape()
	_bouton_retour.text = "Menu" if modele.etape == 0 else "Retour"
	_bouton_suite.text = SUITES[modele.etape]
	var bloque := _raison_de_bloquer()
	_bouton_suite.disabled = not bloque.is_empty()
	_raison.text = bloque
	var somme := -1
	if modele.lancers_faits > 0:
		somme = 0
		for v in modele.series()[modele.serie]:
			somme += int(v)
	_replique.text = TextesPriseEnMain.replique_creation(modele.etape, modele.classe, modele.espece, somme, modele.nomade)
	_aubergiste.texture = ThemeJeu.texture_aubergiste(TextesPriseEnMain.humeur_creation(modele.etape, somme))


## Ce qui empêche de passer à l'étape suivante ("" : rien).
func _raison_de_bloquer() -> String:
	if modele.etape == 2 and modele.lancers_faits == 0:
		return "Lance d'abord tes dés."
	if modele.etape == 3:
		var raison := modele.raison()
		if not raison.is_empty() and str(modele.choix_heros()["nom"]).is_empty():
			return "Écris le nom de ton héros, sur sa fiche."
		return raison
	return ""


## Les 4 étapes en haut à droite : des jetons numérotés, doré pour l'étape en cours.
func _rafraichir_etapes() -> void:
	for enfant in _etapes.get_children():
		enfant.queue_free()
	for i in ETAPES.size():
		var actuelle := i == modele.etape
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		# On peut revenir à une étape déjà vue, pas sauter les dés.
		b.disabled = i > modele.etape and not (i == 3 and modele.lancers_faits > 0) and i != modele.etape + 1
		b.pressed.connect(func() -> void: _aller_a(i))
		var l := ThemeJeu.ligne(8)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var j := ThemeJeu.jeton(44, actuelle)
		var numero := ThemeJeu.chiffre(str(i + 1), 22, ThemeJeu.TEXTE if actuelle else ThemeJeu.SUR_BOIS)
		numero.set_anchors_preset(Control.PRESET_FULL_RECT)
		numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		j.add_child(numero)
		l.add_child(j)
		var nom := ThemeJeu.texte(ETAPES[i], 19, ThemeJeu.SUR_BOIS if actuelle else ThemeJeu.SUR_BOIS_DOUX, actuelle)
		nom.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(nom)
		b.add_child(l)
		b.custom_minimum_size = Vector2(l.get_combined_minimum_size().x, 48)
		b.modulate.a = 0.6 if b.disabled else 1.0
		_etapes.add_child(b)
		l.resized.connect(func() -> void: b.custom_minimum_size.x = l.get_combined_minimum_size().x)


func _rafraichir_fiche() -> void:
	if not _champ_nom.has_focus() and _champ_nom.text != modele.nom:
		_champ_nom.text = modele.nom
	var heros := modele.apercu()
	var espece := modele.catalogue.fiche(modele.espece)
	var classe := modele.catalogue.fiche(modele.classe)
	_resume.text = "%s, %s, niveau 1" % [espece.nom if espece else "?", _nom_court(classe.nom) if classe else "?"]
	for enfant in _boite_buste.get_children():
		enfant.queue_free()
	_boite_buste.add_child(_buste_du_heros(modele.espece, Vector2(296, 250)))
	var des_lances := modele.lancers_faits > 0
	_vie.text = str(heros.pv_max) if heros and des_lances else "?"
	_defense.text = str(modele.defense()) if heros else "?"
	for carac: String in _mini_caracs:
		(_mini_caracs[carac] as Label).text = str(_valeur(carac)) if des_lances else "?"


## Le buste du héros pour un peuple donné, sur la couleur de sa classe.
func _buste_du_heros(espece: StringName, taille: Vector2) -> Control:
	# Un seul buste de nain pour l'instant (comme dans les maquettes), quelle que soit la classe.
	var nom: String = "nain" if espece == &"especes-nain" else BUSTES.get(modele.classe, "")
	var secours: String = ImagesCombat.PORTRAITS_D_ESPECE.get("%s/%s" % [espece, modele.classe],
		ImagesCombat.PORTRAITS_DES_CLASSES.get(modele.classe, ""))
	return ThemeJeu.buste(nom, ThemeJeu.couleurs_classe(modele.classe), taille, secours)


func _valeur(carac: String) -> int:
	return modele.valeur_tiree(carac) + modele.bonus_espece(carac)


# --- Étapes ----------------------------------------------------------------------------

func _construire_etape() -> void:
	_construit_pour = modele.etape
	for enfant in _contenu.get_children():
		_contenu.remove_child(enfant)
		enfant.queue_free()
	_faces_des.clear()
	_totaux_des.clear()
	_champ_seed = null
	match modele.etape:
		0: _contenu.add_child(_etape_classe())
		1: _contenu.add_child(_etape_peuple())
		2: _contenu.add_child(_etape_des())
		3: _contenu.add_child(_etape_depart())


## Une étape déjà construite change (autre classe, autre lancer…) : on la refait,
## sauf pendant que les dés roulent ou que le joueur tape la seed.
func _mettre_a_jour_etape() -> void:
	if not _roulement.is_empty():
		return
	if _champ_seed and _champ_seed.has_focus():
		return
	_construit_pour = -1
	_construire_etape()


func _etape_classe() -> Control:
	var col := ThemeJeu.colonne(26)
	var cartes := ThemeJeu.ligne(14)
	var i := 0
	for id in CreationHeros.CLASSES_J1:
		var fiche := modele.catalogue.fiche(id)
		cartes.add_child(_carte_classe(id, _nom_court(fiche.nom if fiche else String(id)), i))
		i += 1
	col.add_child(cartes)

	var fiche := modele.catalogue.fiche(modele.classe)
	var textes := TextesPriseEnMain.fiche(modele.classe)
	var plateau: Array = ThemeJeu.plateau(ThemeJeu.couleurs_classe(modele.classe))
	(plateau[0] as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var dedans := ThemeJeu.colonne(6)
	(plateau[1] as Control).add_child(dedans)
	var tete := ThemeJeu.ligne(12)
	var nom := ThemeJeu.titre("%s. %s" % [_nom_court(fiche.nom) if fiche else "", ACCROCHES.get(modele.classe, "")], 34)
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nom.tooltip_text = str(textes.get("role", ""))
	nom.mouse_filter = Control.MOUSE_FILTER_PASS
	tete.add_child(nom)
	if modele.classe == CLASSE_CONSEILLEE:
		tete.add_child(_badge("Conseillé pour débuter"))
	dedans.add_child(tete)
	dedans.add_child(ThemeJeu.paragraphe(str(textes.get("ambiance", "")), 19, ThemeJeu.SUR_BOIS))
	var deux := ThemeJeu.ligne(30)
	deux.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var atouts := ThemeJeu.colonne(10)
	atouts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	atouts.size_flags_stretch_ratio = 1.4
	for a in TextesPriseEnMain.atouts(modele.classe):
		atouts.add_child(_ligne_atout(a))
	deux.add_child(atouts)
	deux.add_child(_affaires(str(textes.get("equipement", ""))))
	dedans.add_child(deux)
	col.add_child(plateau[0])
	return col


## Une carte de classe : buste sur la couleur de la classe et nom, posée de travers.
func _carte_classe(id: StringName, nom: String, rang: int) -> Control:
	var choisie := id == modele.classe
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = str(TextesPriseEnMain.fiche(id).get("role", ""))
	ThemeJeu.styler_carte(b, choisie)
	b.pressed.connect(func() -> void: modele.changer_classe(id))
	var c := ThemeJeu.colonne(4)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_left = 12
	c.offset_top = 12
	c.offset_right = -12
	c.offset_bottom = -8
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var image := ThemeJeu.buste(BUSTES.get(id, ""), ThemeJeu.couleurs_classe(id), Vector2(0, 0),
		ImagesCombat.PORTRAITS_DES_CLASSES.get(id, ""))
	image.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.add_child(image)
	var l := ThemeJeu.titre(nom, 28, ThemeJeu.TEXTE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(l)
	b.add_child(c)
	return ThemeJeu.poser_de_travers(b, ThemeJeu.ROTATIONS_CARTES[rang % ThemeJeu.ROTATIONS_CARTES.size()],
		choisie, Vector2(150, 240))


## Un atout sur le plateau : jeton avec son icône, nom et explication.
func _ligne_atout(a: Dictionary) -> Control:
	var ligne := ThemeJeu.ligne(14)
	var cle := _cle(str(a["nom"]))
	var j := ThemeJeu.jeton_icone("atout_" + cle if ThemeJeu.texture_icone("atout_" + cle) else ICONES_ATOUTS.get(cle, "carac_force"), 52)
	j.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ligne.add_child(j)
	var c := ThemeJeu.colonne(0)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(ThemeJeu.texte(str(a["nom"]), 20, ThemeJeu.SUR_BOIS, true))
	if not str(a.get("texte", "")).is_empty():
		c.add_child(ThemeJeu.paragraphe(str(a["texte"]), 17, ThemeJeu.SUR_BOIS_DOUX))
	ligne.add_child(c)
	return ligne


## « Dans tes affaires » : l'équipement de départ en jetons.
func _affaires(equipement: String) -> Control:
	var col := ThemeJeu.colonne(10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(ThemeJeu.manuscrit("Dans tes affaires", 30, ThemeJeu.CHOISI))
	var grille := GridContainer.new()
	grille.columns = 3
	grille.add_theme_constant_override("h_separation", 14)
	grille.add_theme_constant_override("v_separation", 8)
	for morceau in equipement.trim_suffix(".").replace(" ; au sac : ", ", ").split(", "):
		var nom := _majuscule(morceau.strip_edges())
		if nom.is_empty():
			continue
		var objet := ThemeJeu.colonne(2)
		objet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var centre := CenterContainer.new()
		var icone := _icone_objet(nom)
		centre.add_child(ThemeJeu.jeton_icone(icone, 64) if not icone.is_empty() else ThemeJeu.jeton(64))
		objet.add_child(centre)
		var l := ThemeJeu.paragraphe(nom, 16, ThemeJeu.SUR_BOIS)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		objet.add_child(l)
		grille.add_child(objet)
	col.add_child(grille)
	return col


func _etape_peuple() -> Control:
	var cartes := ThemeJeu.ligne(34)
	var rang := 0
	for id in CreationHeros.ESPECES_J1:
		var fiche := modele.catalogue.fiche(id)
		var textes := TextesPriseEnMain.fiche(id)
		var choisie := id == modele.espece
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		ThemeJeu.styler_carte(b, choisie)
		b.pressed.connect(func() -> void: modele.changer_espece(id))
		var c := ThemeJeu.colonne(6)
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.offset_left = 16
		c.offset_top = 16
		c.offset_right = -16
		c.offset_bottom = -12
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(_buste_du_heros(id, Vector2(0, 210)))
		var nom := ThemeJeu.titre(fiche.nom if fiche else String(id), 44, ThemeJeu.TEXTE)
		nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(nom)
		for enfant in c.get_children():
			(enfant as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		var description := ThemeJeu.colonne(6)
		var ambiance := ThemeJeu.paragraphe(str(textes.get("ambiance", "")), 19, ThemeJeu.TEXTE)
		ambiance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		description.add_child(ambiance)
		for a in TextesPriseEnMain.atouts(id):
			description.add_child(ThemeJeu.pointilles())
			description.add_child(ThemeJeu.texte(str(a["nom"]), 19, ThemeJeu.TITRE, true))
			description.add_child(ThemeJeu.paragraphe(str(a.get("texte", "")), 17, ThemeJeu.TEXTE))
		c.add_child(ThemeJeu.defilement_de_carte(description))
		b.add_child(c)
		var support := ThemeJeu.poser_de_travers(b, -1.6 if rang == 0 else 1.6, choisie, Vector2(0, 560))
		if not choisie:
			b.scale = Vector2.ONE * 0.97
		cartes.add_child(support)
		rang += 1
	return cartes


func _etape_des() -> Control:
	var col := ThemeJeu.colonne(16)
	var tete := ThemeJeu.ligne(20)
	tete.add_child(ThemeJeu.paragraphe("Pour chaque valeur, tu lances 4 dés et le plus faible ne compte pas. "
		+ "Tu as 3 lancers, puis tu gardes celui que tu préfères.", 19, ThemeJeu.SUR_BOIS))
	var restants := CreationHeros.NOMBRE_DE_SERIES - modele.lancers_faits
	var lancer := ThemeJeu.bouton_principal(["Lancer les dés", "Relancer (2 restants)", "Relancer (dernier)",
		"Plus de lancer"][modele.lancers_faits], 26)
	lancer.custom_minimum_size.x = 320
	lancer.icon = ThemeJeu.texture_icone("de_5")
	lancer.expand_icon = false
	lancer.add_theme_constant_override("icon_max_width", 34)
	lancer.disabled = restants <= 0
	lancer.pressed.connect(_lancer)
	tete.add_child(lancer)
	col.add_child(tete)

	# Le tapis : les 6 groupes de 4 dés, et la valeur gardée sous chacun.
	var plateau: Array = ThemeJeu.plateau(ThemeJeu.TAPIS)
	var groupes := ThemeJeu.ligne(0)
	for i in CreationHeros.VALEURS_PAR_SERIE:
		var g := ThemeJeu.colonne(4)
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var centre := CenterContainer.new()
		var grille := GridContainer.new()
		grille.columns = 2
		grille.add_theme_constant_override("h_separation", 12)
		grille.add_theme_constant_override("v_separation", 12)
		var faces: Array = []
		for j in 4:
			var de := TextureRect.new()
			de.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			de.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			de.custom_minimum_size = Vector2(54, 54)
			de.pivot_offset = Vector2(27, 27)
			grille.add_child(de)
			faces.append(de)
		_faces_des.append(faces)
		centre.add_child(grille)
		g.add_child(centre)
		var total := ThemeJeu.chiffre("?", 40, ThemeJeu.TITRE_SUR_BOIS)
		total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.add_child(total)
		_totaux_des.append(total)
		groupes.add_child(g)
	(plateau[1] as Control).add_child(groupes)
	col.add_child(plateau[0])
	_poser_les_des(modele.serie if modele.lancers_faits > 0 else -1)

	# Les 3 lancers : on garde celui qu'on veut.
	var lancers := ThemeJeu.ligne(20)
	var series := modele.series()
	for i in CreationHeros.NOMBRE_DE_SERIES:
		var fait := i < modele.lancers_faits
		var garde := fait and i == modele.serie
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 68
		b.disabled = not fait
		ThemeJeu.styler_carte(b, garde)
		b.pressed.connect(func() -> void: modele.choisir_serie(i))
		var dedans := ThemeJeu.ligne(10)
		dedans.set_anchors_preset(Control.PRESET_FULL_RECT)
		dedans.offset_left = 20
		dedans.offset_right = -20
		dedans.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var c := ThemeJeu.colonne(0)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.add_child(ThemeJeu.texte("Lancer %d" % (i + 1), 18, ThemeJeu.TEXTE, true))
		c.add_child(ThemeJeu.texte("Gardé" if garde else "Garder celui-ci" if fait else "Pas encore lancé", 17,
			ThemeJeu.TEXTE_DOUX))
		dedans.add_child(c)
		var valeurs := ThemeJeu.chiffre(" ".join((series[i] as Array).map(str)) if fait else "…", 22, ThemeJeu.TEXTE)
		valeurs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		valeurs.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		dedans.add_child(valeurs)
		b.add_child(dedans)
		lancers.add_child(b)
	col.add_child(lancers)

	# Les caractéristiques : déjà placées au mieux, un clic sur deux les échange.
	var classe := modele.catalogue.fiche(modele.classe)
	var conseil := RichTextLabel.new()
	conseil.bbcode_enabled = true
	conseil.fit_content = true
	conseil.scroll_active = false
	conseil.add_theme_font_size_override("normal_font_size", 19)
	conseil.add_theme_font_size_override("bold_font_size", 19)
	conseil.add_theme_color_override("default_color", ThemeJeu.SUR_BOIS)
	if modele.lancers_faits > 0:
		conseil.text = "Les meilleures valeurs sont déjà placées pour un %s. [b][color=#%s]Clique sur deux caractéristiques pour les échanger.[/color][/b]" \
			% [_nom_court(classe.nom).to_lower() if classe else "héros", ThemeJeu.CHOISI.to_html(false)]
	else:
		conseil.text = "Lance les dés : tes six valeurs apparaîtront ici."
	col.add_child(conseil)
	var caracs := ThemeJeu.ligne(14)
	var principale := str(classe.valeur("stat_principale", "force")) if classe else "force"
	for carac in Personnage.CARACTERISTIQUES:
		caracs.add_child(_carte_carac(carac, carac == principale))
	col.add_child(caracs)
	return col


func _carte_carac(carac: String, principale: bool) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 150
	b.disabled = modele.lancers_faits == 0
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ThemeJeu.styler_carte(b, principale or _a_echanger == carac)
	if _a_echanger == carac:
		# La caractéristique choisie pour l'échange : papier verdi.
		b.add_theme_stylebox_override("normal", ThemeJeu.cadre_image("carte_choisie", Color("#d6f0c0")))
		b.add_theme_stylebox_override("hover", ThemeJeu.cadre_image("carte_choisie", Color("#d6f0c0")))
	b.tooltip_text = "%s : %s" % [NOMS_CARACS[carac], AIDES[carac]]
	if modele.bonus_espece(carac):
		b.tooltip_text += "\nDont +%d de ton peuple." % modele.bonus_espece(carac)
	b.pressed.connect(func() -> void: _cliquer_carac(carac))
	var c := ThemeJeu.colonne(0)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lignes: Array[Label] = [ThemeJeu.texte(NOMS_CARACS[carac], 18, ThemeJeu.TEXTE, true)]
	if modele.lancers_faits > 0:
		var valeur := _valeur(carac)
		lignes.append(ThemeJeu.manuscrit(str(valeur), 44, ThemeJeu.TITRE))
		lignes.append(ThemeJeu.chiffre("%+d" % Personnage.modificateur_de(valeur), 17, ThemeJeu.TEXTE))
	else:
		lignes.append(ThemeJeu.manuscrit("?", 44, ThemeJeu.TEXTE_DOUX))
	lignes.append(ThemeJeu.texte(AIDES[carac], 15, ThemeJeu.TEXTE_DOUX))
	for etiquette in lignes:
		etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiquette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(etiquette)
	b.add_child(c)
	return b


func _etape_depart() -> Control:
	var col := ThemeJeu.colonne(22)
	var objectif := TextesPriseEnMain.objectif_de_depart(modele.nomade)
	col.add_child(_carte_depart("Dans ta ville", "Tu arrives dans un petit campement de 10 habitants qui compte sur toi. "
		+ "Tu as 500 pièces d'or, une auberge pour recruter et un marchand qui a déjà du travail à te donner.",
		"Conseillé pour une première partie", not modele.nomade, objectif if not modele.nomade else {},
		func() -> void: modele.changer_nomade(false)))
	col.add_child(_carte_depart("Sur les routes", "Pas de ville au départ. Tu pourras fonder la tienne plus tard, "
		+ "en allumant un feu de camp où tu veux.", "", modele.nomade, objectif if modele.nomade else {},
		func() -> void: modele.changer_nomade(true)))

	var bande := ThemeJeu.etiquette()
	var ligne := ThemeJeu.ligne(16)
	var legende := ThemeJeu.texte("Code du monde", 19, ThemeJeu.TEXTE, true)
	legende.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ligne.add_child(legende)
	_champ_seed = LineEdit.new()
	_champ_seed.text = modele.code_seed()
	_champ_seed.custom_minimum_size.x = 170
	_champ_seed.add_theme_font_override("font", ThemeJeu.police_chiffres())
	_champ_seed.add_theme_font_size_override("font_size", 26)
	_champ_seed.add_theme_color_override("font_color", ThemeJeu.TEXTE)
	_champ_seed.add_theme_color_override("caret_color", ThemeJeu.TITRE)
	var souligne := ThemeJeu.cadre(Color.TRANSPARENT, ThemeJeu.TITRE, 0, 0, 2.0)
	souligne.border_width_bottom = 2
	for etat in ["normal", "focus"]:
		_champ_seed.add_theme_stylebox_override(etat, souligne)
	_champ_seed.text_submitted.connect(func(texte: String) -> void: modele.taper_seed(texte))
	_champ_seed.focus_exited.connect(func() -> void: modele.taper_seed(_champ_seed.text))
	ligne.add_child(_champ_seed)
	var autre := ThemeJeu.bouton("Autre monde")
	autre.pressed.connect(modele.nouvelle_seed)
	ligne.add_child(autre)
	var copier := ThemeJeu.bouton("Copier")
	copier.pressed.connect(func() -> void: DisplayServer.clipboard_set(modele.code_seed()))
	ligne.add_child(copier)
	var explication := ThemeJeu.paragraphe("Le même code redonne le même monde et les mêmes dés. "
		+ "Changer de monde change aussi tes dés.", 17, ThemeJeu.TEXTE_DOUX)
	explication.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ligne.add_child(explication)
	bande.add_child(ligne)
	col.add_child(ThemeJeu.poser_de_travers(bande, -0.4, false, Vector2(0, 86)))
	return col


func _carte_depart(titre: String, description: String, conseil: String, choisie: bool, objectif: Dictionary,
		action: Callable) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ThemeJeu.styler_carte(b, choisie)
	b.pressed.connect(action)
	var c := ThemeJeu.colonne(8)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_left = 30
	c.offset_top = 20
	c.offset_right = -30
	c.offset_bottom = -16
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(ThemeJeu.titre(titre, 38, ThemeJeu.TITRE))
	c.add_child(ThemeJeu.paragraphe(description, 19, ThemeJeu.TEXTE))
	if not conseil.is_empty():
		c.add_child(ThemeJeu.manuscrit(conseil, 24, ThemeJeu.BIEN))
	if not objectif.is_empty():
		c.add_child(ThemeJeu.pointilles())
		c.add_child(ThemeJeu.texte("Ton premier objectif : " + str(objectif.get("titre", "")), 19, ThemeJeu.TITRE, true))
		c.add_child(ThemeJeu.paragraphe(str(objectif.get("texte", "")), 17, ThemeJeu.TEXTE))
	for enfant in c.get_children():
		(enfant as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(c)
	var hauteur := 300.0 if choisie else 170.0
	var support := ThemeJeu.poser_de_travers(b, 0.6 if choisie else -0.5, choisie, Vector2(0, hauteur))
	if choisie:
		# Une carte aussi large que la page : agrandie comme les autres, elle mordait sur le titre.
		b.scale = Vector2.ONE * 1.02
		b.offset_top = 0.0
		b.offset_bottom = 0.0
	return support


# --- Morceaux ---------------------------------------------------------------------------

## Une étiquette jaune épinglée (« Conseillé pour débuter »).
func _badge(contenu: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ThemeJeu.cadre(Color("#ffd86a"), ThemeJeu.CONTOUR, 4, 2, 6.0))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(ThemeJeu.manuscrit("  %s  " % contenu, 22, ThemeJeu.TEXTE))
	p.rotation_degrees = 1.5
	return p


## « Épée longue » -> « epee_longue ».
static func _cle(nom: String) -> String:
	var cle := nom.to_lower()
	for de_a in [["é", "e"], ["è", "e"], ["ê", "e"], ["â", "a"], ["à", "a"], ["ô", "o"], ["î", "i"], ["'", ""], ["’", ""]]:
		cle = cle.replace(de_a[0], de_a[1])
	return cle.replace(" ", "_")


## L'icône d'un objet de départ, d'après son nom (« Épée longue » -> objet_epee_longue).
static func _icone_objet(nom: String) -> String:
	var cle := _cle(nom)
	for nom_icone in ["objet_" + cle, "objet_" + cle.replace("armure_de_", "")]:
		if ThemeJeu.texture_icone(nom_icone):
			return nom_icone
	if cle.contains("fleche"):
		return "objet_arc_court"
	if cle.contains("outils"):
		return "objet_dague"
	return ""


## « Occultiste (Warlock) » -> « Occultiste ».
static func _nom_court(nom: String) -> String:
	return nom.get_slice(" (", 0)


static func _majuscule(contenu: String) -> String:
	return contenu.substr(0, 1).to_upper() + contenu.substr(1)


# --- Les dés ----------------------------------------------------------------------------

## Pose les dés d'une série (le plus faible de chaque groupe grisé), ou des dés vides (-1).
func _poser_les_des(numero_serie: int) -> void:
	var des := modele.des()
	for i in _faces_des.size():
		var groupe: Array = des[numero_serie][i] if numero_serie >= 0 else [6, 6, 6, 6]
		var plus_faible := -1
		if numero_serie >= 0:
			plus_faible = groupe.find(groupe.min())
		for j in 4:
			var de: TextureRect = _faces_des[i][j]
			de.texture = ThemeJeu.texture_icone("de_%d" % int(groupe[j]))
			de.rotation = 0.0
			de.modulate = Color(1, 1, 1, 0.25) if numero_serie < 0 else Color("#d8c7a0", 0.45) if j == plus_faible \
				else Color("#fff6e0")
		_totaux_des[i].text = str(CreationHeros.total_des(groupe)) if numero_serie >= 0 else "?"


## Fait rouler les dés un instant (faces au hasard de l'affichage, sans effet sur la
## partie), puis montre le lancer suivant, déjà tiré par la seed.
func _lancer() -> void:
	if not _roulement.is_empty() or modele.lancers_faits >= CreationHeros.NOMBRE_DE_SERIES:
		return
	_roulement = [true]
	Sons.jouer("des")
	_bouton_suite.disabled = true
	for image in IMAGES_ROULEMENT:
		for i in _faces_des.size():
			for j in 4:
				var de: TextureRect = _faces_des[i][j]
				# Ces faces ne comptent pour rien : ce n'est que l'animation.
				de.texture = ThemeJeu.texture_icone("de_%d" % ((image * 7 + i * 3 + j * 5 + modele.lancers_faits) % 6 + 1))
				de.rotation = deg_to_rad(float((image * 37 + i * 11 + j * 23) % 41) - 20.0)
				de.modulate = Color("#fff6e0")
			_totaux_des[i].text = "…"
		if not is_inside_tree():
			return
		await get_tree().create_timer(DUREE_ROULEMENT / IMAGES_ROULEMENT).timeout
	_roulement = []
	modele.lancer_les_des()


func _cliquer_carac(carac: String) -> void:
	if _a_echanger.is_empty():
		_a_echanger = carac
		_construit_pour = -1
		_rafraichir()
	else:
		var autre := _a_echanger
		_a_echanger = ""
		if autre == carac:
			_construit_pour = -1
			_rafraichir()
		else:
			modele.echanger(autre, carac)


# --- Navigation -------------------------------------------------------------------------

func _aller_a(numero: int) -> void:
	_a_echanger = ""
	modele.aller_a(numero)


func _retour() -> void:
	if modele.etape == 0:
		retour.emit()
	else:
		_aller_a(modele.etape - 1)


func _suite() -> void:
	if not _raison_de_bloquer().is_empty():
		return
	if modele.etape < 3:
		_aller_a(modele.etape + 1)
	else:
		_commencer()


func _commencer() -> void:
	# Créer le monde prend quelques secondes : on le dit avant de commencer.
	_bouton_suite.disabled = true
	var voile := ColorRect.new()
	voile.color = Color(ThemeJeu.BOIS, 0.96)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	var col := ThemeJeu.colonne(16)
	var titre := ThemeJeu.titre("Création du monde…", 52)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(titre)
	var conseils := TextesPriseEnMain.conseils_de_chargement()
	if not conseils.is_empty():
		var conseil := ThemeJeu.texte(str(conseils[modele.seed_partie % conseils.size()]), 20, ThemeJeu.SUR_BOIS)
		conseil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(conseil)
	centre.add_child(col)
	voile.add_child(centre)
	add_child(voile)
	await get_tree().process_frame
	await get_tree().process_frame
	var partie := modele.lancer()
	if partie:
		partie_lancee.emit(partie)
	else:
		voile.queue_free()
		_raison.text = "La partie n'a pas pu être créée : %s" % modele.raison()
		_bouton_suite.disabled = false
