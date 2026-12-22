class_name EcranNouvellePartie
extends Control
## L'écran Nouvelle partie, d'après les maquettes du 22 déc. (« Crée ton héros ») :
## 4 étapes (ta classe, ton peuple, tes dés, le départ), la fiche du héros à gauche
## qui se remplit au fil des choix, et en bas « Retour » et l'étape suivante.
## Il ne fait qu'afficher ModeleNouvellePartie et lui transmettre les clics ; tout
## l'habillage vient de ThemeJeu, les textes de [04] (TextesPriseEnMain).

signal partie_lancee(partie: Partie)
signal retour

const ETAPES := ["Ta classe", "Ton peuple", "Tes dés", "Le départ"]
const SUITES := ["Choisir mon peuple", "Lancer mes dés", "Choisir mon départ", "Commencer l'aventure"]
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
const CLASSE_CONSEILLEE := &"classes-guerrier"
## Durée de l'animation des dés (secondes) et nombre de faces montrées avant les vraies.
const DUREE_ROULEMENT := 0.7
const IMAGES_ROULEMENT := 10

var modele: ModeleNouvellePartie

var _etapes: HBoxContainer
var _contenu: MarginContainer
var _champ_nom: LineEdit
var _resume: Label
var _portrait: Control
var _boite_portrait: CenterContainer
var _vie: Label
var _defense: Label
var _mini_caracs: Dictionary = {}
var _bouton_retour: Button
var _bouton_suite: Button
var _raison: Label
## Étape 2 : les dés en train de rouler (null quand ils sont posés).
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
	var marges := ThemeJeu.marges(40, 24, 40, 28)
	marges.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(marges)
	var page := ThemeJeu.colonne(18)
	marges.add_child(page)

	var haut := ThemeJeu.ligne(16)
	haut.add_child(ThemeJeu.titre("Crée ton héros", 38))
	var espace := Control.new()
	espace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	haut.add_child(espace)
	_etapes = ThemeJeu.ligne(8)
	_etapes.alignment = BoxContainer.ALIGNMENT_END
	haut.add_child(_etapes)
	page.add_child(haut)

	var corps := ThemeJeu.ligne(24)
	corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(corps)
	corps.add_child(_fiche_du_heros())
	var droite := ThemeJeu.colonne(12)
	droite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corps.add_child(droite)
	_contenu = MarginContainer.new()
	_contenu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	droite.add_child(_contenu)
	var bas := ThemeJeu.ligne(14)
	bas.alignment = BoxContainer.ALIGNMENT_END
	_raison = ThemeJeu.texte("", 16, ThemeJeu.ROUGE)
	_raison.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_raison.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bas.add_child(_raison)
	_bouton_retour = ThemeJeu.bouton("Retour")
	_bouton_retour.custom_minimum_size.x = 110
	_bouton_retour.pressed.connect(_retour)
	bas.add_child(_bouton_retour)
	_bouton_suite = ThemeJeu.bouton_principal("")
	_bouton_suite.custom_minimum_size.x = 260
	_bouton_suite.pressed.connect(_suite)
	bas.add_child(_bouton_suite)
	droite.add_child(bas)


## La fiche à gauche : portrait, nom, résumé, vie, défense et les 6 caractéristiques.
func _fiche_du_heros() -> Control:
	var boite := ThemeJeu.boite(true)
	boite.custom_minimum_size.x = 300
	var col := ThemeJeu.colonne(10)
	boite.add_child(col)
	_boite_portrait = CenterContainer.new()
	col.add_child(_boite_portrait)
	col.add_child(ThemeJeu.texte("Nom du héros", 16, ThemeJeu.TEXTE_DOUX))
	_champ_nom = LineEdit.new()
	_champ_nom.max_length = CreationHeros.LONGUEUR_MAX_NOM
	_champ_nom.placeholder_text = "Écris un nom"
	_champ_nom.add_theme_font_override("font", ThemeJeu.police_titre())
	_champ_nom.add_theme_font_size_override("font_size", 24)
	_champ_nom.text_changed.connect(modele.changer_nom)
	col.add_child(_champ_nom)
	_resume = ThemeJeu.texte("", 16, ThemeJeu.TEXTE, true)
	_resume.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_resume)
	var deux := ThemeJeu.ligne(8)
	_vie = _case_chiffre(deux, "carac_constitution", "Vie", ThemeJeu.ROUGE)
	_defense = _case_chiffre(deux, "objet_bouclier", "Défense", ThemeJeu.CYAN)
	col.add_child(deux)
	var grille := GridContainer.new()
	grille.columns = 3
	grille.add_theme_constant_override("h_separation", 6)
	grille.add_theme_constant_override("v_separation", 6)
	for carac in Personnage.CARACTERISTIQUES:
		var case_carac := PanelContainer.new()
		case_carac.add_theme_stylebox_override("panel", ThemeJeu.cadre(Color("#0f1a20"), ThemeJeu.BORD, 6, 1, 6.0))
		case_carac.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var c := ThemeJeu.colonne(0)
		var court := ThemeJeu.texte(COURTS[carac], 16, ThemeJeu.TEXTE_DOUX)
		court.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(court)
		var valeur := ThemeJeu.texte("?", 20, ThemeJeu.TEXTE, true)
		valeur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(valeur)
		case_carac.add_child(c)
		grille.add_child(case_carac)
		_mini_caracs[carac] = valeur
	col.add_child(grille)
	return boite


func _case_chiffre(parent: Control, nom_icone: String, legende: String, couleur: Color) -> Label:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ThemeJeu.cadre(Color("#0f1a20"), ThemeJeu.BORD, 6, 1, 8.0))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := ThemeJeu.ligne(8)
	var ic := ThemeJeu.icone(nom_icone, 26, couleur)
	if ic:
		l.add_child(ic)
	var c := ThemeJeu.colonne(0)
	var chiffre := ThemeJeu.texte("?", 22, ThemeJeu.TEXTE, true)
	c.add_child(chiffre)
	c.add_child(ThemeJeu.texte(legende, 16, ThemeJeu.TEXTE_DOUX))
	l.add_child(c)
	p.add_child(l)
	parent.add_child(p)
	return chiffre


# --- Rafraîchir ------------------------------------------------------------------------

func _rafraichir() -> void:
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


## Ce qui empêche de passer à l'étape suivante ("" : rien).
func _raison_de_bloquer() -> String:
	if modele.etape == 2 and modele.lancers_faits == 0:
		return "Lance d'abord tes dés."
	if modele.etape == 3:
		var raison := modele.raison()
		if not raison.is_empty() and str(modele.choix_heros()["nom"]).is_empty():
			return "Écris le nom de ton héros, à gauche."
		return raison
	return ""


func _rafraichir_etapes() -> void:
	for enfant in _etapes.get_children():
		enfant.queue_free()
	for i in ETAPES.size():
		if i > 0:
			var trait_etape := ColorRect.new()
			trait_etape.color = ThemeJeu.BORD
			trait_etape.custom_minimum_size = Vector2(36, 2)
			trait_etape.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_etapes.add_child(trait_etape)
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.text = "%d   %s" % [i + 1, ETAPES[i]]
		var actuelle := i == modele.etape
		b.add_theme_color_override("font_color", ThemeJeu.TITRE if actuelle else ThemeJeu.TEXTE_DOUX)
		b.add_theme_font_override("font", ThemeJeu.police_grasse() if actuelle else ThemeJeu.police())
		# On peut revenir à une étape déjà vue, pas sauter les dés.
		b.disabled = i > modele.etape and not (i == 3 and modele.lancers_faits > 0) and i != modele.etape + 1
		b.pressed.connect(func() -> void: _aller_a(i))
		_etapes.add_child(b)


func _rafraichir_fiche() -> void:
	if not _champ_nom.has_focus() and _champ_nom.text != modele.nom:
		_champ_nom.text = modele.nom
	var heros := modele.apercu()
	var espece := modele.catalogue.fiche(modele.espece)
	var classe := modele.catalogue.fiche(modele.classe)
	_resume.text = "%s, %s, niveau 1" % [espece.nom if espece else "?", _nom_court(classe.nom) if classe else "?"]
	for enfant in _boite_portrait.get_children():
		enfant.queue_free()
	_portrait = ThemeJeu.portrait(_image_du_heros(), 170)
	_boite_portrait.add_child(_portrait)
	var des_lances := modele.lancers_faits > 0
	_vie.text = str(heros.pv_max) if heros and des_lances else "?"
	_defense.text = str(modele.defense()) if heros and des_lances else "?"
	for carac: String in _mini_caracs:
		(_mini_caracs[carac] as Label).text = str(_valeur(carac)) if des_lances else "?"


func _image_du_heros() -> String:
	var propre: String = ImagesCombat.PORTRAITS_D_ESPECE.get("%s/%s" % [modele.espece, modele.classe], "")
	return propre if not propre.is_empty() else ImagesCombat.PORTRAITS_DES_CLASSES.get(modele.classe, "")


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
	var col := ThemeJeu.colonne(16)
	var cartes := ThemeJeu.ligne(12)
	for id in CreationHeros.CLASSES_J1:
		var fiche := modele.catalogue.fiche(id)
		var portrait: String = ImagesCombat.PORTRAITS_DES_CLASSES.get(id, "")
		cartes.add_child(_carte_choix(_nom_court(fiche.nom if fiche else String(id)), portrait, id == modele.classe,
			func() -> void: modele.changer_classe(id)))
	col.add_child(cartes)
	var fiche := modele.catalogue.fiche(modele.classe)
	var textes := TextesPriseEnMain.fiche(modele.classe)
	var boite := ThemeJeu.boite(true)
	boite.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var dedans := ThemeJeu.colonne(10)
	boite.add_child(dedans)
	var tete := ThemeJeu.ligne(12)
	var nom := ThemeJeu.titre("%s. %s" % [_nom_court(fiche.nom) if fiche else "", ACCROCHES.get(modele.classe, "")], 28)
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(nom)
	if modele.classe == CLASSE_CONSEILLEE:
		tete.add_child(_badge("Conseillé pour débuter"))
	dedans.add_child(tete)
	dedans.add_child(ThemeJeu.paragraphe(str(textes.get("ambiance", "")), 17))
	if textes.has("role"):
		dedans.add_child(ThemeJeu.paragraphe("Sa place : " + str(textes["role"]), 16, ThemeJeu.TEXTE_DOUX))
	var deux := ThemeJeu.ligne(30)
	deux.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deux.add_child(_liste_atouts("Tes atouts", TextesPriseEnMain.atouts(modele.classe)))
	var equipement: Array[Dictionary] = []
	for morceau in str(textes.get("equipement", "")).trim_suffix(".").replace(" ; au sac : ", ", ").split(", "):
		if not morceau.strip_edges().is_empty():
			equipement.append({"nom": _majuscule(morceau.strip_edges()), "texte": ""})
	deux.add_child(_liste_atouts("Ce que tu possèdes au départ", equipement, true))
	dedans.add_child(deux)
	col.add_child(boite)
	return col


func _etape_peuple() -> Control:
	var col := ThemeJeu.colonne(16)
	var cartes := ThemeJeu.ligne(16)
	for id in CreationHeros.ESPECES_J1:
		var fiche := modele.catalogue.fiche(id)
		var textes := TextesPriseEnMain.fiche(id)
		var portrait: String = ImagesCombat.PORTRAITS_D_ESPECE.get("%s/%s" % [id, modele.classe],
			ImagesCombat.PORTRAITS_DES_CLASSES.get(modele.classe, ""))
		var carte := Button.new()
		carte.focus_mode = Control.FOCUS_NONE
		carte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		carte.custom_minimum_size.y = 150
		ThemeJeu.styler_carte(carte, id == modele.espece)
		carte.pressed.connect(func() -> void: modele.changer_espece(id))
		var dedans := ThemeJeu.ligne(16)
		dedans.set_anchors_preset(Control.PRESET_FULL_RECT)
		dedans.offset_left = 16
		dedans.offset_right = -16
		dedans.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var centre := CenterContainer.new()
		centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		centre.add_child(ThemeJeu.portrait(portrait, 110, ThemeJeu.OR if id == modele.espece else ThemeJeu.BORD))
		dedans.add_child(centre)
		var c := ThemeJeu.colonne(6)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(ThemeJeu.titre(fiche.nom if fiche else String(id), 28))
		var ambiance := ThemeJeu.paragraphe(str(textes.get("ambiance", "")), 16, ThemeJeu.TEXTE_DOUX)
		ambiance.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(ambiance)
		dedans.add_child(c)
		carte.add_child(dedans)
		cartes.add_child(carte)
	col.add_child(cartes)
	var boite := ThemeJeu.boite(true)
	var fiche := modele.catalogue.fiche(modele.espece)
	var dedans := ThemeJeu.colonne(10)
	var nom_peuple := fiche.nom.to_lower() if fiche else "ton peuple"
	var article := "l'" if "aeiouyh".contains(nom_peuple.substr(0, 1)) else "le "
	dedans.add_child(ThemeJeu.titre("Ce que %s%s t'apporte" % [article, nom_peuple], 26))
	dedans.add_child(_liste_atouts("", TextesPriseEnMain.atouts(modele.espece)))
	boite.add_child(dedans)
	col.add_child(boite)
	return col


func _etape_des() -> Control:
	var col := ThemeJeu.colonne(14)
	var tete := ThemeJeu.ligne(16)
	tete.add_child(ThemeJeu.paragraphe("Pour chaque valeur, tu lances 4 dés et le plus faible ne compte pas. "
		+ "Tu as 3 lancers, puis tu gardes celui que tu préfères.", 19))
	var restants := CreationHeros.NOMBRE_DE_SERIES - modele.lancers_faits
	var lancer := ThemeJeu.bouton_principal(["Lancer les dés", "Relancer (2 restants)", "Relancer (dernier)",
		"Plus de lancer"][modele.lancers_faits])
	lancer.custom_minimum_size.x = 240
	lancer.disabled = restants <= 0
	lancer.pressed.connect(_lancer)
	tete.add_child(lancer)
	col.add_child(tete)

	# Les 6 groupes de 4 dés, et la valeur gardée sous chacun.
	var tapis := PanelContainer.new()
	tapis.add_theme_stylebox_override("panel", ThemeJeu.cadre(Color("#1d4a4a"), ThemeJeu.OR, 10, 2, 14.0))
	var groupes := ThemeJeu.ligne(18)
	groupes.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in CreationHeros.VALEURS_PAR_SERIE:
		var g := ThemeJeu.colonne(6)
		var grille := GridContainer.new()
		grille.columns = 2
		grille.add_theme_constant_override("h_separation", 6)
		grille.add_theme_constant_override("v_separation", 6)
		var faces: Array = []
		for j in 4:
			var de := TextureRect.new()
			de.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			de.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			de.custom_minimum_size = Vector2(44, 44)
			de.pivot_offset = Vector2(22, 22)
			grille.add_child(de)
			faces.append(de)
		_faces_des.append(faces)
		g.add_child(grille)
		var total := ThemeJeu.titre("?", 30, ThemeJeu.OR_CLAIR)
		total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.add_child(total)
		_totaux_des.append(total)
		groupes.add_child(g)
	tapis.add_child(groupes)
	col.add_child(tapis)
	_poser_les_des(modele.serie if modele.lancers_faits > 0 else -1)

	# Les 3 lancers : on garde celui qu'on veut.
	var lancers := ThemeJeu.ligne(12)
	var series := modele.series()
	for i in CreationHeros.NOMBRE_DE_SERIES:
		var fait := i < modele.lancers_faits
		var garde := fait and i == modele.serie
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 58
		b.disabled = not fait
		ThemeJeu.styler_carte(b, garde)
		b.pressed.connect(func() -> void: modele.choisir_serie(i))
		var dedans := ThemeJeu.ligne(10)
		dedans.set_anchors_preset(Control.PRESET_FULL_RECT)
		dedans.offset_left = 12
		dedans.offset_right = -12
		dedans.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var c := ThemeJeu.colonne(0)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.add_child(ThemeJeu.texte("Lancer %d" % (i + 1), 16, ThemeJeu.TEXTE, true))
		c.add_child(ThemeJeu.texte("Gardé" if garde else "Garder celui-ci" if fait else "Pas encore lancé", 16,
			ThemeJeu.OR_CLAIR if garde else ThemeJeu.TEXTE_DOUX))
		dedans.add_child(c)
		var valeurs := ThemeJeu.texte("  ".join((series[i] as Array).map(str)) if fait else "·  ·  ·", 16,
			ThemeJeu.TEXTE, true)
		valeurs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		valeurs.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		dedans.add_child(valeurs)
		b.add_child(dedans)
		lancers.add_child(b)
	col.add_child(lancers)

	# Les caractéristiques : déjà placées au mieux, un clic sur deux les échange.
	var classe := modele.catalogue.fiche(modele.classe)
	col.add_child(ThemeJeu.paragraphe("Les meilleures valeurs sont déjà placées pour un %s. Clique sur deux caractéristiques pour les échanger."
		% (_nom_court(classe.nom).to_lower() if classe else "héros"), 16, ThemeJeu.CYAN) if modele.lancers_faits > 0
		else ThemeJeu.paragraphe("Lance les dés : tes six valeurs apparaîtront ici.", 16, ThemeJeu.TEXTE_DOUX))
	var caracs := ThemeJeu.ligne(10)
	var principale := str(classe.valeur("stat_principale", "force")) if classe else "force"
	for carac in Personnage.CARACTERISTIQUES:
		caracs.add_child(_carte_carac(carac, carac == principale))
	col.add_child(caracs)
	return col


func _carte_carac(carac: String, principale: bool) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 130
	b.disabled = modele.lancers_faits == 0
	ThemeJeu.styler_carte(b, principale or _a_echanger == carac)
	if _a_echanger == carac:
		b.add_theme_stylebox_override("normal", ThemeJeu.cadre(Color("#24464c"), ThemeJeu.CYAN, 10, 2))
	b.tooltip_text = "%s : %s" % [NOMS_CARACS[carac], AIDES[carac]]
	b.pressed.connect(func() -> void: _cliquer_carac(carac))
	var c := ThemeJeu.colonne(2)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := ThemeJeu.icone("carac_" + carac, 26, ThemeJeu.CYAN)
	if ic:
		var centre := CenterContainer.new()
		centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		centre.add_child(ic)
		c.add_child(centre)
	var lignes: Array = [[NOMS_CARACS[carac], 17, ThemeJeu.TEXTE, true]]
	if modele.lancers_faits > 0:
		var valeur := _valeur(carac)
		var bonus := modele.bonus_espece(carac)
		lignes.append([str(valeur), 30, ThemeJeu.TEXTE, true])
		lignes.append(["%+d%s" % [Personnage.modificateur_de(valeur), ("  (dont +%d du peuple)" % bonus) if bonus else ""], 16, ThemeJeu.OR_CLAIR, false])
	else:
		lignes.append(["?", 30, ThemeJeu.TEXTE_DOUX, true])
	lignes.append([AIDES[carac], 16, ThemeJeu.TEXTE_DOUX, false])
	for l: Array in lignes:
		var etiquette := ThemeJeu.texte(l[0], l[1], l[2], l[3])
		etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiquette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(etiquette)
	b.add_child(c)
	return b


func _etape_depart() -> Control:
	var col := ThemeJeu.colonne(16)
	var choix := ThemeJeu.ligne(16)
	choix.add_child(_carte_depart("Dans ta ville", "Tu arrives dans un petit campement de 10 habitants qui compte sur toi. "
		+ "Tu as 500 pièces d'or, une auberge pour recruter et un marchand qui a déjà du travail à te donner.",
		"Conseillé pour une première partie", not modele.nomade, func() -> void: modele.changer_nomade(false)))
	choix.add_child(_carte_depart("Sur les routes", "Pas de ville au départ. Tu pourras fonder la tienne plus tard, "
		+ "en allumant un feu de camp où tu veux.", "", modele.nomade, func() -> void: modele.changer_nomade(true)))
	col.add_child(choix)
	var objectif := TextesPriseEnMain.objectif_de_depart(modele.nomade)
	if not objectif.is_empty():
		var boite := ThemeJeu.boite()
		var dedans := ThemeJeu.colonne(6)
		dedans.add_child(ThemeJeu.titre(str(objectif.get("titre", "")), 24))
		dedans.add_child(ThemeJeu.paragraphe(str(objectif.get("texte", "")), 17))
		boite.add_child(dedans)
		col.add_child(boite)
	var monde := ThemeJeu.boite()
	var dedans_monde := ThemeJeu.colonne(8)
	dedans_monde.add_child(ThemeJeu.titre("Code du monde", 22))
	var ligne := ThemeJeu.ligne(10)
	_champ_seed = LineEdit.new()
	_champ_seed.text = modele.code_seed()
	_champ_seed.custom_minimum_size.x = 220
	_champ_seed.add_theme_font_size_override("font_size", 20)
	_champ_seed.text_submitted.connect(func(texte: String) -> void: modele.taper_seed(texte))
	_champ_seed.focus_exited.connect(func() -> void: modele.taper_seed(_champ_seed.text))
	ligne.add_child(_champ_seed)
	var autre := ThemeJeu.bouton("Autre monde")
	autre.pressed.connect(modele.nouvelle_seed)
	ligne.add_child(autre)
	var copier := ThemeJeu.bouton("Copier")
	copier.pressed.connect(func() -> void: DisplayServer.clipboard_set(modele.code_seed()))
	ligne.add_child(copier)
	dedans_monde.add_child(ligne)
	dedans_monde.add_child(ThemeJeu.paragraphe("Le même code redonne le même monde et les mêmes dés. "
		+ "Changer de monde change aussi tes dés : il faudra les relancer.", 16, ThemeJeu.TEXTE_DOUX))
	monde.add_child(dedans_monde)
	col.add_child(monde)
	return col


func _carte_depart(titre: String, description: String, conseil: String, choisie: bool, action: Callable) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 170
	ThemeJeu.styler_carte(b, choisie)
	b.pressed.connect(action)
	var c := ThemeJeu.colonne(8)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_left = 18
	c.offset_top = 14
	c.offset_right = -18
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(ThemeJeu.titre(titre, 28))
	var p := ThemeJeu.paragraphe(description, 19)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(p)
	if not conseil.is_empty():
		c.add_child(_badge(conseil))
	b.add_child(c)
	return b


# --- Morceaux ---------------------------------------------------------------------------

## Une carte de classe : portrait et nom, cadre doré si elle est choisie.
func _carte_choix(nom: String, image: String, choisie: bool, action: Callable) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(120, 150)
	ThemeJeu.styler_carte(b, choisie)
	b.pressed.connect(action)
	var c := ThemeJeu.colonne(6)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centre := CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(ThemeJeu.portrait(image, 92, ThemeJeu.OR if choisie else ThemeJeu.BORD))
	c.add_child(centre)
	var l := ThemeJeu.titre(nom, 22, ThemeJeu.OR_CLAIR if choisie else ThemeJeu.TEXTE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(l)
	b.add_child(c)
	return b


func _badge(texte: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ThemeJeu.cadre(ThemeJeu.VERT, Color.TRANSPARENT, 12, 0, 4.0))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := ThemeJeu.texte("  %s  " % texte, 16, Color("#10240c"), true)
	p.add_child(l)
	return p


## Une liste titrée d'atouts ou d'objets : {nom, texte}.
func _liste_atouts(titre: String, atouts: Array[Dictionary], objets: bool = false) -> Control:
	var col := ThemeJeu.colonne(10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not titre.is_empty():
		col.add_child(ThemeJeu.titre(titre, 22, ThemeJeu.CYAN))
	for a in atouts:
		var ligne := ThemeJeu.ligne(12)
		var ic := ThemeJeu.icone(_icone_objet(str(a["nom"])), 30, ThemeJeu.OR_CLAIR) if objets else null
		if ic == null:
			# Une puce dorée quand il n'y a pas d'icône.
			ic = ThemeJeu.icone("de_1", 14, ThemeJeu.OR)
		if ic:
			ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			ligne.add_child(ic)
		var c := ThemeJeu.colonne(0)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_child(ThemeJeu.texte(str(a["nom"]), 19, ThemeJeu.TEXTE, true))
		if not str(a.get("texte", "")).is_empty():
			c.add_child(ThemeJeu.paragraphe(str(a["texte"]), 16, ThemeJeu.TEXTE_DOUX))
		ligne.add_child(c)
		col.add_child(ligne)
	return col


## L'icône d'un objet de départ, d'après son nom (« Épée longue » -> objet_epee_longue).
static func _icone_objet(nom: String) -> String:
	var cle := nom.to_lower()
	for de_a in [["é", "e"], ["è", "e"], ["ê", "e"], ["â", "a"], ["à", "a"], ["ô", "o"], ["'", ""], ["’", ""]]:
		cle = cle.replace(de_a[0], de_a[1])
	cle = cle.replace(" ", "_")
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


static func _majuscule(texte: String) -> String:
	return texte.substr(0, 1).to_upper() + texte.substr(1)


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
			de.modulate = Color(1, 1, 1, 0.25) if numero_serie < 0 else Color("#8fb0aa", 0.6) if j == plus_faible \
				else Color("#fff3dc")
		_totaux_des[i].text = str(CreationHeros.total_des(groupe)) if numero_serie >= 0 else "?"


## Fait rouler les dés un instant (faces au hasard de l'affichage, sans effet sur la
## partie), puis montre le lancer suivant, déjà tiré par la seed.
func _lancer() -> void:
	if not _roulement.is_empty() or modele.lancers_faits >= CreationHeros.NOMBRE_DE_SERIES:
		return
	_roulement = [true]
	_bouton_suite.disabled = true
	for image in IMAGES_ROULEMENT:
		for i in _faces_des.size():
			for j in 4:
				var de: TextureRect = _faces_des[i][j]
				# Ces faces ne comptent pour rien : ce n'est que l'animation.
				de.texture = ThemeJeu.texture_icone("de_%d" % ((image * 7 + i * 3 + j * 5 + modele.lancers_faits) % 6 + 1))
				de.rotation = deg_to_rad(float((image * 37 + i * 11 + j * 23) % 41) - 20.0)
				de.modulate = Color("#fff3dc")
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
	voile.color = Color(ThemeJeu.FOND, 0.95)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	var col := ThemeJeu.colonne(16)
	var titre := ThemeJeu.titre("Création du monde…", 40)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(titre)
	var conseils := TextesPriseEnMain.conseils_de_chargement()
	if not conseils.is_empty():
		var conseil := ThemeJeu.texte(str(conseils[modele.seed_partie % conseils.size()]), 18, ThemeJeu.TEXTE_DOUX)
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
