class_name MenuPause
extends Control
## Le menu de pause (bouton « Menu » ou Échap) : reprendre, paramètres, aide, menu principal.
## Le jeu est au tour par tour : rien n'avance derrière.

signal ferme
signal parametres(onglet: String)
signal menu_principal


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var voile := ColorRect.new()
	voile.color = ThemeJeu.VOILE
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(voile)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var feuille := ThemeJeu.boite()
	feuille.custom_minimum_size.x = 460
	centre.add_child(feuille)
	var c := ThemeJeu.colonne(14)
	feuille.add_child(c)
	var t := ThemeJeu.titre("Pause", 46, ThemeJeu.TITRE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(t)
	var reprendre := ThemeJeu.bouton_principal("Reprendre", 28)
	reprendre.pressed.connect(func() -> void: ferme.emit())
	c.add_child(reprendre)
	for choix: Array in [["Paramètres", "parametres"], ["Touches", "touches"], ["Aide", "aide"]]:
		var b := ThemeJeu.bouton(str(choix[0]), 22)
		b.custom_minimum_size.y = 54
		b.pressed.connect(func() -> void: parametres.emit(choix[1]))
		c.add_child(b)
	var quitter := ThemeJeu.bouton("Retour au menu principal", 22)
	quitter.custom_minimum_size.y = 54
	quitter.pressed.connect(func() -> void: menu_principal.emit())
	c.add_child(quitter)
	var note := ThemeJeu.texte("Ta partie est enregistrée toute seule.", 18, ThemeJeu.TEXTE_DOUX)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(note)


func _unhandled_key_input(event: InputEvent) -> void:
	var touche := event as InputEventKey
	if touche.pressed and touche.keycode != KEY_F11:
		get_viewport().set_input_as_handled()
		if touche.keycode == KEY_ESCAPE and not touche.echo:
			ferme.emit()
