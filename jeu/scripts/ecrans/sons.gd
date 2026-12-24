class_name Sons
extends Node
## Le son du jeu : une musique à la fois, en fondu, et de courts bruitages. Jeu pose ce nœud
## une seule fois ; les écrans appellent Sons.musique() et Sons.jouer() sans le connaître.
## Sans ce nœud (tests, scènes d'essai) ou sans le fichier, il ne se passe rien.
##
## Les volumes viennent de ReglagesJoueur. Rien ici ne change une règle ni la partie.
## Fichiers : sons/musiques/<nom>.ogg et sons/bruitages/<nom>_<n>.ogg (n = 1, 2, 3… : des
## variantes jouées à tour de rôle). Sources et licences : sons/CREDITS.md.

const DOSSIER_MUSIQUES := "res://sons/musiques/"
const DOSSIER_BRUITAGES := "res://sons/bruitages/"
const MUSIQUES: Array[String] = ["menu", "ville", "carte", "combat", "finale"]
## Chaque bruitage et son volume propre, en décibels.
const BRUITAGES := {
	"clic": -8.0, "des": 0.0, "pas": -8.0, "journee": -4.0,
	"coup": -2.0, "tir": -3.0, "sort": -4.0, "feu": -3.0, "touche": -2.0, "chute": -2.0,
	"victoire": -2.0, "defaite": -2.0, "alerte": -3.0,
	"or": -4.0, "quete": -4.0, "niveau": -3.0,
}
## Ce qu'annonce la partie (Bus) et le bruitage qui va avec.
const ANNONCES := {
	&"marche": "pas", &"aube": "journee", &"vente": "or", &"achat": "or",
	&"quete_acceptee": "quete", &"quete_reussie": "quete", &"niveau_gagne": "niveau",
	&"raid_annonce": "alerte", &"rencontre": "alerte", &"rencontre_de_nuit": "alerte",
}
const FONDU := 1.2
const SILENCE := -60.0
const VOIX := 8
## Le même bruitage deux fois en moins de temps que ça (ms) ne s'entend qu'une fois.
const ECART_MIN := 70
## Une longue marche en combat ne martèle pas : un bruit de pas à la fois.
const ECARTS := {"pas": 450}

static var _instance: Sons

var _lecteurs: Array[AudioStreamPlayer] = []
var _lecteur_actif: int = 0
var _musique_voulue: String = ""
var _musique_jouee: String = ""
## Où chaque musique s'est arrêtée : la carte reprend là où le combat l'a coupée.
var _reprises: Dictionary = {}
var _fondu: Tween
var _voix: Array[AudioStreamPlayer] = []
var _prochaine_voix: int = 0
## nom → [AudioStream]
var _bruitages: Dictionary = {}
var _tours: Dictionary = {}
var _derniers: Dictionary = {}


# --- Ce qu'appellent les écrans -------------------------------------------------------------

## La musique du moment, ou "" pour le silence. Demander celle qui joue déjà ne change rien.
static func musique(nom: String) -> void:
	if is_instance_valid(_instance) and _instance._musique_voulue != nom:
		_instance._musique_voulue = nom
		# À la fin de l'image : un écran qui se ferme pour un autre ne coupe pas la musique.
		_instance._changer_de_musique.call_deferred()


static func jouer(nom: String) -> void:
	if is_instance_valid(_instance):
		_instance._jouer(nom)


## À brancher sur Bus.evenement.
static func sur_annonce(nom: StringName, _donnees: Dictionary) -> void:
	if ANNONCES.has(nom):
		jouer(ANNONCES[nom])


## À brancher sur SceneDeCombat.evenement_joue.
static func sur_evenement_de_combat(e: Dictionary) -> void:
	var nom := bruitage_de_combat(e)
	if not nom.is_empty():
		jouer(nom)


## Le bruitage d'un événement montré par SceneDeCombat, ou "".
static func bruitage_de_combat(e: Dictionary) -> String:
	match e.get("nom", &""):
		&"deplacement": return "pas"
		&"sort": return _sort(e)
		&"attaque":
			if bool(e.get("magie", false)):
				return _sort(e)
			return "tir" if bool(e.get("de_loin", false)) else "coup"
		&"degats":
			if int(e.get("degats", 0)) <= 0:
				return ""
			return "touche" if int(e.get("pv", 0)) > 0 else "chute"
	return ""


static func _sort(e: Dictionary) -> String:
	return "feu" if str(e.get("type", "")) == "feu" else "sort"


## Les volumes choisis par le joueur (0 = coupé).
static func regler_volumes(volume_musique: float, volume_bruitages: float) -> void:
	for v: Array in [["Musique", volume_musique], ["Bruitages", volume_bruitages]]:
		var bus := _bus(v[0])
		AudioServer.set_bus_mute(bus, float(v[1]) <= 0.0)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(float(v[1]), 0.001)))


static func _bus(nom: String) -> int:
	var i := AudioServer.get_bus_index(nom)
	if i < 0:
		i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, nom)
		AudioServer.set_bus_send(i, &"Master")
	return i


# --- Le nœud ------------------------------------------------------------------------------

func _init() -> void:
	name = "Sons"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bus("Musique")
	_bus("Bruitages")
	for i in 2:
		_lecteurs.append(_lecteur("Musique"))
	for i in VOIX:
		_voix.append(_lecteur("Bruitages"))


func _lecteur(bus: String) -> AudioStreamPlayer:
	var l := AudioStreamPlayer.new()
	l.bus = bus
	add_child(l)
	return l


func _enter_tree() -> void:
	_instance = self
	get_tree().node_added.connect(_sur_noeud)
	for nom: String in BRUITAGES:
		_bruitages[nom] = _variantes(nom)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_sur_noeud)
	if _instance == self:
		_instance = null


## Tous les boutons du jeu font le même clic, sans que les écrans aient à y penser.
func _sur_noeud(noeud: Node) -> void:
	if noeud is BaseButton and not (noeud as BaseButton).pressed.is_connected(_clic):
		(noeud as BaseButton).pressed.connect(_clic)


func _clic() -> void:
	_jouer("clic")


func _variantes(nom: String) -> Array[AudioStream]:
	var trouvees: Array[AudioStream] = []
	var n := 1
	while ResourceLoader.exists("%s%s_%d.ogg" % [DOSSIER_BRUITAGES, nom, n]):
		trouvees.append(load("%s%s_%d.ogg" % [DOSSIER_BRUITAGES, nom, n]))
		n += 1
	return trouvees


func _jouer(nom: String) -> void:
	var variantes: Array = _bruitages.get(nom, [])
	var maintenant := Time.get_ticks_msec()
	if variantes.is_empty():
		return
	if _derniers.has(nom) and maintenant - int(_derniers[nom]) < int(ECARTS.get(nom, ECART_MIN)):
		return
	_derniers[nom] = maintenant
	var tour := int(_tours.get(nom, 0))
	_tours[nom] = tour + 1
	var voix := _voix[_prochaine_voix]
	_prochaine_voix = (_prochaine_voix + 1) % VOIX
	voix.stream = variantes[tour % variantes.size()]
	voix.volume_db = BRUITAGES[nom]
	voix.play()


func _changer_de_musique() -> void:
	if _musique_voulue == _musique_jouee or not is_inside_tree():
		return
	var ancien := _lecteurs[_lecteur_actif]
	if ancien.playing:
		_reprises[_musique_jouee] = ancien.get_playback_position()
	_musique_jouee = _musique_voulue
	_lecteur_actif = 1 - _lecteur_actif
	var nouveau := _lecteurs[_lecteur_actif]
	if _fondu:
		_fondu.kill()
	nouveau.stop()
	_fondu = create_tween().set_parallel()
	_fondu.tween_property(ancien, "volume_db", SILENCE, FONDU).set_ease(Tween.EASE_IN)
	var chemin := DOSSIER_MUSIQUES + _musique_jouee + ".ogg"
	if ResourceLoader.exists(chemin):
		var flux: AudioStream = load(chemin)
		if flux is AudioStreamOggVorbis:
			(flux as AudioStreamOggVorbis).loop = true
		nouveau.stream = flux
		nouveau.volume_db = SILENCE
		# Un combat recommence toujours au début ; les lieux reprennent.
		nouveau.play(0.0 if _musique_jouee in ["combat", "finale"] else float(_reprises.get(_musique_jouee, 0.0)))
		_fondu.tween_property(nouveau, "volume_db", 0.0, FONDU * 0.5).set_ease(Tween.EASE_OUT)
	_fondu.chain().tween_callback(ancien.stop)
