class_name Combattant
extends RefCounted
## Une créature sur le plan de combat : héros, compagnon ou monstre.
##
## Ses chiffres de base ne changent pas pendant le combat ; CA, attaque et vitesse se
## recalculent à chaque lecture à partir des modificateurs actifs (règle commune de
## [02] : rien n'est écrit en dur, rien n'est à défaire quand un effet tombe).

const JOUEUR: StringName = &"joueur"
const MONSTRES: StringName = &"monstres"
## Rangs de fiche qui font d'un monstre le chef de son groupe (moral).
const RANGS_DE_CHEF: Array[String] = ["elite", "chef", "boss"]
## Allonge la plus longue d'une attaque au contact, en cases (3 = 4,5 m, géants).
const ALLONGE_MAX: int = 3

var id: String = ""
var nom: String = ""
var camp: StringName = MONSTRES
## Vrai pour un personnage à niveau du joueur : à 0 PV il tombe et lutte contre la mort.
var est_personnage: bool = false
var personnage: Personnage
## Fiche d'origine : les monstres d'une même fiche partagent leur jet d'initiative.
var fiche_id: StringName = &""
## Pour une variante (bandit, dragonnet…), la fiche de sa famille : profil d'IA et portrait.
var fiche_mere: StringName = &""
var niveau: int = 1
var maitrise: int = 2

var pv: int = 1
var pv_max: int = 1
## PV max de la fiche (ou du personnage) au début du combat : seuil des dégâts massifs, même
## si une Absorption de vie baisse pv_max ([02], Mort rare, 14 déc.).
var pv_max_fiche: int = 1
## Points de Force perdus (Drain de Force de l'ombre) pendant ce combat.
var force_perdue: int = 0
## Case au début du tour et types de dégâts subis depuis le début du tour (Charge, Bond,
## Régénération).
## Marque du chasseur ou Maléfice posé par cette créature : {cible, des (Vector3i), type, origine}.
var marque: Dictionary = {}
var case_debut_tour: Vector2i = Vector2i.ZERO
var types_subis: Dictionary = {}
var ca_base: int = 10
var vitesse_base: int = 6 ## en cases de 1,5 m
var caracteristiques: Dictionary = {}
var sauvegardes_maitrisees: Array[String] = []
## Bonus de sauvegarde écrits sur la fiche d'un monstre (SRD 5.2, « jets_de_sauvegarde ») :
## ils remplacent modificateur + maîtrise.
var sauvegardes_fiche: Dictionary = {}
## Multiattaque « (ou Griffe paralysante) » : une attaque qui est une action à part, hors
## de la série (goule 2024 : Griffe seule, ou 2 Morsures). Nom normalisé, ou "".
var attaque_a_part: String = ""
## {nom, bonus, des (Vector3i), portee, type, qualite}
var attaques: Array[Dictionary] = []
## Les fiches Capacité de la créature (pouvoirs, actions de classe).
var capacites: Array[FicheData] = []
var profil: String = "agressif"
## Profil d'IA de [02] (ProfilsIA) : rôle (melee, polyvalent, lanceur), héros à terre
## (« ignore » : jamais frappé avec la Mort rare ; « achever » : frappé s'il n'a pas mieux à
## faire), cibles préférées dans l'ordre, moral.
var role: String = "polyvalent"
var a_terre: String = "ignore"
var cibles_preferees: Array = []
var moral_immunise: bool = false
## Esprit libre (groupe sans religion, Religions.esprit_libre) : avantage à certaines sauvegardes.
var esprit_libre: bool = false
var repli_sous_25: bool = false
var avantage_moral: int = 0
## Déjà passé sous 25 % de ses PV (test de moral individuel fait).
var moral_sous_25_teste: bool = false
var intelligence: int = 10
var type_creature: String = ""
var est_chef: bool = false
var taille: int = 1
## Type de dégâts -> % retiré (50 = résistance, 100 = immunité, −100 = vulnérabilité).
var resistances: Dictionary = {}
var immunites_etats: Array = []

var case: Vector2i = Vector2i.ZERO
var initiative: int = 0
## Id d'état (etats-a-terre…) -> {fin, round, source}.
var etats: Dictionary = {}
## Modificateurs actifs : {nom, chiffre, valeur, condition, fin, round, source}.
var modificateurs: Array[Dictionary] = []

# Ce qu'il reste à jouer ce tour-ci.
var actions: int = 0
var actions_bonus: int = 0
var reaction: bool = true
var deplacement: int = 0
## Utilisations limitées : clé -> nombre restant (second souffle, fougue, recharges).
var ressources: Dictionary = {}
## Effets limités à 1 fois par tour déjà utilisés ce tour (id de brique).
var deja_ce_tour: Dictionary = {}

var jets_reussis: int = 0
var jets_rates: int = 0
var stable: bool = false
var mort: bool = false
var sorti: bool = false ## a quitté le plan (fuite)
var en_fuite: bool = false ## moral brisé : cherche à sortir
var rendu: bool = false
var surpris: bool = false
var cause_de_mort: String = ""
## Sorts à mana (fiches Sort) : mana disponible au début du combat et maintenant, niveau
## de sort maximum, caractéristique d'incantation.
var sorts: Array[FicheData] = []
var mana_depart: int = 0
var mana: int = 0
var sort_max: int = 0
var carac_incantation: String = "intelligence"
## Vision dans le noir, en cases (0 = aucune), et torche allumée (lumière vive sur 4 cases,
## faible sur 4 de plus ; [02] 2.3 et D&D).
var vision_nuit: int = 0
var torche: bool = false
## Caché (action Se cacher) : le total de son jet de Discrétion, 0 s'il ne l'est pas.
var cache: int = 0
## Attaque supplémentaire : attaques de l'action Attaquer, et celles qui restent ce tour.
var attaques_par_action: int = 1
var attaques_restantes: int = 0
## Dons de palier joués en combat (DonsPalier) : Vif, Tacticien (alliés à 9 m), Œil exercé,
## Concentration de maître, Insaisissable.
var bonus_initiative: int = 0
## Malus d'épuisement aux jets d20 (sauvegardes ; déjà retiré des attaques et de l'initiative).
var malus_d20: int = 0
var initiative_aux_allies: int = 0
var bonus_perception_passive: int = 0
var avantage_concentration: bool = false
## PV temporaires (Vigueur fiélonne) : perdus avant les PV, sans soin possible.
var pv_temporaires: int = 0
## PV max ajoutés par Aide pendant ce combat (retirés au retour dans la partie).
var pv_max_aide: int = 0
## Doubles illusoires d'Image miroir encore debout.
var images_miroir: int = 0
var insaisissable: bool = false
## Malus de Discrétion de l'armure portée (≤ 0, fiches de [05]).
var malus_discretion: int = 0
## Sans armure (CA 10 + Dex) : Armure de mage s'applique. armure_de_mage : elle est active.
var sans_armure: bool = false
var armure_de_mage: bool = false
## Le sort dont le lanceur garde la concentration (Sommeil…), ou &"".
var concentration: StringName = &""


## Encore dans le combat : ni mort, ni sorti, ni rendu (peut être à terre à 0 PV).
func est_present() -> bool:
	return not mort and not sorti and not rendu


## Conscient et capable d'agir.
func est_debout() -> bool:
	return est_present() and pv > 0 and not a_etat(&"etats-inconscient") and not a_etat(&"etats-neutralise") \
		and not a_etat(&"etats-petrifie")


## Neutralisé au sens de D&D (neutralisé, inconscient, paralysé, pétrifié, étourdi) : les
## capacités « si pas neutralisé » (Évasion, Insaisissable) ne jouent pas.
func a_etat_neutralisant() -> bool:
	return pv <= 0 or [&"etats-neutralise", &"etats-inconscient", &"etats-paralyse", &"etats-petrifie", &"etats-etourdi"].any(
		func(e: StringName) -> bool: return a_etat(e))


func a_etat(etat: StringName) -> bool:
	return etats.has(etat)


func modificateur_de(carac: String) -> int:
	return Personnage.modificateur_de(valeur_de(carac))


## La valeur d'une caractéristique, Force drainée comprise.
func valeur_de(carac: String) -> int:
	return int(caracteristiques.get(carac, 10)) - (force_perdue if carac == "force" else 0)


## Perd de la Force (Drain de Force) : les attaques à la Force baissent avec le modificateur
## (toucher et dégâts, D&D 2024).
func perdre_force(perte: int) -> void:
	var avant := modificateur_de("force")
	force_perdue += perte
	var ecart := modificateur_de("force") - avant
	if ecart == 0:
		return
	for attaque: Dictionary in attaques:
		if str(attaque.get("carac", "")) == "force":
			attaque["bonus"] = int(attaque["bonus"]) + ecart
			var des: Vector3i = attaque["des"]
			attaque["des"] = Vector3i(des.x, des.y, des.z + ecart)


## Bonus à une sauvegarde : modificateur, plus la maîtrise si la classe la maîtrise.
func bonus_sauvegarde(carac: String) -> int:
	if sauvegardes_fiche.has(carac):
		# La Force drainée compte encore (modificateur de la fiche moins celui d'aujourd'hui).
		var drain := modificateur_de(carac) - Personnage.modificateur_de(int(caracteristiques.get(carac, 10))) if carac == "force" else 0
		return int(sauvegardes_fiche[carac]) + drain + total_modificateurs("sauvegarde") - malus_d20
	return modificateur_de(carac) + (maitrise if sauvegardes_maitrisees.has(carac) else 0) + total_modificateurs("sauvegarde") - malus_d20


## Somme des modificateurs actifs d'un chiffre (ca, attaque, degats, vitesse…).
## Deux effets du même nom ne se cumulent pas : on garde le plus fort.
func total_modificateurs(chiffre: String) -> int:
	var par_nom := {}
	for modif in modificateurs:
		if modif.get("chiffre") == chiffre and (modif.get("valeur") is int or modif.get("valeur") is float):
			var nom_modif: String = modif.get("nom", "")
			par_nom[nom_modif] = maxi(int(par_nom.get(nom_modif, -1000)), int(modif["valeur"]))
	var total := 0
	for valeur: int in par_nom.values():
		total += valeur
	return total


func a_modificateur(chiffre: String, valeur: Variant = null) -> bool:
	for modif in modificateurs:
		if modif.get("chiffre") == chiffre and (valeur == null or modif.get("valeur") == valeur):
			return true
	return false


## Armure de mage (D&D) : CA de base 13 + Dex, sans armure. Renvoie vrai si elle change la CA.
func revetir_armure_de_mage() -> bool:
	if not sans_armure or armure_de_mage:
		return false
	armure_de_mage = true
	modificateurs.append({"nom": "Armure de mage", "chiffre": "ca", "valeur": 3, "fin": "", "proprietaire": id,
		"origine": "sorts-armure-de-mage"})
	return true


func ca() -> int:
	return ca_base + total_modificateurs("ca")


func vitesse() -> int:
	var v := maxi(0, vitesse_base + total_modificateurs("vitesse"))
	if a_etat(&"etats-entrave") or a_etat(&"etats-agrippe"):
		return 0
	return v


## Les dégâts après résistance, vulnérabilité ou immunité. non_magique : coup d'arme
## ordinaire (Immunité aux armes ordinaires du loup-garou, Intangible de l'ombre).
func degats_apres_resistance(degats: int, type_degats: String, non_magique: bool = false) -> int:
	var retire := int(resistances.get(type_degats, 0))
	var physique := type_degats in ["contondant", "perforant", "tranchant"]
	for modif in modificateurs:
		var valeur: Variant = modif.get("valeur")
		match str(modif.get("chiffre", "")):
			"immunite":
				if str(valeur) == type_degats or (physique and non_magique and str(valeur).begins_with("contondant_perforant_tranchant_non_magiques")):
					retire = maxi(retire, 100)
			"resistances":
				for entree: Variant in (valeur if valeur is Array else [valeur]):
					if str(entree) == type_degats or (physique and non_magique and str(entree).begins_with("contondant_perforant_tranchant_non_magiques")):
						retire = maxi(retire, 50)
	if retire >= 100:
		return 0
	if retire <= -100:
		return degats * 2
	if retire >= 50:
		return degats / 2
	return degats


func capacite(id_capacite: StringName) -> FicheData:
	for fiche in capacites:
		if fiche.identifiant == id_capacite:
			return fiche
	return null


func attaques_au_contact() -> Array[Dictionary]:
	return attaques.filter(func(a: Dictionary) -> bool: return Combattant.est_au_contact(a))


func attaques_a_distance() -> Array[Dictionary]:
	return attaques.filter(func(a: Dictionary) -> bool: return not Combattant.est_au_contact(a))


## Une attaque au contact, allonge comprise (Massue du géant à 3 cases, Morsure du dragon à
## 2) ; au-delà de ALLONGE_MAX cases, ou marquée « distance », c'est un tir ou un lancer.
static func est_au_contact(attaque: Dictionary) -> bool:
	return not bool(attaque.get("distance", false)) and int(attaque.get("portee", 1)) <= ALLONGE_MAX


## Un monstre tiré de sa fiche de l'app (stats_combat, attaques, capacités).
static func depuis_monstre(fiche: FicheData, numero: int, catalogue: Catalogue) -> Combattant:
	var c := Combattant.new()
	c.id = "%s-%d" % [fiche.identifiant, numero]
	c.nom = fiche.nom if numero <= 1 else "%s %d" % [fiche.nom, numero]
	c.camp = MONSTRES
	c.fiche_id = fiche.identifiant
	c.fiche_mere = StringName(str(fiche.valeur("variante_de", "")))
	var stats: Dictionary = fiche.valeur("stats_combat", {})
	c.pv_max = maxi(1, int(stats.get("pv_max", 1)))
	c.pv_max_fiche = c.pv_max
	c.pv = c.pv_max
	c.ca_base = int(stats.get("ca", 10))
	c.vitesse_base = int((fiche.valeur("mouvement", {}) as Dictionary).get("marche", 6))
	c.caracteristiques = (fiche.valeur("caracteristiques", {}) as Dictionary).duplicate()
	var bonus_attaque := int(stats.get("bonus_attaque", 0))
	for carac: String in fiche.valeur("jets_de_sauvegarde", {}):
		c.sauvegardes_fiche[carac] = int(fiche.valeur("jets_de_sauvegarde", {})[carac])
	for attaque: Dictionary in fiche.valeur("attaques", []):
		var nom_attaque := str(attaque.get("nom", "Attaque"))
		# Fiches SRD 5.2 de [02] : dés écrits (« 1d6+2 ») et bonus par attaque.
		var des_attaque := RegleReussite.des_depuis_texte(str(attaque.get("des", "")))
		if des_attaque == Vector3i.ZERO:
			des_attaque = RegleReussite.des_depuis_texte(nom_attaque)
		if des_attaque == Vector3i.ZERO:
			des_attaque = RegleReussite.des_depuis_bornes(int(attaque.get("min", 1)), int(attaque.get("max", 1)))
		var ligne := {"nom": nom_attaque.get_slice(" (", 0), "bonus": int(attaque.get("bonus", bonus_attaque)), "des": des_attaque,
			"portee": int(attaque.get("portee", 1)), "type": str(attaque.get("type_degats", "contondant")), "qualite": ""}
		# Dégâts « plus » du même coup (poison, nécrotique…) : un second instant de dégâts.
		var plus: Dictionary = attaque.get("degats_plus", {})
		if not plus.is_empty():
			var des_plus := RegleReussite.des_depuis_texte(str(plus.get("des", "")))
			if des_plus == Vector3i.ZERO:
				des_plus = RegleReussite.des_depuis_bornes(int(plus.get("min", 1)), int(plus.get("max", 1)))
			ligne["degats_plus"] = {"des": des_plus, "type": str(plus.get("type_degats", "poison"))}
		c.attaques.append(ligne)
		# « Corps à corps ou à distance » : la même attaque, lancée jusqu'à portee_distance.
		if int(attaque.get("portee_distance", 0)) > int(ligne["portee"]):
			var lancer := ligne.duplicate(true)
			lancer["portee"] = int(attaque["portee_distance"])
			lancer["distance"] = true
			c.attaques.append(lancer)
	# Capacités réglées par les paramètres du monstre (recettes de [02], RecettesMonstres).
	c.capacites = RecettesMonstres.capacites_du_monstre(fiche, catalogue)
	for capacite_fiche in c.capacites:
		_preparer_pouvoir(c, capacite_fiche, bonus_attaque)
	# Absorption de vie 2024 (nécrophage, [02] 15 déc.) : une action qui remplace une attaque.
	# Une « attaque » au contact sans jet d'attaque : JS Con DD 13 ou 1d8 + 2 nécrotiques,
	# et la recette réduit les PV max.
	if c.capacites.any(func(f: FicheData) -> bool: return String(f.identifiant).begins_with("capacites-absorption-de-vie")) \
			and not c.attaques.any(func(a: Dictionary) -> bool: return RecettesMonstres.nom_normalise(str(a["nom"])).contains("absorption")):
		c.attaques.append({"nom": "Absorption de vie", "bonus": bonus_attaque, "des": Vector3i(1, 8, 2), "portee": 1,
			"type": "necrotique", "qualite": "", "sauvegarde": {"stat": "constitution", "dd": 13}})
	# Les dégâts « plus » d'une fiche 2024 sont déjà joués par la recette « poison à la
	# touche » de [02] (dd null = sans jet) : on ne les compte pas deux fois.
	if c.capacites.any(func(f: FicheData) -> bool: return String(f.identifiant).begins_with("capacites-poison-a-la-touche")):
		for attaque in c.attaques:
			attaque.erase("degats_plus")
	# Un pouvoir de zone (Souffle, Jet d'acide) n'est plus une attaque de la liste.
	for capacite_fiche in c.capacites:
		if (capacite_fiche.valeur("effets", []) as Array).any(func(b: Dictionary) -> bool: return b.get("brique") == "zone"):
			var nom_pouvoir := RecettesMonstres.nom_normalise(capacite_fiche.nom)
			c.attaques = c.attaques.filter(func(a: Dictionary) -> bool:
				return not RecettesMonstres.nom_normalise(str(a["nom"])).begins_with(nom_pouvoir))
	c.profil = str(fiche.valeur("comportement", "agressif"))
	ProfilsIA.appliquer(c)
	c.intelligence = int(c.caracteristiques.get("intelligence", 10))
	c.type_creature = str(fiche.valeur("type_creature", ""))
	c.vision_nuit = int((fiche.valeur("sens", {}) as Dictionary).get("vision_nuit", 0))
	c.est_chef = RANGS_DE_CHEF.has(str(fiche.valeur("rang", "")))
	c.taille = int(fiche.valeur("taille", 1))
	c.resistances = (fiche.valeur("resistances", {}) as Dictionary).duplicate()
	c.immunites_etats = (fiche.valeur("immunites_etats", []) as Array).duplicate()
	var recharges: Dictionary = fiche.valeur("recharges", {})
	for id_capacite: String in recharges:
		c.ressources[id_capacite] = 1
	return c


## Ce qu'un pouvoir générique change à la créature dès sa création : nombre d'attaques
## (Multiattaque), attaque en plus (Lancer de rocher), utilisation à recharge (Souffle 5-6,
## Jet d'acide 6, Implacable : une fois par combat).
static func _preparer_pouvoir(c: Combattant, capacite_fiche: FicheData, bonus_attaque: int) -> void:
	var cle := String(capacite_fiche.identifiant)
	var recharge := str(capacite_fiche.valeur("recharge", ""))
	if recharge in ["5-6", "6", "repos_court", "repos_long"]:
		c.ressources[cle] = 1
	for brique: Dictionary in capacite_fiche.valeur("effets", []):
		match str(brique.get("brique", "")):
			"ressource":
				if str(brique.get("ressource", "")) == "attaque" and (brique.get("quantite") is int or brique.get("quantite") is float):
					c.attaques_par_action = maxi(c.attaques_par_action, int(brique["quantite"]))
					var a_part := RegEx.create_from_string("\\(ou ([^)]+)\\)").search(str(brique.get("detail", "")))
					if a_part:
						c.attaque_a_part = RecettesMonstres.nom_normalise(a_part.get_string(1).get_slice(" ", 0))
			"attaque_arme":
				var des: Variant = brique.get("des", {})
				# Déjà dans les attaques de la fiche (Rocher du géant) : on la règle au lieu d'en ajouter une.
				var deja := c.attaques.filter(func(a: Dictionary) -> bool:
					return RecettesMonstres.nom_normalise(capacite_fiche.nom).contains(RecettesMonstres.nom_normalise(str(a["nom"]))))
				for a: Dictionary in deja:
					c.attaques.erase(a)
				if des is Dictionary:
					var attaque := {"nom": capacite_fiche.nom, "bonus": bonus_attaque,
						"des": Vector3i(int(des.get("nombre", 1)), int(des.get("faces", 6)), int(des.get("bonus", 0))),
						"portee": int(brique.get("portee", 1)), "type": str(brique.get("type", "contondant")), "qualite": "",
						"pouvoir": cle, "distance": bool(brique.get("distance", false))}
					# « à terre (For DD 17) » : l'effet du coup, lu dans le texte de la recette.
					var effet := str(brique.get("effets_si_touche", ""))
					var dd := RegEx.create_from_string("DD\\s*(\\d+)").search(effet)
					if effet.contains("à terre") and dd:
						attaque["renverse_dd"] = dd.get_string(1).to_int()
					elif effet.contains("à terre") and effet.contains("sans jet"):
						# Lancer de rocher 2024 : à terre sans jet, taille G au plus.
						attaque["renverse_taille_max"] = 2 if effet.contains("taille G") else 1
					c.attaques.append(attaque)


## Un personnage du joueur. Son armure, son bouclier et ses armes viennent de son
## équipement porté (Inventaire, R11) ; sans rien de porté, du paquetage de classe des
## réglages (anciennes parties et essais). Sorts et capacités : paquetage et grimoire.
static func depuis_personnage(p: Personnage, catalogue: Catalogue, reglages: Reglages) -> Combattant:
	var c := Combattant.new()
	c.id = p.identifiant
	c.nom = p.nom
	c.camp = JOUEUR
	c.est_personnage = true
	c.personnage = p
	c.niveau = p.niveau
	c.maitrise = RegleReussite.maitrise(p.niveau)
	c.pv_max = p.pv_max
	c.pv_max_fiche = p.pv_max
	c.pv = p.pv
	c.caracteristiques = p.caracteristiques.duplicate()
	c.intelligence = int(c.caracteristiques.get("intelligence", 10))
	var espece := catalogue.fiche(p.espece)
	c.vitesse_base = int(espece.valeur("deplacement", 6)) if espece else 6
	c.vision_nuit = int(espece.valeur("vision_nuit", 0)) if espece else 0
	var classe := catalogue.fiche(p.classe)
	if classe:
		for carac in str(classe.valeur("sauvegardes", "")).split(","):
			if not carac.strip_edges().is_empty():
				c.sauvegardes_maitrisees.append(carac.strip_edges())
	var paquetage: Dictionary = reglages.valeur("paquetage_j1.%s" % p.classe, {})
	var equipe := Inventaire.est_equipe(p)
	if equipe:
		c.ca_base = Inventaire.ca(p, catalogue)
		c.sans_armure = Inventaire.porte(p, "armure").is_empty() and Inventaire.porte(p, "bouclier").is_empty()
		c.vitesse_base -= Inventaire.malus_de_vitesse(p, catalogue)
		c.malus_discretion = Inventaire.malus_de_discretion(p, catalogue)
	else:
		c.ca_base = int(paquetage.get("ca_fixe", 10)) + (c.modificateur_de("dexterite") if bool(paquetage.get("ca_plus_dex", true)) else 0)
		c.sans_armure = int(paquetage.get("ca_fixe", 10)) == 10 and bool(paquetage.get("ca_plus_dex", true))
	# Styles de combat (D&D 2024, [02] 15 décembre) : « style_de_combat » = {style: niveau D&D}.
	# Défense : +1 CA en armure. Duel : +2 dégâts aux armes de corps à corps. Archerie : +2 à distance.
	var styles: Dictionary = paquetage.get("style_de_combat", {})
	var dnd := RegleReussite.niveau_dnd(p.niveau)
	var porte_armure := (not Inventaire.porte(p, "armure").is_empty()) if equipe else int(paquetage.get("ca_fixe", 10)) > 10
	if styles.has("defense") and int(styles["defense"]) <= dnd and porte_armure:
		c.ca_base += 1
	var bonus_duel := 2 if styles.has("duel") and int(styles["duel"]) <= dnd else 0
	var bonus_archerie := 2 if styles.has("archerie") and int(styles["archerie"]) <= dnd else 0
	# Manifestations occultes (recettes de [02], 22 déc.) : {manifestation: niveau D&D}.
	var manifestations: Dictionary = paquetage.get("manifestations", {})
	if manifestations.has("esprit_occulte") and int(manifestations["esprit_occulte"]) <= dnd:
		c.avantage_concentration = true
	if manifestations.has("vigueur_fielonne") and int(manifestations["vigueur_fielonne"]) <= dnd:
		c.pv_temporaires = 12
	var par_niveau: Dictionary = paquetage.get("attaques_par_action", {})
	for cle: String in par_niveau:
		if cle.is_valid_int() and int(cle) <= RegleReussite.niveau_dnd(p.niveau):
			c.attaques_par_action = maxi(c.attaques_par_action, int(par_niveau[cle]))
	if p.armure_de_mage:
		c.revetir_armure_de_mage()
	var armes: Array[FicheData] = []
	if equipe:
		for emplacement in ["main_principale", "seconde_main"]:
			var portee := Inventaire.fiche_portee(p, emplacement, catalogue)
			if portee and portee.categorie == &"armes":
				armes.append(portee)
	elif catalogue.a(StringName(str(paquetage.get("arme", "")))):
		armes.append(catalogue.fiche(StringName(str(paquetage.get("arme", "")))))
	for arme in armes:
		var carac_arme := str(arme.valeur("stat_attaque", "force"))
		# Finesse (« au_choix ») : la meilleure de Force et Dextérité (D&D).
		var finesse := carac_arme == "au_choix"
		if finesse:
			carac_arme = "dexterite" if c.modificateur_de("dexterite") >= c.modificateur_de("force") else "force"
		# Archerie (style de combat, D&D 2024) : +2 aux attaques avec une arme à distance.
		var a_distance := int((arme.valeur("portee", {}) as Dictionary).get("max", 1)) > 1
		c.attaques.append({"nom": arme.nom, "bonus": c.modificateur_de(carac_arme) + c.maitrise + (bonus_archerie if a_distance else 0),
			"des": Vector3i(1, int(arme.valeur("degats_max", 4)), c.modificateur_de(carac_arme) + int(paquetage.get("bonus_degats", 0))
				+ (bonus_duel if int((arme.valeur("portee", {}) as Dictionary).get("max", 1)) <= 1 else 0)),
			"portee": int((arme.valeur("portee", {}) as Dictionary).get("max", 1)),
			"type": str(arme.valeur("degats_type", "contondant")), "qualite": str(arme.valeur("qualite", "ordinaire")),
			"finesse": finesse, "arme": true, "carac": carac_arme, "arme_id": String(arme.identifiant)})
	if equipe and armes.is_empty():
		# Mains nues (D&D) : 1 + Force, contondant.
		c.attaques.append({"nom": "Mains nues", "bonus": c.modificateur_de("force") + c.maitrise,
			"des": Vector3i(0, 1, 1 + c.modificateur_de("force")), "portee": 1, "type": "contondant", "qualite": "", "carac": "force"})
	for id_sort: Variant in paquetage.get("sorts_d_attaque", []):
		var sort := catalogue.fiche(StringName(str(id_sort)))
		if sort and str(sort.valeur("resolution", "")) == "attaque":
			var des_sort: Dictionary = sort.valeur("des", {})
			var carac_sort := str((classe.valeur("incantation", {}) as Dictionary).get("carac", "intelligence")) if classe else "intelligence"
			# Décharge déchirante (manifestation occulte, D&D 2024) : + la caractéristique
			# d'incantation aux dégâts dès le niveau D&D donné (« carac_aux_degats_des »).
			var carac_aux_degats: Dictionary = paquetage.get("carac_aux_degats_des", {})
			var bonus_carac := c.modificateur_de(carac_sort) if carac_aux_degats.has(String(sort.identifiant)) \
				and int(carac_aux_degats[String(sort.identifiant)]) <= RegleReussite.niveau_dnd(p.niveau) else 0
			c.attaques.append({"nom": sort.nom, "bonus": c.modificateur_de(carac_sort) + c.maitrise,
				"des": Vector3i(int(des_sort.get("nombre", 1)), int(des_sort.get("faces", 4)), int(des_sort.get("bonus", 0)) + bonus_carac),
				"portee": int(sort.valeur("portee", 1)), "type": str(sort.valeur("degats_type", "force")), "qualite": ""})
	c.carac_incantation = str((classe.valeur("incantation", {}) as Dictionary).get("carac", "intelligence")) if classe else "intelligence"
	c.mana = Mana.disponible(p, catalogue, reglages)
	c.mana_depart = c.mana
	c.sort_max = Mana.sort_max(p, catalogue, reglages)
	for id_sort in Grimoire.lancables(p, reglages):
		var fiche_sort := catalogue.fiche(StringName(id_sort))
		if fiche_sort:
			c.sorts.append(fiche_sort)
	# Capacités de classe du paquetage, gardées si le niveau D&D les donne déjà ;
	# leurs utilisations viennent de la fiche, moins celles déjà dépensées depuis la
	# dernière recharge (Repos, écart E2 de [01]).
	for id_capacite: Variant in paquetage.get("capacites", []):
		var capacite_fiche := catalogue.fiche(StringName(str(id_capacite)))
		if capacite_fiche and int(capacite_fiche.valeur("niveau_obtention", 1)) <= RegleReussite.niveau_dnd(p.niveau):
			c.capacites.append(capacite_fiche)
			var utilisations := Combattant.utilisations_de(capacite_fiche, RegleReussite.niveau_dnd(p.niveau), p)
			if utilisations > 0:
				var deja := int(p.charges_utilisees.get(String(capacite_fiche.identifiant), 0)) if Repos.charges_gardees(capacite_fiche) else 0
				c.ressources[String(capacite_fiche.identifiant)] = maxi(0, utilisations - deja)
	_appliquer_les_bottes(c, reglages)
	_appliquer_les_dons(c, p)
	_appliquer_l_epuisement(c, p, reglages)
	return c


## Maîtrise des armes (D&D 2024, « Bottes d'arme » du SRD 5.2, recette de [02]) : chaque arme en
## main porte sa botte (table « maitrise_des_armes » de regles.json) et son DD (8 + carac + maîtrise).
## Proposé (provisoire), fil [06] : les armes en main sont les armes maîtrisées (2 ou 3 au choix en
## D&D ; un héros n'en tient jamais plus de 2 à la fois).
static func _appliquer_les_bottes(c: Combattant, reglages: Reglages) -> void:
	if not c.capacites.any(func(f: FicheData) -> bool: return f.identifiant == &"capacites-maitrise-des-armes"):
		return
	var table: Dictionary = reglages.valeur("maitrise_des_armes.par_arme", {})
	for attaque: Dictionary in c.attaques:
		var botte := str(table.get(str(attaque.get("arme_id", "")), ""))
		if not botte.is_empty():
			attaque["botte"] = botte
			attaque["dd_botte"] = 8 + c.modificateur_de(str(attaque.get("carac", "force"))) + c.maitrise


## L'épuisement (Vivres, D&D 2024) : −2 par niveau aux attaques, sauvegardes et à
## l'initiative ; −1 case de vitesse par niveau.
static func _appliquer_l_epuisement(c: Combattant, p: Personnage, reglages: Reglages) -> void:
	if p.epuisement <= 0:
		return
	var malus := Vivres.malus_d20(p, reglages)
	c.malus_d20 = malus
	for attaque: Dictionary in c.attaques:
		attaque["bonus"] = int(attaque["bonus"]) - malus
	c.bonus_initiative -= malus
	c.vitesse_base = maxi(0, c.vitesse_base - Vivres.malus_vitesse(p, reglages))


## Les utilisations d'une capacité : un nombre, ou une table par niveau D&D (recettes de
## [02] : {"9": 1, "13": 2}) dont on prend la dernière ligne atteinte.
static func utilisations_de(fiche: FicheData, niveau_dnd: int, p: Personnage = null) -> int:
	var valeur: Variant = fiche.valeur("utilisations", 0)
	# « mod_sagesse (min 1) » (recettes 2024 de [02]) : le modificateur, 1 au moins.
	if valeur is String and (valeur as String).begins_with("mod_"):
		var carac := (valeur as String).trim_prefix("mod_").get_slice(" ", 0)
		return maxi(1, p.modificateur(carac)) if p else 1
	if valeur is Dictionary:
		var meilleur := 0
		for cle: String in valeur:
			if cle.is_valid_int() and int(cle) <= niveau_dnd:
				meilleur = maxi(meilleur, int(valeur[cle]))
		return meilleur
	return int(valeur) if (valeur is int or valeur is float) else 0


## Les effets de combat des dons de palier (DonsPalier, « effet_code »).
static func _appliquer_les_dons(c: Combattant, p: Personnage) -> void:
	for pris: Dictionary in p.dons:
		var trouve := DonsPalier.don(str(pris.get("id", "")))
		if trouve.is_empty():
			continue
		match str((trouve["don"] as Dictionary).get("effet_code", "")):
			"initiative":
				c.bonus_initiative += 1
			"initiative_allies":
				c.initiative_aux_allies += 1
			"perception_passive":
				c.bonus_perception_passive += 2
			"vitesse":
				c.vitesse_base += 1
			"avantage_concentration":
				c.avantage_concentration = true
			"desavantage_opportunite":
				c.insaisissable = true
			"sauvegarde_maitrisee":
				var option := str(pris.get("option", ""))
				if not option.is_empty() and not c.sauvegardes_maitrisees.has(option):
					c.sauvegardes_maitrisees.append(option)
