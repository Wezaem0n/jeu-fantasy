class_name Personnage
extends RefCounted
## Un personnage à niveau du joueur (héros principal ou compagnon), sans affichage.
##
## Pour J1, seulement ce que la création fixe : nom, espèce, classe, niveau,
## caractéristiques et PV. L'inventaire, les sorts, les états et la cohésion
## viendront avec les tâches de [03] et [02], chacun dans vers_dict().

const CARACTERISTIQUES: Array[String] = ["force", "dexterite", "constitution", "intelligence", "sagesse", "charisme"]

var identifiant: String = ""
var nom: String = ""
## Ids des fiches de l'app (« especes-nain », « classes-guerrier »).
var espece: StringName = &""
var classe: StringName = &""
## &"heros_principal" ou &"compagnon" (catégories de [03] R1).
var role: StringName = &"heros_principal"
var niveau: int = 1
var xp: int = 0
## Caractéristique -> valeur, bonus d'espèce compris.
var caracteristiques: Dictionary = {}
var pv_max: int = 1
var pv: int = 1
## La mort est définitive, sauf résurrection (Validé). À 0 PV, un héros est
## seulement à terre : c'est le combat qui décide de la mort ([02]).
var mort: bool = false
var cause_de_mort: String = ""
var jour_de_mort: int = 0
## Stabilisé à 0 PV : nombre de fins d'action avant de reprendre 1 PV (0 = rien en
## attente). D&D : 1 PV au bout de 1d4 heures, que [01] convertit en « fin de
## l'action suivante » (Proposé).
var reprise_dans: int = 0
## Mana dépensé depuis le dernier repos long (la réserve vient du niveau et de la classe).
var mana_depense: int = 0
## Sorts préparés au dernier repos long (ids ; vide = préparation par défaut), Grimoire.
var sorts_prepares: Array[String] = []
## Armure de mage active jusqu'au crépuscule (fiche : durée « crépuscule », fil [01]).
var armure_de_mage: bool = false
## Clé fixe de ses tirages personnels (PV par rang), donnée à sa création : elle ne
## change pas quand il rejoint le groupe et reçoit un identifiant. Vide = l'identifiant.
var cle_hasard: String = ""


func _init() -> void:
	for nom_carac in CARACTERISTIQUES:
		caracteristiques[nom_carac] = 10


## Le modificateur de D&D : (valeur - 10) / 2, arrondi vers le bas.
static func modificateur_de(valeur: int) -> int:
	return floori((valeur - 10) / 2.0)


func modificateur(caracteristique: String) -> int:
	return modificateur_de(int(caracteristiques.get(caracteristique, 10)))


func est_vivant() -> bool:
	return not mort


func vers_dict() -> Dictionary:
	return {
		"identifiant": identifiant,
		"nom": nom,
		"espece": String(espece),
		"classe": String(classe),
		"role": String(role),
		"niveau": niveau,
		"xp": xp,
		"caracteristiques": caracteristiques.duplicate(),
		"pv_max": pv_max,
		"pv": pv,
		"mort": mort,
		"cause_de_mort": cause_de_mort,
		"jour_de_mort": jour_de_mort,
		"reprise_dans": reprise_dans,
		"mana_depense": mana_depense,
		"cle_hasard": cle_hasard,
	}.merged({"sorts_prepares": sorts_prepares.duplicate()} if not sorts_prepares.is_empty() else {}) \
		.merged({"armure_de_mage": true} if armure_de_mage else {})


static func depuis_dict(donnees: Dictionary) -> Personnage:
	var personnage := Personnage.new()
	personnage.identifiant = str(donnees.get("identifiant", ""))
	personnage.nom = str(donnees.get("nom", ""))
	personnage.espece = StringName(str(donnees.get("espece", "")))
	personnage.classe = StringName(str(donnees.get("classe", "")))
	personnage.role = StringName(str(donnees.get("role", "heros_principal")))
	personnage.niveau = int(donnees.get("niveau", 1))
	personnage.xp = int(donnees.get("xp", 0))
	var caracs: Dictionary = donnees.get("caracteristiques", {})
	for nom_carac in CARACTERISTIQUES:
		personnage.caracteristiques[nom_carac] = int(caracs.get(nom_carac, 10))
	personnage.pv_max = int(donnees.get("pv_max", 1))
	personnage.pv = int(donnees.get("pv", personnage.pv_max))
	personnage.mort = bool(donnees.get("mort", false))
	personnage.cause_de_mort = str(donnees.get("cause_de_mort", ""))
	personnage.jour_de_mort = int(donnees.get("jour_de_mort", 0))
	personnage.reprise_dans = int(donnees.get("reprise_dans", 0))
	personnage.mana_depense = int(donnees.get("mana_depense", 0))
	personnage.armure_de_mage = bool(donnees.get("armure_de_mage", false))
	for id: Variant in donnees.get("sorts_prepares", []):
		personnage.sorts_prepares.append(str(id))
	personnage.cle_hasard = str(donnees.get("cle_hasard", ""))
	return personnage
