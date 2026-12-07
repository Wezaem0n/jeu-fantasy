extends Node2D
## Scène principale du prototype : relie la carte, le héros, la caméra et l'interface.
##
## Commandes :
##   - Clic gauche sur le héros : le sélectionner (ou le désélectionner).
##   - Clic gauche sur une case en surbrillance : y aller.
##   - Échap : désélectionner.
##   - Espace ou Entrée : finir le tour (le héros récupère ses points de mouvement).
##   - R : nouvelle carte (nouvelle seed).
##
## La carte est celle d'une partie (CarteMonde, tâche 6.8) : tirée de la seed par
## Hasard, biomes et coûts pris dans les fiches Environnement, ville au centre.

@onready var carte: Carte = $Carte
@onready var surbrillance: Surbrillance = $Surbrillance
@onready var heros: Heros = $Heros
@onready var camera: CameraCarte = $Camera
@onready var texte_case: Label = %TexteCase
@onready var texte_heros: Label = %TexteHeros
@onready var bouton_fin_tour: Button = %BoutonFinTour
@onready var bouton_nouvelle_carte: Button = %BoutonNouvelleCarte

var tour: int = 1
var catalogue: Catalogue
var monde: CarteMonde


func _ready() -> void:
	bouton_fin_tour.pressed.connect(finir_tour)
	bouton_nouvelle_carte.pressed.connect(nouvelle_carte)
	heros.deplacement_termine.connect(_apres_deplacement)
	nouvelle_carte()


func nouvelle_carte() -> void:
	if catalogue == null:
		catalogue = Catalogue.depuis_dossier()
	monde = CarteMonde.generer(Hasard.seed_aleatoire(), catalogue, Reglages.charger())
	carte.afficher_monde(monde, catalogue)
	heros.points_mouvement_max = CarteMonde.POINTS_PAR_JOUR
	tour = 1
	heros.selectionne = false
	heros.nouveau_tour()
	heros.placer(carte.case_de_depart())
	camera.definir_limites(carte.limites_en_pixels())
	camera.centrer_sur(heros.position)
	_mettre_a_jour_atteignables()
	_mettre_a_jour_interface()


func finir_tour() -> void:
	if heros.en_mouvement:
		return
	tour += 1
	heros.nouveau_tour()
	_mettre_a_jour_atteignables()
	_mettre_a_jour_interface()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_survoler(carte.get_global_mouse_position())
	elif event is InputEventMouseButton:
		var bouton := event as InputEventMouseButton
		if bouton.button_index == MOUSE_BUTTON_LEFT and bouton.pressed:
			_cliquer(GrilleHex.pixel_vers_case(carte.get_global_mouse_position()))
	elif event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_ESCAPE:
				_selectionner(false)
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				finir_tour()
			KEY_R:
				nouvelle_carte()


func _cliquer(case_carte: Vector2i) -> void:
	if heros.en_mouvement or not carte.case_existe(case_carte):
		return
	if case_carte == heros.case_actuelle:
		_selectionner(not heros.selectionne)
	elif heros.selectionne and surbrillance.atteignables.has(case_carte):
		var chemin := Carte.chemin_depuis(surbrillance.atteignables, case_carte)
		surbrillance.atteignables = {}
		surbrillance.chemin = []
		surbrillance.queue_redraw()
		heros.suivre_chemin(chemin, carte)


func _selectionner(oui: bool) -> void:
	heros.selectionne = oui
	_mettre_a_jour_atteignables()


func _apres_deplacement() -> void:
	_mettre_a_jour_atteignables()
	_survoler(carte.get_global_mouse_position())
	_mettre_a_jour_interface()


func _mettre_a_jour_atteignables() -> void:
	if heros.selectionne and not heros.en_mouvement:
		surbrillance.atteignables = carte.cases_atteignables(
			heros.case_actuelle, heros.points_mouvement, heros.mode_deplacement
		)
	else:
		surbrillance.atteignables = {}
	surbrillance.chemin = []
	surbrillance.queue_redraw()


func _survoler(point: Vector2) -> void:
	var case_carte := GrilleHex.pixel_vers_case(point)
	if not carte.case_existe(case_carte):
		case_carte = Vector2i(-1, -1)
	if case_carte == surbrillance.case_survolee:
		return
	surbrillance.case_survolee = case_carte
	if surbrillance.atteignables.has(case_carte):
		surbrillance.chemin = Carte.chemin_depuis(surbrillance.atteignables, case_carte)
	else:
		surbrillance.chemin = []
	surbrillance.queue_redraw()
	_mettre_a_jour_interface()


func _mettre_a_jour_interface() -> void:
	texte_heros.text = "Tour %d  ·  %s  ·  Mouvement : %d / %d" % [
		tour, heros.nom_affiche, heros.points_mouvement, heros.points_mouvement_max
	]
	var case_carte := surbrillance.case_survolee
	if not carte.case_existe(case_carte):
		texte_case.text = "Survole une case pour voir son terrain."
		return
	var biome := carte.biome_de(case_carte)
	var type_case := carte.type_de(case_carte)
	var cout := "infranchissable à pied"
	if type_case.est_franchissable("marche"):
		cout = "coût %d" % type_case.cout_deplacement
	texte_case.text = "%s — %s (%s)" % [biome.nom, type_case.nom, cout]
	if monde:
		var axiale := GrilleHex.case_vers_axial(case_carte)
		texte_case.text += "  ·  anneau %d, zone %d" % [monde.anneau(axiale), monde.zone_de(axiale)]
	if type_case.bonus_defense != 0:
		texte_case.text += "  ·  défense %+d" % type_case.bonus_defense
