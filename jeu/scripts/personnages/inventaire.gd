class_name Inventaire
extends RefCounted
## L'inventaire de J1 (R11, fil [03], Proposé (provisoire)) : équipement porté et sac par personnage,
## coffre de la ville, butin laissé au sol (Partie). Ce fichier ne garde aucun état : il
## lit et change les listes d'objets d'un personnage ou de la partie.
##
## Deux formes d'objet, partout les mêmes :
## - une pile d'objets identiques {objet, etat, nombre} (objet = id de fiche de l'app ;
##   l'état sert à la revente au marchand) ;
## - un objet unique {uid, objet, etat, charges, harmonisation, identifie, note} : tout
##   objet porté en est un, et les objets magiques ou nommés le restent. L'objet voyage
##   avec ses données (pas de table d'uid à part, comme dans l'exemple de [03]).
##
## Pas de poids d'équipement (Alexandre, 15 déc., Validé) : le sac a une capacité en places
## (une pile ou un objet unique = 1 place ; un seul sac sert, le meilleur) ; certains objets
## ne se portent pas (« non_portable »). L'or n'a pas de limite. Capacités de [05], Validé le 22 déc. :
## sans sac 6, besace 12, sac à dos 20, grand sac de voyage 28, sac sans fond 40, havresac 60.

const EMPLACEMENTS: Array[String] = ["armure", "bouclier", "main_principale", "seconde_main", "munitions",
	"cape", "amulette", "anneau_1", "anneau_2"]
const MAX_HARMONISES := 3
## Le champ « emplacement » des fiches d'équipement -> emplacements de R11.
const PAR_EMPLACEMENT_DE_FICHE: Dictionary = {"torse": ["armure"], "anneau": ["anneau_1", "anneau_2"],
	"cou": ["amulette"], "dos": ["cape"], "epaules": ["cape"]}


## Un objet relu du JSON : nombres remis en entiers.
static func objet_relu(d: Dictionary) -> Dictionary:
	var o := d.duplicate(true)
	for cle in ["uid", "objet", "etat", "note"]:
		if o.has(cle):
			o[cle] = str(o[cle])
	for cle in ["nombre", "valeur_pc"]:
		if o.has(cle):
			o[cle] = int(o[cle])
	for cle in ["nom", "rarete", "nom_identifie"]:
		if o.has(cle):
			o[cle] = str(o[cle])
	if o.has("parts"):
		o["parts"] = (o["parts"] as Array).map(func(x: Variant) -> String: return str(x))
	if o.get("charges") != null and o.has("charges"):
		o["charges"] = int(o["charges"])
	return o


## Le nom montré d'un objet : pour une fiche de famille (« Armures légères »), celui de
## l'exemple qu'elle décrit (« Armure de cuir »).
static func nom_objet(objet: String, catalogue: Catalogue) -> String:
	var fiche := catalogue.fiche(StringName(objet)) if catalogue and catalogue.a(StringName(objet)) else null
	if fiche == null:
		return objet
	return str(fiche.valeur("nom", fiche.nom)) if fiche.categorie == &"equipement" else fiche.nom


## Les cases de déplacement perdues sous une armure trop lourde pour sa Force (D&D : −3 m).
static func malus_de_vitesse(p: Personnage, catalogue: Catalogue) -> int:
	var armure := fiche_portee(p, "armure", catalogue)
	if armure and int(p.caracteristiques.get("force", 10)) < int(armure.valeur("force_requise", 0)):
		return 2
	return 0


## Le malus de Discrétion de l'armure portée (« penalites.discretion » de la fiche, ≤ 0).
static func malus_de_discretion(p: Personnage, catalogue: Catalogue) -> int:
	var armure := fiche_portee(p, "armure", catalogue)
	if armure == null:
		return 0
	return -absi(int((armure.valeur("penalites", {}) as Dictionary).get("discretion", 0)))


static func est_unique(o: Dictionary) -> bool:
	return o.has("uid")


static func nouvel_unique(uid: String, objet: String, etat: String = "neuf") -> Dictionary:
	return {"uid": uid, "objet": objet, "etat": etat, "charges": null, "harmonisation": false, "identifie": true, "note": ""}


# --- Listes d'objets (sac, coffre, butin) ---------------------------------------

static func combien(liste: Array, objet: String, etat: String) -> int:
	for o: Dictionary in liste:
		if not est_unique(o) and o["objet"] == objet and o["etat"] == etat:
			return int(o["nombre"])
	return 0


## Ajoute (nombre > 0) ou retire (nombre < 0) des objets d'une pile ; une pile vide disparaît.
static func changer(liste: Array, objet: String, etat: String, nombre: int) -> void:
	for o: Dictionary in liste:
		if not est_unique(o) and o["objet"] == objet and o["etat"] == etat:
			o["nombre"] = int(o["nombre"]) + nombre
			if int(o["nombre"]) <= 0:
				liste.erase(o)
			return
	if nombre > 0:
		liste.append({"objet": objet, "etat": etat, "nombre": nombre})


static func indice_unique(liste: Array, uid: String) -> int:
	for i in liste.size():
		if est_unique(liste[i]) and liste[i]["uid"] == uid:
			return i
	return -1


## Verse tout le contenu de source dans cible (piles fusionnées, uniques ajoutés).
static func verser(source: Array, cible: Array) -> void:
	for o: Dictionary in source:
		if est_unique(o):
			cible.append(o.duplicate(true))
		else:
			changer(cible, o["objet"], o["etat"], int(o["nombre"]))


# --- Places du sac ---------------------------------------------------------------

## Vrai si l'objet est un sac (regles.json « inventaire.places_par_sac »).
static func est_un_sac(objet: String, reglages: Reglages) -> bool:
	return reglages != null and (reglages.valeur("inventaire.places_par_sac", {}) as Dictionary).has(objet)


## Places prises dans le sac : une par pile ou par objet unique, sans compter les sacs.
static func places_prises(p: Personnage, reglages: Reglages = null) -> int:
	return p.sac.filter(func(o: Dictionary) -> bool: return not est_un_sac(str(o["objet"]), reglages)).size()


## Places du personnage : celles de son meilleur sac (un seul sac sert), sinon « sans_sac ».
static func places_du_sac(p: Personnage, reglages: Reglages) -> int:
	var places := int(reglages.valeur("inventaire.sans_sac", 6))
	var par_sac: Dictionary = reglages.valeur("inventaire.places_par_sac", {})
	for o: Variant in p.sac + p.equipe.values():
		if o is Dictionary:
			places = maxi(places, int(par_sac.get(str(o["objet"]), 0)))
	return places


## Places nouvelles que prendrait cette liste versée dans le sac (une pile déjà présente
## ne prend pas de place ; un sac non plus).
static func places_en_plus(source: Array, p: Personnage, reglages: Reglages) -> int:
	var n := 0
	var vues := {}
	for o: Dictionary in source:
		if est_un_sac(str(o["objet"]), reglages):
			continue
		if est_unique(o):
			n += 1
		else:
			var cle := "%s|%s" % [o["objet"], o["etat"]]
			if not vues.has(cle) and combien(p.sac, str(o["objet"]), str(o["etat"])) == 0:
				n += 1
			vues[cle] = true
	return n


## « » si la liste tient dans le sac de p, sinon la raison (sac plein, objet qui ne se porte pas).
static func raison_sac_plein(source: Array, p: Personnage, catalogue: Catalogue, reglages: Reglages) -> String:
	for o: Dictionary in source:
		if non_portable(str(o["objet"]), catalogue):
			return "Cet objet ne se porte pas : il reste au coffre ou au sol."
	var libres := places_du_sac(p, reglages) - places_prises(p, reglages)
	var il_faut := places_en_plus(source, p, reglages)
	if il_faut > libres:
		return "Le sac de %s est plein : il faut %d place(s), il en reste %d." % [p.nom, il_faut, maxi(0, libres)]
	return ""


## Vrai si cet objet ne peut pas se porter (attribut « non_portable » de sa fiche).
static func non_portable(objet: String, catalogue: Catalogue) -> bool:
	var fiche := catalogue.fiche(StringName(objet)) if catalogue and catalogue.a(StringName(objet)) else null
	return fiche != null and bool(fiche.valeur("non_portable", false))


# --- Équipement -----------------------------------------------------------------

## Les emplacements où la fiche peut se porter (vide : elle reste au sac).
static func emplacements_pour(fiche: FicheData) -> Array[String]:
	var liste: Array[String] = []
	if fiche == null:
		return liste
	if fiche.categorie == &"armes":
		liste.append("main_principale")
		if not a_deux_mains(fiche):
			liste.append("seconde_main")
		return liste
	var categorie := str(fiche.valeur("categorie", ""))
	if categorie == "bouclier":
		liste.append("bouclier")
	elif categorie in ["munitions", "munition"]:
		liste.append("munitions")
	elif str(fiche.valeur("emplacement", "")) == "main_secondaire":
		liste.append("seconde_main")
	else:
		for e: String in PAR_EMPLACEMENT_DE_FICHE.get(str(fiche.valeur("emplacement", "")), []):
			liste.append(e)
	return liste


static func a_deux_mains(fiche: FicheData) -> bool:
	return fiche != null and fiche.categorie == &"armes" and str(fiche.valeur("mains", "une")) == "deux"


static func porte(p: Personnage, emplacement: String) -> Dictionary:
	var o: Variant = p.equipe.get(emplacement)
	return o if o is Dictionary else {}


static func fiche_portee(p: Personnage, emplacement: String, catalogue: Catalogue) -> FicheData:
	var o := porte(p, emplacement)
	if o.is_empty() or not catalogue.a(StringName(str(o["objet"]))):
		return null
	return catalogue.fiche(StringName(str(o["objet"])))


## "" si l'objet (unique) peut se porter à cet emplacement, sinon la raison.
static func raison_equiper(p: Personnage, objet: Dictionary, emplacement: String, catalogue: Catalogue) -> String:
	if not EMPLACEMENTS.has(emplacement):
		return "Emplacement inconnu : %s." % emplacement
	var fiche := catalogue.fiche(StringName(str(objet.get("objet", "")))) if catalogue.a(StringName(str(objet.get("objet", "")))) else null
	if fiche == null:
		return "Objet inconnu : %s." % objet.get("objet", "")
	if not emplacements_pour(fiche).has(emplacement):
		return "%s ne se porte pas là." % nom_objet(String(fiche.identifiant), catalogue)
	var arme := fiche_portee(p, "main_principale", catalogue)
	if emplacement in ["seconde_main", "bouclier"] and a_deux_mains(arme):
		return "%s occupe les deux mains." % nom_objet(String(arme.identifiant), catalogue)
	# Bouclier et seconde main se partagent la même main (D&D).
	var autre := "bouclier" if emplacement == "seconde_main" else "seconde_main" if emplacement == "bouclier" else ""
	if not autre.is_empty() and not porte(p, autre).is_empty():
		return "La seconde main tient déjà : %s." % nom_objet(str(porte(p, autre)["objet"]), catalogue).to_lower()
	return ""


## Porte l'objet (déjà sorti de sa liste d'origine). Ce qui occupait la place va au sac ;
## une arme à deux mains renvoie aussi au sac seconde main et bouclier.
static func equiper(p: Personnage, objet: Dictionary, emplacement: String, catalogue: Catalogue) -> void:
	retirer(p, emplacement)
	var fiche := catalogue.fiche(StringName(str(objet["objet"])))
	if emplacement == "main_principale" and a_deux_mains(fiche):
		retirer(p, "seconde_main")
		retirer(p, "bouclier")
	p.equipe[emplacement] = objet


## Range au sac ce que porte l'emplacement (rien s'il est vide).
static func retirer(p: Personnage, emplacement: String) -> void:
	var o := porte(p, emplacement)
	p.equipe.erase(emplacement)
	if not o.is_empty():
		p.sac.append(o)


## Vrai si p porte ou transporte cet objet unique.
static func possede_unique(p: Personnage, uid: String) -> bool:
	return indice_unique(p.sac, uid) >= 0 or p.equipe.values().any(func(o: Variant) -> bool: return o is Dictionary and o.get("uid") == uid)


## La CA que donne l'équipement porté (D&D) : armure légère + Dex, intermédiaire + Dex
## (2 au plus), lourde sans Dex (« dex_max » de la fiche quand elle le donne), sans armure
## 10 + Dex ; un bouclier ajoute sa CA.
static func ca(p: Personnage, catalogue: Catalogue) -> int:
	var dex := Personnage.modificateur_de(int(p.caracteristiques.get("dexterite", 10)))
	var armure := fiche_portee(p, "armure", catalogue)
	var total := 10 + dex
	if armure:
		# « dex_max » des fiches de [05] (null : Dex complète) ; sinon selon le type.
		var dex_max: Variant = armure.valeur("dex_max", {"lourde": 0, "intermediaire": 2}.get(str(armure.valeur("type_armure", "legere"))))
		total = int(armure.valeur("ca", 10)) + (dex if dex_max == null else mini(dex, int(dex_max)))
	var bouclier := fiche_portee(p, "bouclier", catalogue)
	if bouclier:
		total += int(bouclier.valeur("ca", 2))
	return total


## Vrai si p porte quelque chose : le combat lit alors son équipement plutôt que le paquetage.
static func est_equipe(p: Personnage) -> bool:
	return not p.equipe.is_empty()
