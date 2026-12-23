class_name VisiteGuidee
extends Control
## Une visite guidée : l'écran s'assombrit, une zone reste éclairée, et l'aubergiste dit à
## quoi elle sert. « Suivant » avance, « Passer » (ou Échap) arrête. Les textes sont dans
## donnees/textes/tutoriel_textes.json ; chaque écran donne ses zones (nom -> Callable qui
## rend un Rect2). Une étape dont la zone n'est pas à l'écran est sautée.
## La visite ne change jamais la partie.

signal finie

const LARGEUR_BULLE := 480.0
const MARGE := 10.0

var id: String = ""
var _etapes: Array = []
var _zones: Dictionary = {}
var _index: int = -1
var _zone := Rect2()
var _bulle: PanelContainer


## Prépare une visite sur « parent », ou null si elle a déjà été vue.
static func proposer(parent: Node, id_visite: String, zones: Dictionary) -> VisiteGuidee:
	var etapes: Array = TextesPriseEnMain.visite(id_visite)
	if etapes.is_empty() or not ReglagesJoueur.a_lire("visite_" + id_visite):
		return null
	var v := VisiteGuidee.new()
	v.id = id_visite
	v._etapes = etapes
	v._zones = zones
	parent.add_child(v)
	return v


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 20
	resized.connect(_placer)
	# Les conteneurs de l'écran prennent leur taille à l'image suivante.
	_a_l_image_suivante(_a_l_image_suivante.bind(_commencer))


## Par un signal et non un « await » : la visite peut être fermée entre-temps.
func _a_l_image_suivante(suite: Callable) -> void:
	if not get_tree().process_frame.is_connected(suite):
		get_tree().process_frame.connect(suite, CONNECT_ONE_SHOT)


func _commencer() -> void:
	if _index < 0:
		suivant()


func suivant() -> void:
	_index += 1
	while _index < _etapes.size() and not _etape_visible(_index):
		_index += 1
	if _index >= _etapes.size():
		finir()
		return
	_montrer()


## La visite est vue (jusqu'au bout ou passée) : elle ne reviendra pas d'elle-même.
func finir() -> void:
	ReglagesJoueur.marquer_lu("visite_" + id)
	queue_free()
	finie.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	var touche := event as InputEventKey
	if not touche.pressed:
		return
	# Aucune touche ne passe à l'écran de dessous.
	get_viewport().set_input_as_handled()
	if touche.echo or _index < 0:
		return
	if touche.keycode == KEY_ESCAPE:
		finir()
	elif touche.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		suivant()


func _zone_de(i: int) -> Rect2:
	var nom := str((_etapes[i] as Dictionary).get("zone", ""))
	if nom.is_empty() or not _zones.has(nom):
		return Rect2()
	return (_zones[nom] as Callable).call()


func _etape_visible(i: int) -> bool:
	return str((_etapes[i] as Dictionary).get("zone", "")).is_empty() or _zone_de(i).has_area()


## Vrai s'il reste une étape à montrer après celle-ci.
func _encore() -> bool:
	for i in range(_index + 1, _etapes.size()):
		if _etape_visible(i):
			return true
	return false


func _montrer() -> void:
	if _bulle:
		_bulle.queue_free()
	var etape: Dictionary = _etapes[_index]
	_bulle = ThemeJeu.boite()
	_bulle.custom_minimum_size.x = LARGEUR_BULLE
	_bulle.modulate.a = 0.0
	var col := ThemeJeu.colonne(10)
	_bulle.add_child(col)
	var haut := ThemeJeu.ligne(10)
	col.add_child(haut)
	var textes := ThemeJeu.colonne(4)
	textes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textes.add_child(ThemeJeu.titre(str(etape.get("titre", "")), 28, ThemeJeu.TITRE))
	var t := ThemeJeu.paragraphe(TextesPriseEnMain.avec_les_touches(str(etape.get("texte", ""))), 21, ThemeJeu.TEXTE)
	t.custom_minimum_size.x = 320
	textes.add_child(t)
	haut.add_child(textes)
	var buste := TextureRect.new()
	buste.texture = ThemeJeu.texture_aubergiste(str(etape.get("humeur", "accueillant")))
	buste.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	buste.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	buste.custom_minimum_size = Vector2(100, 100)
	buste.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	haut.add_child(buste)
	var bas := ThemeJeu.ligne(12)
	col.add_child(bas)
	var numero := ThemeJeu.texte("%d sur %d" % [_index + 1, _etapes.size()], 17, ThemeJeu.TEXTE_DOUX)
	numero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	numero.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bas.add_child(numero)
	var encore := _encore()
	if encore:
		var passer := ThemeJeu.bouton("Passer", 18)
		passer.custom_minimum_size.x = 100
		passer.pressed.connect(finir)
		bas.add_child(passer)
	var b := ThemeJeu.bouton_principal("Suivant" if encore else "Compris", 22)
	b.custom_minimum_size = Vector2(130, 48)
	b.pressed.connect(suivant)
	bas.add_child(b)
	add_child(_bulle)
	_placer()
	# La hauteur du texte n'est juste qu'une fois mis en page : on replace, puis on montre.
	_a_l_image_suivante(_reveler)


func _reveler() -> void:
	_placer()
	if _bulle:
		_bulle.modulate.a = 1.0


func _placer() -> void:
	if _index < 0 or _index >= _etapes.size() or _bulle == null:
		return
	_zone = _zone_de(_index)
	if _zone.has_area():
		_zone = _zone.grow(MARGE).intersection(Rect2(Vector2.ZERO, size))
	_bulle.reset_size()
	_bulle.position = place_de_la_bulle(_zone, _bulle.get_combined_minimum_size(), size)
	queue_redraw()


## Au-dessus, au-dessous, à droite ou à gauche de la zone, sans la couvrir ; au centre sans zone.
static func place_de_la_bulle(zone: Rect2, taille: Vector2, vue: Vector2) -> Vector2:
	var centre := (vue - taille) / 2.0
	var limite := (vue - taille - Vector2(16, 16)).max(Vector2(16, 16))
	if not zone.has_area():
		return centre.clamp(Vector2(16, 16), limite)
	var x := clampf(zone.get_center().x - taille.x / 2.0, 16.0, limite.x)
	var y := clampf(zone.get_center().y - taille.y / 2.0, 16.0, limite.y)
	var permis := Rect2(Vector2.ZERO, vue)
	for place: Vector2 in [Vector2(x, zone.end.y + 18), Vector2(x, zone.position.y - taille.y - 18),
			Vector2(zone.end.x + 18, y), Vector2(zone.position.x - taille.x - 18, y)]:
		if permis.encloses(Rect2(place, taille)):
			return place
	return centre.clamp(Vector2(16, 16), limite)


func _draw() -> void:
	var voile := Color("#120804c0")
	if not _zone.has_area():
		draw_rect(Rect2(Vector2.ZERO, size), voile)
		return
	var z := _zone
	draw_rect(Rect2(0, 0, size.x, z.position.y), voile)
	draw_rect(Rect2(0, z.end.y, size.x, size.y - z.end.y), voile)
	draw_rect(Rect2(0, z.position.y, z.position.x, z.size.y), voile)
	draw_rect(Rect2(z.end.x, z.position.y, size.x - z.end.x, z.size.y), voile)
	draw_rect(z, ThemeJeu.CHOISI, false, 4.0)


## La zone couverte par un ou plusieurs contrôles visibles (vide si aucun ne l'est).
static func zone_des(controles: Array) -> Rect2:
	var zone := Rect2()
	for c: Variant in controles:
		if not is_instance_valid(c) or not (c as Control).is_visible_in_tree():
			continue
		var r := (c as Control).get_global_rect()
		zone = r if not zone.has_area() else zone.merge(r)
	return zone
