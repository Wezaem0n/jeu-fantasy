class_name EcranInventaire
extends Control
## Le sac et l'équipement (R11 de [03], Proposé (provisoire)), au style de la taverne
## (maquette « Inventaire » du fil de l'interface, 22 déc.) : à gauche les héros ; au centre
## ce que porte le héros choisi, autour de son portrait en pied, et ses chiffres ; à droite
## son sac (ou le butin au sol, ou le coffre de la ville) en cases, et sous le sac l'objet
## choisi avec ce qu'on peut en faire. Chaque bouton donne un ordre à la partie
## (OrdreEquiper, OrdreDeplacerObjet, OrdreRamasser, OrdreVendre) : l'écran ne change
## jamais la partie lui-même. Construit en code.

signal ferme()

const NOMS_EMPLACEMENTS: Dictionary = {"armure": "Armure", "bouclier": "Bouclier", "main_principale": "Arme",
	"seconde_main": "Seconde main", "munitions": "Munitions", "cape": "Cape", "amulette": "Amulette",
	"anneau_1": "Anneau", "anneau_2": "Anneau"}
## Les cases de l'équipement sur la feuille du héros : position du coin haut gauche.
const CASES: Dictionary = {
	"armure": Vector2(30, 70), "main_principale": Vector2(30, 200), "seconde_main": Vector2(30, 330),
	"cape": Vector2(452, 70), "bouclier": Vector2(452, 200), "munitions": Vector2(452, 330),
	"anneau_1": Vector2(130, 456), "amulette": Vector2(241, 456), "anneau_2": Vector2(352, 456),
}
const TAILLE_CASE := 92.0
## L'image peinte de chaque objet de départ (images/interface/taverne/objets/).
const IMAGES_OBJETS: Dictionary = {
	"equipement-armures-lourdes": "cotte_de_mailles", "equipement-armures-intermediaires": "cotte_de_mailles",
	"equipement-armures-legeres": "armure_cuir", "equipement-armure_de_cuir_cloute": "armure_cuir_cloute",
	"equipement-boucliers": "bouclier", "armes-epee-longue": "epee_longue", "armes-dague": "dague",
	"armes-baton": "baton", "armes-masse-d-armes": "masse", "armes-arc-court": "arc_court", "armes-arc-long": "arc_long",
	"equipement-carquois": "carquois", "equipement-20_fleches": "carquois", "equipement-ration_1_jour": "rations",
	"equipement-sac_a_dos": "sac_a_dos",
}
## Sans image peinte : une icône (images/interface/icones/).
const ICONES_OBJETS: Dictionary = {
	"armes-cimeterre": "objet_cimeterre_et_epee_courte", "armes-epee-courte": "objet_cimeterre_et_epee_courte",
	"armes-rapiere": "objet_epee_longue", "armes-arbalete-legere": "combat_arbalete", "armes-arbalete-de-poing": "combat_arbalete",
	"armes-arbalete-lourde": "combat_arbalete", "armes-hachette": "combat_lancer", "armes-javeline": "combat_lancer",
}
const LARGEUR_SAC := 7

var partie: Partie
## Le dernier message montré (raison d'un refus, ou ce qui vient d'être fait).
var message: String = ""
## Le héros dont on montre l'équipement et le sac (indice dans le groupe).
var heros: int = 0
## Ce qu'on regarde à droite : "sac", "sol" ou "coffre".
var source: String = "sac"
## L'objet choisi : {source: "porte"|"sac"|"sol"|"coffre", cle: emplacement ou indice}, ou vide.
var choix: Dictionary = {}

var _construit := false
var _bourse: Label
var _message: Label
var _cartes_heros: VBoxContainer
var _titre_porte: Label
var _figure: TextureRect
var _cases: Dictionary = {}
var _chiffres: HBoxContainer
var _titre_sac: Label
var _places: Label
var _sources: HBoxContainer
var _grille: GridContainer
var _detail: Control
var _visite: VisiteGuidee
## Les zones de la visite guidée.
var _feuille_porte: Control
var _plateau_sac: Control


func ouvrir(partie_en_cours: Partie) -> void:
	partie = partie_en_cours
	heros = clampi(heros, 0, maxi(partie.groupe.size() - 1, 0))
	if not _construit:
		_construire()
	_rafraichir()
	if _visite == null:
		_visite = VisiteGuidee.proposer(self, "sac", {
			"porte": func() -> Rect2: return VisiteGuidee.zone_des([_feuille_porte]),
			"chiffres": func() -> Rect2: return VisiteGuidee.zone_des([_chiffres]),
			"sac": func() -> Rect2: return VisiteGuidee.zone_des([_plateau_sac]),
			"detail": func() -> Rect2: return VisiteGuidee.zone_des([_detail])})


## Donne un ordre à la partie et rafraîchit l'écran. Renvoie la raison d'un refus, ou "".
func donner(ordre: Ordre) -> String:
	var raison := partie.executer(ordre)
	message = raison
	if _message:
		_message.text = raison
	if raison.is_empty():
		choix = {}
	_rafraichir()
	return raison


## Choisit un héros (son équipement et son sac).
func choisir_heros(indice: int) -> void:
	heros = clampi(indice, 0, partie.groupe.size() - 1)
	source = "sac"
	choix = {}
	_rafraichir()


## Choisit ce qu'on regarde à droite : "sac", "sol" ou "coffre".
func choisir_source(nouvelle: String) -> void:
	source = nouvelle
	choix = {}
	_rafraichir()


## Choisit un objet : porté (cle = emplacement) ou dans une liste (cle = indice).
func choisir(ou: String, cle: Variant) -> void:
	choix = {"source": ou, "cle": cle}
	_rafraichir()


func nom_objet(o: Dictionary) -> String:
	var nom := str(o["nom"]) if o.has("nom") else Inventaire.nom_objet(str(o.get("objet", "")), partie.catalogue)
	if o.has("valeur_pc"):
		nom += ", %s" % Marchand.en_pieces(int(o["valeur_pc"]))
	var etat := str(o.get("etat", "neuf"))
	var texte := nom if etat == "neuf" else "%s (%s)" % [nom, etat.replace("use", "usé").replace("abime", "abîmé").replace("casse", "cassé")]
	if not Inventaire.est_unique(o) and int(o.get("nombre", 1)) > 1:
		texte = "%d × %s" % [int(o["nombre"]), texte]
	return texte


## « 7 places sur 20 » : la charge du sac d'un personnage.
func ligne_de_charge(p: Personnage) -> String:
	var prises := Inventaire.places_prises(p, partie.reglages)
	return "%d place%s sur %d" % [prises, "s" if prises > 1 else "", Inventaire.places_du_sac(p, partie.reglages)]


## L'image d'un objet : peinte, sinon une icône, sinon celle du sac.
func image_objet(o: Dictionary) -> Texture2D:
	var id := str(o.get("objet", ""))
	if IMAGES_OBJETS.has(id):
		return ThemeJeu.texture_objet(str(IMAGES_OBJETS[id]))
	for mot in ["potion", "grimoire", "bourse"]:
		if id.contains(mot):
			return ThemeJeu.texture_objet(mot)
	var icone := ThemeJeu.texture_icone(str(ICONES_OBJETS.get(id, "objet_" + id.get_slice("-", 1).replace("-", "_"))))
	return icone if icone else ThemeJeu.texture_icone("onglet_sac")


func _ready() -> void:
	if not _construit:
		_construire()
	# Seulement lancé seul (scène d'essai, posé à la racine) : sinon l'écran attend ouvrir(),
	# et une partie d'essai coûterait une seconde à chaque ouverture.
	if partie == null and get_parent() == get_tree().root:
		ouvrir(Partie.lancer(Lancement.new(2024, {"nom": "Aldric", "espece": "especes-humain",
			"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), Catalogue.depuis_dossier()))


# --- Construction ---------------------------------------------------------------------------

func _construire() -> void:
	_construit = true
	add_child(ThemeJeu.fond())
	var titre := ThemeJeu.titre("Vide tes poches", 56)
	titre.position = Vector2(48, 22)
	add_child(titre)
	_message = ThemeJeu.texte("", 20, ThemeJeu.CHOISI, true)
	_message.position = Vector2(500, 44)
	_message.custom_minimum_size.x = 560
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_message)
	var haut := ThemeJeu.ligne(18)
	haut.position = Vector2(1100, 30)
	haut.custom_minimum_size.x = 452
	haut.alignment = BoxContainer.ALIGNMENT_END
	var icone_or := ThemeJeu.icone("res_or", 30, ThemeJeu.CHOISI)
	if icone_or:
		icone_or.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		haut.add_child(icone_or)
	_bourse = ThemeJeu.texte("", 22, ThemeJeu.SUR_BOIS, true)
	_bourse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	haut.add_child(_bourse)
	var fermer := ThemeJeu.bouton("Fermer", 20)
	fermer.custom_minimum_size = Vector2(110, 48)
	fermer.pressed.connect(func() -> void: ferme.emit())
	haut.add_child(fermer)
	add_child(haut)
	_cartes_heros = ThemeJeu.colonne(18)
	# Au-delà de 5 héros, les cartes défilent.
	var defilement := ScrollContainer.new()
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defilement.position = Vector2(48, 106)
	defilement.size = Vector2(216, 776)
	defilement.add_child(_cartes_heros)
	add_child(defilement)
	_construire_porte()
	_construire_sac()
	_detail = Control.new()
	_detail.position = Vector2(892, 602)
	_detail.size = Vector2(660, 250)
	add_child(_detail)


## La feuille du héros : ce qu'il porte autour de son portrait en pied, puis ses chiffres.
func _construire_porte() -> void:
	var feuille := Panel.new()
	feuille.add_theme_stylebox_override("panel", ThemeJeu.panneau())
	feuille.position = Vector2(276, 112)
	feuille.size = Vector2(590, 740)
	add_child(feuille)
	_feuille_porte = feuille
	_titre_porte = ThemeJeu.titre("", 30, ThemeJeu.BIEN)
	_titre_porte.position = Vector2(24, 16)
	feuille.add_child(_titre_porte)
	_figure = TextureRect.new()
	_figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_figure.position = Vector2(140, 66)
	_figure.size = Vector2(310, 370)
	_figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feuille.add_child(_figure)
	for emplacement: String in CASES:
		var case := _case_porte(emplacement)
		case.position = CASES[emplacement]
		feuille.add_child(case)
	_chiffres = ThemeJeu.ligne(12)
	_chiffres.position = Vector2(22, 584)
	_chiffres.size = Vector2(546, 136)
	feuille.add_child(_chiffres)


func _case_porte(emplacement: String) -> Control:
	var c := ThemeJeu.colonne(2)
	c.custom_minimum_size.x = TAILLE_CASE + 16
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(TAILLE_CASE, TAILLE_CASE)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: choisir("porte", emplacement))
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.set_anchors_preset(Control.PRESET_FULL_RECT)
	image.offset_left = 8
	image.offset_top = 8
	image.offset_right = -8
	image.offset_bottom = -8
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(image)
	c.add_child(b)
	var nom := ThemeJeu.texte(str(NOMS_EMPLACEMENTS[emplacement]), 16, ThemeJeu.TEXTE_DOUX, true)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(nom)
	_cases[emplacement] = {"bouton": b, "image": image, "nom": nom}
	return c


## Le sac en cases sur un plateau de bois, avec le choix sac / sol / coffre.
func _construire_sac() -> void:
	var p := ThemeJeu.plateau(ThemeJeu.SAC)
	var plateau: Control = p[0]
	plateau.position = Vector2(892, 112)
	plateau.size = Vector2(660, 470)
	plateau.custom_minimum_size = Vector2(660, 470)
	add_child(plateau)
	_plateau_sac = plateau
	var c := ThemeJeu.colonne(12)
	(p[1] as Control).add_child(c)
	var entete := ThemeJeu.ligne(12)
	_titre_sac = ThemeJeu.titre("", 34)
	_titre_sac.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entete.add_child(_titre_sac)
	_places = ThemeJeu.texte("", 18, ThemeJeu.SUR_BOIS, true)
	_places.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	entete.add_child(_places)
	c.add_child(entete)
	_sources = ThemeJeu.ligne(10)
	c.add_child(_sources)
	var defilement := ScrollContainer.new()
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.add_child(defilement)
	_grille = GridContainer.new()
	_grille.columns = LARGEUR_SAC
	_grille.add_theme_constant_override("h_separation", 8)
	_grille.add_theme_constant_override("v_separation", 8)
	defilement.add_child(_grille)


# --- Rafraîchissement -----------------------------------------------------------------------

func _rafraichir() -> void:
	if not _construit or partie == null or partie.groupe.is_empty():
		return
	_message.text = message
	_bourse.text = "%s, bourse commune" % Marchand.en_pieces(partie.tresor_pc)
	if source == "sol" and partie.butin_sur(partie.position).is_empty() or source == "coffre" and not partie.en_ville():
		source = "sac"
	_rafraichir_heros()
	_rafraichir_porte()
	_rafraichir_sac()
	_rafraichir_detail()


func _perso() -> Personnage:
	return partie.groupe[heros]


func _rafraichir_heros() -> void:
	for enfant in _cartes_heros.get_children():
		enfant.queue_free()
	var nombre := partie.groupe.size()
	var hauteur := clampf((760.0 - 18.0 * (nombre - 1)) / nombre, 146.0, 240.0)
	for i in nombre:
		var p := partie.groupe[i]
		var carte := Button.new()
		carte.focus_mode = Control.FOCUS_NONE
		carte.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		carte.custom_minimum_size = Vector2(200, hauteur)
		ThemeJeu.styler_carte(carte, i == heros)
		carte.pressed.connect(choisir_heros.bind(i))
		var c := ThemeJeu.colonne(2)
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.offset_left = 14
		c.offset_right = -14
		c.offset_top = 12
		c.offset_bottom = -14
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var nom_buste := "nain" if p.espece == &"especes-nain" else str(EcranNouvellePartie.BUSTES.get(p.classe, ""))
		var b := ThemeJeu.buste(nom_buste, ThemeJeu.couleurs_classe(p.classe), Vector2(172, maxf(50.0, hauteur - 106.0)),
			ImagesCombat.nom_du_portrait_de(p))
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		c.add_child(b)
		var nom := ThemeJeu.titre(p.nom, 26, ThemeJeu.TEXTE)
		nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(nom)
		var qui := ThemeJeu.texte("%s, niv. %d" % [_nom_classe(p), p.niveau], 16, ThemeJeu.TEXTE)
		qui.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(qui)
		carte.add_child(c)
		_cartes_heros.add_child(carte)


## « d'Aldric », « de Mira ».
static func _de(nom: String) -> String:
	return ("d'" if "AEIOUYÉÈÊÂÎÔ".contains(nom.left(1).to_upper()) else "de ") + nom


func _nom_classe(p: Personnage) -> String:
	return partie.catalogue.fiche(p.classe).nom if partie.catalogue.a(p.classe) else ""


func _rafraichir_porte() -> void:
	var p := _perso()
	_titre_porte.text = "Ce qu%s porte" % _de(p.nom).substr(1)
	_figure.texture = ThemeJeu.texture_classe(str(p.classe))
	for emplacement: String in _cases:
		var o := Inventaire.porte(p, emplacement)
		var case: Dictionary = _cases[emplacement]
		var b: Button = case["bouton"]
		var choisi: bool = choix.get("source", "") == "porte" and choix.get("cle", "") == emplacement
		b.add_theme_stylebox_override("normal", _style_case(not o.is_empty(), choisi))
		b.add_theme_stylebox_override("hover", _style_case(not o.is_empty(), true))
		b.add_theme_stylebox_override("pressed", _style_case(not o.is_empty(), true))
		b.add_theme_stylebox_override("disabled", _style_case(false, false))
		b.disabled = o.is_empty()
		b.tooltip_text = "" if o.is_empty() else nom_objet(o)
		(case["image"] as TextureRect).texture = null if o.is_empty() else image_objet(o)
		(case["nom"] as Label).add_theme_color_override("font_color", ThemeJeu.TEXTE if not o.is_empty() else ThemeJeu.TEXTE_DOUX)
	for enfant in _chiffres.get_children():
		enfant.queue_free()
	var combattant := Combattant.depuis_personnage(p, partie.catalogue, partie.reglages)
	_chiffres.add_child(_chiffre(str(combattant.ca()), "Défense", "Plus c'est haut, moins on te touche"))
	if not combattant.attaques.is_empty():
		var a: Dictionary = combattant.attaques[0]
		var des: Vector3i = a["des"]
		var degats := "%dd%d" % [des.x, des.y] + (" + %d" % des.z if des.z > 0 else " − %d" % -des.z if des.z < 0 else "")
		_chiffres.add_child(_chiffre(degats, "Dégâts", str(a["nom"])))
	_chiffres.add_child(_chiffre("%d / %d" % [p.pv, p.pv_max], "Points de vie", "Au repos long, tout revient"))


## Une case d'équipement : pleine (cadre sombre), vide (pointillés), choisie (dorée).
func _style_case(pleine: bool, choisie: bool) -> StyleBoxFlat:
	var s := ThemeJeu.cadre(Color(ThemeJeu.PAPIER.darkened(0.06), 0.9) if pleine else Color(0, 0, 0, 0.03),
		ThemeJeu.CHOISI.darkened(0.15) if choisie else ThemeJeu.CONTOUR if pleine else Color(ThemeJeu.TEXTE_DOUX, 0.45),
		10, 3 if pleine or choisie else 2, 0.0)
	return s


func _chiffre(valeur: String, nom: String, detail: String) -> Control:
	var boite := PanelContainer.new()
	boite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boite.add_theme_stylebox_override("panel", ThemeJeu.cadre(Color(ThemeJeu.TEXTE_DOUX, 0.1), Color.TRANSPARENT, 8, 0, 8.0))
	var c := ThemeJeu.colonne(0)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	var v := ThemeJeu.chiffre(valeur, 38, ThemeJeu.TEXTE)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(v)
	var n := ThemeJeu.texte(nom, 19, ThemeJeu.TEXTE, true)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(n)
	var d := ThemeJeu.paragraphe(detail, 15, ThemeJeu.TEXTE_DOUX)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.custom_minimum_size.x = 150
	c.add_child(d)
	boite.add_child(c)
	var mot: String = {"Points de vie": "PV"}.get(nom, nom)
	if not TextesPriseEnMain.infobulle(mot).is_empty():
		TextesPriseEnMain.expliquer(boite, mot)
	return boite


## La liste montrée à droite : le sac du héros, le butin au sol ou le coffre.
func _liste() -> Array:
	match source:
		"sol":
			return partie.butin_sur(partie.position).get("objets", [])
		"coffre":
			return partie.coffre
	return _perso().sac


func _rafraichir_sac() -> void:
	var p := _perso()
	var butin := partie.butin_sur(partie.position)
	match source:
		"sol":
			var frais := bool(butin["frais"])
			_titre_sac.text = "Butin au sol" + (" (à partager)" if frais else " (laissé le jour %d)" % int(butin["jour_depose"]))
			_places.text = "Or : %s" % Marchand.en_pieces(int(butin["or_pc"])) if int(butin["or_pc"]) > 0 else ""
		"coffre":
			_titre_sac.text = "Coffre de la ville"
			_places.text = ""
		_:
			_titre_sac.text = "Dans le sac"
			_places.text = ligne_de_charge(p)
	for enfant in _sources.get_children():
		enfant.queue_free()
	var sources := [["sac", "Sac " + _de(p.nom)]]
	if not butin.is_empty():
		sources.append(["sol", "Au sol"])
	if partie.en_ville():
		sources.append(["coffre", "Coffre de la ville"])
	_sources.visible = sources.size() > 1
	for s: Array in sources:
		var b := ThemeJeu.bouton(str(s[1]), 16)
		b.custom_minimum_size.y = 38
		b.modulate = Color.WHITE if source == s[0] else Color(1, 1, 1, 0.6)
		b.pressed.connect(choisir_source.bind(str(s[0])))
		_sources.add_child(b)
	for enfant in _grille.get_children():
		enfant.queue_free()
	var liste := _liste()
	var cases := liste.size()
	if source == "sac":
		cases = maxi(cases, Inventaire.places_du_sac(p, partie.reglages))
	cases = maxi(LARGEUR_SAC * 2, ceili(cases / float(LARGEUR_SAC)) * LARGEUR_SAC)
	for i in cases:
		_grille.add_child(_case_sac(liste[i] if i < liste.size() else {}, i))


func _case_sac(o: Dictionary, indice: int) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(76, 76)
	var choisi: bool = not o.is_empty() and choix.get("source", "") == source and int(choix.get("cle", -1)) == indice
	var vide := ThemeJeu.cadre(Color(0, 0, 0, 0.28), Color(0, 0, 0, 0.35), 10, 2, 0.0)
	var plein := ThemeJeu.cadre(ThemeJeu.PAPIER.darkened(0.08), ThemeJeu.CHOISI if choisi else ThemeJeu.CONTOUR, 10, 3, 0.0)
	b.add_theme_stylebox_override("normal", vide if o.is_empty() else plein)
	b.add_theme_stylebox_override("disabled", vide)
	b.add_theme_stylebox_override("hover", vide if o.is_empty() else ThemeJeu.cadre(ThemeJeu.PAPIER, ThemeJeu.CHOISI, 10, 3, 0.0))
	b.add_theme_stylebox_override("pressed", plein)
	if o.is_empty():
		b.disabled = true
		return b
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = nom_objet(o)
	b.pressed.connect(choisir.bind(source, indice))
	var image := TextureRect.new()
	image.texture = image_objet(o)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.set_anchors_preset(Control.PRESET_FULL_RECT)
	for cote in ["offset_left", "offset_top"]:
		image.set(cote, 6)
	for cote in ["offset_right", "offset_bottom"]:
		image.set(cote, -6)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if image.texture and image.texture.resource_path.ends_with(".svg"):
		image.modulate = ThemeJeu.TEXTE
	b.add_child(image)
	if not Inventaire.est_unique(o) and int(o.get("nombre", 1)) > 1:
		var n := ThemeJeu.chiffre(str(int(o["nombre"])), 18, ThemeJeu.TEXTE)
		n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		n.offset_left = -30
		n.offset_top = -26
		n.offset_right = -6
		n.offset_bottom = -2
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_child(n)
	return b


# --- L'objet choisi -------------------------------------------------------------------------

## L'objet choisi, ou vide.
func objet_choisi() -> Dictionary:
	if choix.is_empty():
		return {}
	if choix["source"] == "porte":
		return Inventaire.porte(_perso(), str(choix["cle"]))
	if choix["source"] != source:
		return {}
	var liste := _liste()
	var i := int(choix["cle"])
	return liste[i] if i >= 0 and i < liste.size() else {}


func _rafraichir_detail() -> void:
	for enfant in _detail.get_children():
		enfant.queue_free()
	var feuille := PanelContainer.new()
	feuille.add_theme_stylebox_override("panel", ThemeJeu.panneau())
	feuille.set_anchors_preset(Control.PRESET_FULL_RECT)
	_detail.add_child(feuille)
	var o := objet_choisi()
	if o.is_empty():
		var aide := ThemeJeu.manuscrit("Clique sur un objet, porté ou dans le sac, pour voir ce qu'on peut en faire.", 26)
		aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		aide.custom_minimum_size.x = 580
		aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		aide.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		feuille.add_child(aide)
		return
	var c := ThemeJeu.colonne(14)
	feuille.add_child(c)
	var haut := ThemeJeu.ligne(18)
	var cadre_image := PanelContainer.new()
	cadre_image.custom_minimum_size = Vector2(104, 104)
	cadre_image.add_theme_stylebox_override("panel", ThemeJeu.cadre(ThemeJeu.PAPIER.darkened(0.06), ThemeJeu.MAL, 10, 3, 8.0))
	var image := TextureRect.new()
	image.texture = image_objet(o)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if image.texture and image.texture.resource_path.ends_with(".svg"):
		image.modulate = ThemeJeu.TEXTE
	cadre_image.add_child(image)
	haut.add_child(cadre_image)
	var textes := ThemeJeu.colonne(2)
	textes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textes.add_child(ThemeJeu.titre(nom_objet(o), 34, ThemeJeu.TITRE))
	var fiche := _fiche(o)
	textes.add_child(ThemeJeu.texte(_genre(fiche, o), 19, ThemeJeu.BIEN, true))
	var description := ThemeJeu.paragraphe(_description(fiche), 18, ThemeJeu.TEXTE)
	description.custom_minimum_size.x = 440
	textes.add_child(description)
	haut.add_child(textes)
	c.add_child(haut)
	var boutons := HFlowContainer.new()
	boutons.add_theme_constant_override("h_separation", 12)
	boutons.add_theme_constant_override("v_separation", 8)
	for action: Array in _actions(o, fiche):
		var b := ThemeJeu.bouton_principal(str(action[0]), 20) if boutons.get_child_count() == 0 \
			else ThemeJeu.bouton(str(action[0]), 18)
		b.custom_minimum_size.y = 48
		var ordre: Ordre = action[1]
		b.pressed.connect(func() -> void: donner(ordre))
		boutons.add_child(b)
	c.add_child(boutons)


func _fiche(o: Dictionary) -> FicheData:
	var id := StringName(str(o.get("objet", "")))
	return partie.catalogue.fiche(id) if partie.catalogue.a(id) else null


## « Arme à une main », « Armure, défense 16 »… d'après la fiche.
func _genre(fiche: FicheData, o: Dictionary) -> String:
	if fiche == null:
		return "Objet"
	var f: Dictionary = fiche.fiche
	if fiche.categorie == &"armes":
		return {"deux": "Arme à deux mains", "polyvalente": "Arme à une ou deux mains"}.get(str(f.get("mains", "")), "Arme à une main") \
			+ (", à distance" if int((f.get("portee", {}) as Dictionary).get("max", 1)) > 1 else "")
	match str(f.get("categorie", "")):
		"armure":
			return "Armure, défense %d" % int(f.get("ca", 10))
		"bouclier":
			return "Bouclier, +%d en défense" % int(f.get("ca", 2))
		"consommable":
			return "À consommer"
	return "Unique" if Inventaire.est_unique(o) and o.has("nom") else str(fiche.sous_categorie)


func _description(fiche: FicheData) -> String:
	if fiche == null:
		return ""
	var f: Dictionary = fiche.fiche
	if fiche.categorie == &"armes":
		var deux := int((f.get("degats_deux_mains", {}) as Dictionary).get("max", 0))
		return "1d%d dégâts %ss.%s" % [int(f.get("degats_max", 4)), str(f.get("degats_type", "")),
			" À deux mains : 1d%d." % deux if deux > 0 else ""]
	var texte := str(f.get("effet", "")) if not str(f.get("effet", "")).is_empty() else str(f.get("description", ""))
	return texte.get_slice(". ", 0).trim_suffix(".") + "."


## Ce qu'on peut faire de l'objet choisi : [texte du bouton, ordre]. Le premier est en rouge.
func _actions(o: Dictionary, fiche: FicheData) -> Array:
	var p := _perso()
	var actions := []
	var uid := str(o.get("uid", ""))
	match str(choix["source"]):
		"porte":
			actions.append(["Ranger dans le sac", OrdreEquiper.new(p.identifiant, str(choix["cle"]))])
		"sac":
			for emplacement in Inventaire.emplacements_pour(fiche):
				actions.append(["Porter (%s)" % str(NOMS_EMPLACEMENTS[emplacement]).to_lower(),
					OrdreEquiper.new(p.identifiant, emplacement, uid, "" if not uid.is_empty() else str(o["objet"]), str(o["etat"]))])
			for autre in partie.groupe:
				if autre != p:
					actions.append(["Donner à %s" % autre.nom, _deplacer(o, p.identifiant, autre.identifiant)])
			actions.append(["Laisser au sol", _deplacer(o, p.identifiant, OrdreDeplacerObjet.SOL)])
			if partie.en_ville():
				actions.append(["Au coffre", _deplacer(o, p.identifiant, OrdreDeplacerObjet.COFFRE)])
		"sol":
			if bool(partie.butin_sur(partie.position).get("frais", false)):
				for autre in partie.groupe:
					actions.append(["Prendre pour %s" % autre.nom, _deplacer(o, OrdreDeplacerObjet.SOL, autre.identifiant)])
			else:
				actions.append(["Tout ramasser (1 action)", OrdreRamasser.new(p.identifiant)])
		"coffre":
			for autre in partie.groupe:
				actions.append(["Prendre pour %s" % autre.nom, _deplacer(o, OrdreDeplacerObjet.COFFRE, autre.identifiant)])
			if Inventaire.est_unique(o) and o.has("valeur_pc"):
				actions.append(["Vendre", OrdreVendre.unique(uid)])
	return actions


## L'ordre qui déplace un objet unique, ou toute une pile.
func _deplacer(o: Dictionary, de: String, vers: String) -> OrdreDeplacerObjet:
	if Inventaire.est_unique(o):
		return OrdreDeplacerObjet.new(de, vers, str(o["uid"]))
	return OrdreDeplacerObjet.new(de, vers, "", str(o["objet"]), str(o["etat"]), int(o["nombre"]))
