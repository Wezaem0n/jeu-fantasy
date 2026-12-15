class_name EcranInventaire
extends Control
## L'inventaire du groupe (R11 de [03], Proposé (provisoire)) : pour chaque personnage, ce qu'il porte,
## son sac et sa charge ; puis le coffre de la ville (en ville) et le butin au sol de la
## case. Chaque bouton donne un ordre à la partie (OrdreEquiper, OrdreDeplacerObjet,
## OrdreRamasser) : l'écran ne change jamais la partie lui-même. Construit en code.

signal ferme()

const NOMS_EMPLACEMENTS: Dictionary = {"armure": "Armure", "bouclier": "Bouclier", "main_principale": "Main principale",
	"seconde_main": "Seconde main", "munitions": "Munitions", "cape": "Cape", "amulette": "Amulette",
	"anneau_1": "Anneau 1", "anneau_2": "Anneau 2"}

var partie: Partie
## Le dernier message montré (raison d'un refus, ou ce qui vient d'être fait).
var message: String = ""

var _liste: VBoxContainer
var _message: Label


func ouvrir(partie_en_cours: Partie) -> void:
	partie = partie_en_cours
	if _liste == null:
		_construire()
	_rafraichir()


## Donne un ordre à la partie et rafraîchit l'écran. Renvoie la raison d'un refus, ou "".
func donner(ordre: Ordre) -> String:
	var raison := partie.executer(ordre)
	message = raison
	if _message:
		_message.text = raison
	_rafraichir()
	return raison


func nom_objet(o: Dictionary) -> String:
	var nom := str(o["nom"]) if o.has("nom") else Inventaire.nom_objet(str(o.get("objet", "")), partie.catalogue)
	if o.has("valeur_pc"):
		nom += ", %s" % Marchand.en_pieces(int(o["valeur_pc"]))
	var etat := str(o.get("etat", "neuf"))
	var texte := nom if etat == "neuf" else "%s (%s)" % [nom, etat.replace("use", "usé").replace("abime", "abîmé").replace("casse", "cassé")]
	if not Inventaire.est_unique(o) and int(o.get("nombre", 1)) > 1:
		texte = "%d × %s" % [int(o["nombre"]), texte]
	return texte


## La ligne de charge d'un personnage : « 32 / 112 kg », et « surchargé » au-delà.
func ligne_de_charge(p: Personnage) -> String:
	var charge := Inventaire.charge_kg(p, partie.catalogue)
	var capacite := Inventaire.capacite_kg(p, partie.reglages)
	return "Charge %s / %s kg%s" % [_kg(charge), _kg(capacite), " : surchargé, le groupe marche 1 case par action" if charge > capacite else ""]


static func _kg(valeur: float) -> String:
	return str(snappedf(valeur, 0.1)).trim_suffix(".0")


func _ready() -> void:
	if _liste == null:
		_construire()
	if partie == null:
		ouvrir(Partie.lancer(Lancement.new(2024, {"nom": "Aldric", "espece": "especes-humain",
			"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), Catalogue.depuis_dossier()))


func _construire() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fond := ColorRect.new()
	fond.color = Color(0.12, 0.12, 0.14)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var defilement := ScrollContainer.new()
	defilement.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(defilement)
	var marges := MarginContainer.new()
	marges.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for cote in ["left", "right", "top", "bottom"]:
		marges.add_theme_constant_override("margin_" + cote, 24)
	defilement.add_child(marges)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	marges.add_child(colonne)
	var entete := HBoxContainer.new()
	colonne.add_child(entete)
	var titre := Label.new()
	titre.text = "Inventaire"
	titre.add_theme_font_size_override("font_size", 24)
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entete.add_child(titre)
	var fermer := Button.new()
	fermer.text = "Fermer"
	fermer.pressed.connect(func() -> void: ferme.emit())
	entete.add_child(fermer)
	_message = Label.new()
	_message.add_theme_color_override("font_color", Color(1, 0.75, 0.4))
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(_message)
	_liste = VBoxContainer.new()
	_liste.add_theme_constant_override("separation", 14)
	colonne.add_child(_liste)


func _rafraichir() -> void:
	if _liste == null or partie == null:
		return
	for enfant in _liste.get_children():
		enfant.queue_free()
	var bourse := Label.new()
	bourse.text = "Bourse commune : %s" % Marchand.en_pieces(partie.tresor_pc)
	_liste.add_child(bourse)
	for p in partie.groupe:
		_liste.add_child(_bloc_personnage(p))
	var b := partie.butin_sur(partie.position)
	if not b.is_empty():
		_liste.add_child(_bloc_sol(b))
	if partie.en_ville():
		_liste.add_child(_bloc_coffre())


func _section(titre: String) -> VBoxContainer:
	var boite := VBoxContainer.new()
	var etiquette := Label.new()
	etiquette.text = titre
	etiquette.add_theme_font_size_override("font_size", 18)
	boite.add_child(etiquette)
	return boite


func _ligne(texte: String) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.custom_minimum_size.x = 320
	ligne.add_child(etiquette)
	return ligne


func _bouton(ligne: HBoxContainer, texte: String, ordre: Ordre) -> void:
	var bouton := Button.new()
	bouton.text = texte
	bouton.pressed.connect(func() -> void: donner(ordre))
	ligne.add_child(bouton)


func _bloc_personnage(p: Personnage) -> VBoxContainer:
	var boite := _section("%s : %s" % [p.nom, ligne_de_charge(p)])
	for emplacement in Inventaire.EMPLACEMENTS:
		var o := Inventaire.porte(p, emplacement)
		if o.is_empty():
			continue
		var ligne := _ligne("%s : %s%s" % [NOMS_EMPLACEMENTS[emplacement], nom_objet(o), " (harmonisé)" if p.harmonises.has(o["uid"]) else ""])
		_bouton(ligne, "Ranger", OrdreEquiper.new(p.identifiant, emplacement))
		boite.add_child(ligne)
	if p.sac.is_empty():
		boite.add_child(_ligne("Sac vide."))
	for o in p.sac:
		var ligne := _ligne("Sac : %s" % nom_objet(o))
		var fiche := partie.catalogue.fiche(StringName(str(o["objet"]))) if partie.catalogue.a(StringName(str(o["objet"]))) else null
		var uid := str(o.get("uid", ""))
		for emplacement in Inventaire.emplacements_pour(fiche):
			_bouton(ligne, "Porter (%s)" % NOMS_EMPLACEMENTS[emplacement].to_lower(),
				OrdreEquiper.new(p.identifiant, emplacement, uid, "" if not uid.is_empty() else str(o["objet"]), str(o["etat"])))
		for autre in partie.groupe:
			if autre != p:
				_bouton(ligne, "Donner à %s" % autre.nom, _deplacer(o, p.identifiant, autre.identifiant))
		_bouton(ligne, "Laisser au sol", _deplacer(o, p.identifiant, OrdreDeplacerObjet.SOL))
		if partie.en_ville():
			_bouton(ligne, "Au coffre", _deplacer(o, p.identifiant, OrdreDeplacerObjet.COFFRE))
		boite.add_child(ligne)
	return boite


## L'ordre qui déplace un objet unique, ou toute une pile.
func _deplacer(o: Dictionary, de: String, vers: String) -> OrdreDeplacerObjet:
	if Inventaire.est_unique(o):
		return OrdreDeplacerObjet.new(de, vers, str(o["uid"]))
	return OrdreDeplacerObjet.new(de, vers, "", str(o["objet"]), str(o["etat"]), int(o["nombre"]))


func _bloc_sol(b: Dictionary) -> VBoxContainer:
	var frais := bool(b["frais"])
	var boite := _section("Butin au sol" + (" (à partager)" if frais else " (laissé le jour %d)" % int(b["jour_depose"])))
	if int(b["or_pc"]) > 0:
		boite.add_child(_ligne("Or : %s" % Marchand.en_pieces(int(b["or_pc"]))))
	var heros := partie.heros_principal()
	for o: Dictionary in b["objets"]:
		var ligne := _ligne(nom_objet(o))
		if frais:
			for p in partie.groupe:
				_bouton(ligne, "À %s" % p.nom, _deplacer(o, OrdreDeplacerObjet.SOL, p.identifiant))
		boite.add_child(ligne)
	if not frais and heros:
		var ligne := _ligne("Tout reprendre prend une action.")
		_bouton(ligne, "Ramasser (1 action)", OrdreRamasser.new(heros.identifiant))
		boite.add_child(ligne)
	return boite


func _bloc_coffre() -> VBoxContainer:
	var boite := _section("Coffre de la ville")
	if partie.coffre.is_empty():
		boite.add_child(_ligne("Vide."))
	for o in partie.coffre:
		var ligne := _ligne(nom_objet(o))
		for p in partie.groupe:
			_bouton(ligne, "À %s" % p.nom, _deplacer(o, OrdreDeplacerObjet.COFFRE, p.identifiant))
		if Inventaire.est_unique(o) and o.has("valeur_pc"):
			_bouton(ligne, "Vendre", OrdreVendre.unique(str(o["uid"])))
		boite.add_child(ligne)
	return boite
