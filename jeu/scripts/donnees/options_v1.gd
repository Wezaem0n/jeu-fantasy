class_name OptionsV1
extends RefCounted
## Les 11 points ouverts de la Progression en drapeaux ([03], reglages_defaut.json du
## 10 décembre, Proposé (provisoire)). La lettre choisie est dans regles.json (« options »), les
## paramètres de chaque lettre dans donnees/reglages/options_v1.json. « A » est l'option
## recommandée par [03] : quand Alexandre tranche, on change seulement la lettre.
##
## Avec effet en jeu : courbe (2), sources d'XP (3b), XP selon la difficulté (4),
## arrivée des compagnons (7), résurrection (8b), prime (9b), gains entre rangs (10 :
## C retire les dons de palier) et murs (11, multiplicateur prêt pour les raids).
## Lus seulement : niveaux B et C (1), jauge (5) et histoires (6).

const CHEMIN := "res://donnees/reglages/options_v1.json"

## Drapeau → point du fichier de [03].
const POINTS := {
	"prog.niveaux": "1_niveaux", "prog.courbe": "2_courbe", "prog.sources_xp": "3b_sources_xp",
	"prog.xp_selon": "4_xp_difficulte", "prog.jauge": "5_jauge", "monde.histoires": "6_histoires",
	"groupe.arrivee": "7_arrivee_compagnons", "groupe.resurrection": "8b_resurrection",
	"groupe.prime": "9b_prime", "prog.gains_etapes": "10_gains_entre_rangs", "ville.murs": "11_murs",
}

## Coefficient de la courbe A (0,12 × (L² − 1) tours), sur lequel la table d'XP est bâtie.
const COEF_COURBE_A := 0.12

static var _donnees: Dictionary = {}


static func donnees() -> Dictionary:
	if _donnees.is_empty():
		var lecteur := JSON.new()
		if lecteur.parse(FileAccess.get_file_as_string(CHEMIN)) == OK and lecteur.data is Dictionary:
			_donnees = lecteur.data
		else:
			push_error("Options de la Progression illisibles : %s" % CHEMIN)
	return _donnees


## La lettre choisie pour un drapeau (« prog.courbe » → « A »). Sans réglage, l'option
## par défaut du fichier de [03].
static func choix(reglages: Reglages, drapeau: String) -> String:
	var point: Dictionary = donnees().get("points", {}).get(str(POINTS.get(drapeau, "")), {})
	var defaut := str(point.get("defaut", "A"))
	var lettre := str(reglages.valeur("options." + drapeau, defaut)) if reglages else defaut
	if not (point.get("options", {}) as Dictionary).has(lettre):
		return defaut
	return lettre


## Les paramètres de l'option choisie pour un drapeau.
static func parametres(reglages: Reglages, drapeau: String) -> Dictionary:
	var point: Dictionary = donnees().get("points", {}).get(str(POINTS.get(drapeau, "")), {})
	return point.get("options", {}).get(choix(reglages, drapeau), {})


## Point 2 : coefficient de la courbe (0,08, 0,12 ou 0,16).
static func coef_courbe(reglages: Reglages) -> float:
	return float(parametres(reglages, "prog.courbe").get("coef", COEF_COURBE_A))


## Point 2 : la table d'XP ne bouge pas, seuls les tours changent (× coef / 0,12). Une
## courbe plus rapide donne donc plus d'XP par rencontre : × 0,12 / coef. Lecture de [06].
static func mult_xp_courbe(reglages: Reglages) -> float:
	return COEF_COURBE_A / maxf(0.01, coef_courbe(reglages))


## Point 3b : multiplicateur d'une source d'XP (monstres, quetes, exploration,
## evenements, ville) face à l'option A, courbe comprise.
static func mult_xp_source(reglages: Reglages, source: String) -> float:
	var point: Dictionary = donnees().get("points", {}).get("3b_sources_xp", {})
	var part_a := float(point.get("options", {}).get("A", {}).get(source, 1.0))
	var part := float(parametres(reglages, "prog.sources_xp").get(source, part_a))
	return (part / maxf(0.0001, part_a)) * mult_xp_courbe(reglages)


## Point 4, option A (R5) : multiplicateur d'XP selon la difficulté de la rencontre face
## au groupe (DifficulteRencontre.TRIVIALE à MORTELLE). 1 pour les options B et C.
static func mult_xp_difficulte(reglages: Reglages, difficulte: int) -> float:
	var p := parametres(reglages, "prog.xp_selon")
	if str(p.get("regle", "")) != "R5":
		return 1.0
	var mults: Dictionary = p.get("mult_par_difficulte", {})
	var noms := ["triviale", "facile", "moyenne", "difficile", "mortelle"]
	return float(mults.get(noms[clampi(difficulte, 0, 4)], 1.0))


## Point 4, options B et C : multiplicateur d'un monstre de FP donné face au niveau
## (de jeu) du héros. Niveau du monstre = 5 × FP ; un écart au plus bas qu'un palier
## négatif prend son multiplicateur (le plus bas gagne) ; « monstre au-dessus » s'applique
## dès que l'écart atteint le palier. 1 pour l'option A.
static func mult_xp_ecart(reglages: Reglages, fp: float, niveau_heros: float) -> float:
	var p := parametres(reglages, "prog.xp_selon")
	if str(p.get("regle", "")) == "R5":
		return 1.0
	var ecart := 5.0 * fp - niveau_heros
	var mult := 1.0
	var plus_bas := INF
	for palier: Dictionary in p.get("paliers", []):
		var seuil := float(palier["ecart_min"])
		if str(palier.get("sens", "")) == "monstre au-dessus":
			if ecart >= seuil:
				mult = float(palier["mult"])
		elif ecart <= seuil and seuil < plus_bas:
			plus_bas = seuil
			mult = float(palier["mult"])
	return mult


## Point 4 : vrai si l'XP suit la difficulté de la rencontre (R5).
static func xp_selon_difficulte(reglages: Reglages) -> bool:
	return str(parametres(reglages, "prog.xp_selon").get("regle", "")) == "R5"


## Point 7 : niveau d'arrivée d'un compagnon, rattrapage √(L̄² − 670) et marché donné.
static func niveau_d_arrivee(reglages: Reglages, niveau_moyen: float, marche: float) -> float:
	var rattrapage := sqrt(maxf(1.0, niveau_moyen * niveau_moyen - 670.0))
	match choix(reglages, "groupe.arrivee"):
		"B":
			return maxf(rattrapage, 1.0)
		"C":
			return marche
	return maxf(rattrapage, marche)


## Point 8b : prix de la résurrection en po (A et C : 500 + 5 × N² ; B : 500).
static func prix_resurrection_po(reglages: Reglages, niveau: int) -> int:
	var base := int(reglages.valeur("succession.resurrection_base_po", 500)) if reglages else 500
	var carre := int(reglages.valeur("succession.resurrection_par_niveau_carre_po", 5)) if reglages else 5
	if choix(reglages, "groupe.resurrection") == "B":
		return base
	return base + carre * niveau * niveau


## Point 8b, option C : le temple demande une quête au-delà du niveau 50.
static func quete_de_resurrection(reglages: Reglages, niveau: int) -> bool:
	return choix(reglages, "groupe.resurrection") == "C" and niveau > 50


## Point 9b : prime d'un compagnon en po, à la solde ou à la part. Le compagnon du jour 1
## coûte 50 × N (25 × N à la part) jusqu'au niveau 10, quelle que soit l'option.
static func prime_po(reglages: Reglages, niveau: int, a_la_part: bool, jour_1: bool = false) -> int:
	if jour_1 and niveau <= 10:
		return (25 if a_la_part else 50) * niveau
	match choix(reglages, "groupe.prime"):
		"B":
			return (25 if a_la_part else 50) * niveau
		"C":
			return (50 if a_la_part else 100) * niveau
	if a_la_part:
		return maxi(25 * niveau, floori(2.5 * niveau * niveau))
	return maxi(50 * niveau, 5 * niveau * niveau)


## Point 10 : les dons de palier sont-ils offerts ? (C : pas d'étapes.)
static func dons_de_palier(reglages: Reglages) -> bool:
	return choix(reglages, "prog.gains_etapes") != "C"


## Point 11 : multiplicateur d'un mur (palissade, muraille, chateau, fort) pour une unité
## d'un camp donné (soldats, monstres_lies ou autre). 1 si le mur ne s'applique pas.
static func mult_mur(reglages: Reglages, mur: String, unite: String) -> float:
	var p := parametres(reglages, "ville.murs")
	var concernes: Array = p.get("s_applique_a", [])
	if not (concernes.has("tous") or concernes.has(unite)):
		return 1.0
	var mults: Dictionary = p.get("mult", {})
	var v: Variant = mults.get(mur, 1.0)
	if v is String:
		# « comme muraille »
		v = mults.get(str(v).trim_prefix("comme ").strip_edges(), 1.0)
	return float(v)
