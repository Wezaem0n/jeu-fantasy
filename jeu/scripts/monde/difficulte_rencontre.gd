class_name DifficulteRencontre
extends RefCounted
## Les chiffres de D&D pour juger une rencontre (DMG 5e, repris du modèle de [05],
## « à revérifier » d'après lui) : XP par FP, seuils par personnage et multiplicateur
## selon le nombre de monstres.
## Le niveau du jeu va de 1 à 100 : niveau D&D = niveau ÷ 5 (au moins 1).

const XP_PAR_FP := {
	"0": 10, "1/8": 25, "1/4": 50, "1/2": 100, "1": 200, "2": 450, "3": 700, "4": 1100,
	"5": 1800, "6": 2300, "7": 2900, "8": 3900, "9": 5000, "10": 5900, "11": 7200,
	"12": 8400, "13": 10000, "14": 11500, "15": 13000, "16": 15000, "17": 18000,
	"18": 20000, "19": 22000, "20": 25000, "21": 33000, "22": 41000, "23": 50000, "24": 62000,
}
## Seuils facile, moyen, difficile, mortel pour un personnage, par niveau D&D.
const SEUILS := {
	1: [25, 50, 75, 100], 2: [50, 100, 150, 200], 3: [75, 150, 225, 400], 4: [125, 250, 375, 500],
	5: [250, 500, 750, 1100], 6: [300, 600, 900, 1400], 7: [350, 750, 1100, 1700],
	8: [450, 900, 1400, 2100], 9: [550, 1100, 1600, 2400], 10: [600, 1200, 1900, 2800],
	11: [800, 1600, 2400, 3600], 12: [1000, 2000, 3000, 4500], 13: [1100, 2200, 3400, 5100],
	14: [1250, 2500, 3800, 5700], 15: [1400, 2800, 4300, 6400], 16: [1600, 3200, 4800, 7200],
	17: [2000, 3900, 5900, 8800], 18: [2100, 4200, 6300, 9500], 19: [2400, 4900, 7300, 10900],
	20: [2800, 5700, 8500, 12700],
}
## Budget d'XP d'une rencontre difficile pour un personnage, par niveau D&D (règles 2024, SRD 5.2) :
## il se compare à l'XP des monstres sans multiplicateur de nombre.
const BUDGET_2024 := {
	1: 100, 2: 200, 3: 400, 4: 500, 5: 1100, 6: 1400, 7: 1700, 8: 2100, 9: 2600, 10: 3100,
	11: 4100, 12: 4700, 13: 5400, 14: 6200, 15: 7800, 16: 9800, 17: 11700, 18: 14200, 19: 17200, 20: 22000,
}
const ECHELLE := [0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 4.0, 5.0]

enum { TRIVIALE, FACILE, MOYENNE, DIFFICILE, MORTELLE }


## « 1/4 » → 0,25.
static func fp_en_nombre(fp: String) -> float:
	if "/" in fp:
		var parts := fp.split("/")
		return float(parts[0]) / maxf(1.0, float(parts[1]))
	return float(fp)


static func xp_du_fp(fp: String) -> int:
	return int(XP_PAR_FP.get(fp, 0))


## L'XP d'un monstre pour la jauge : l'XP de son FP, multipliée par le facteur des monstres
## que la jauge sous-estime (regles.json « jauge.facteur_xp », [02], Proposé (provisoire)).
static func xp_pour_la_jauge(id_fiche: String, fp: String, reglages: Reglages) -> float:
	var facteurs: Variant = reglages.valeur("jauge.facteur_xp", {}) if reglages else {}
	var facteur := float((facteurs as Dictionary).get(id_fiche, 1.0)) if facteurs is Dictionary else 1.0
	return xp_du_fp(fp) * facteur


## Multiplicateur de D&D pour « nombre » monstres face à « groupe » personnages.
static func multiplicateur(nombre: int, groupe: int) -> float:
	var i := 1 if nombre == 1 else 2 if nombre == 2 else 3 if nombre <= 6 else 4 if nombre <= 10 else 5 if nombre <= 14 else 6
	if groupe < 3:
		i += 1
	elif groupe >= 6:
		i -= 1
	return ECHELLE[clampi(i, 0, ECHELLE.size() - 1)]


## Seuils du groupe (facile, moyen, difficile, mortel) pour « groupe » personnages de
## niveau de jeu « niveau », interpolés entre deux niveaux D&D.
static func seuils_du_groupe(niveau: float, groupe: int) -> Array[float]:
	var d := clampf(niveau / 5.0, 1.0, 20.0)
	var n := int(d)
	var bas: Array = SEUILS[n]
	var haut: Array = SEUILS[mini(n + 1, 20)]
	var seuils: Array[float] = []
	for i in 4:
		seuils.append((float(bas[i]) + (d - n) * (float(haut[i]) - float(bas[i]))) * groupe)
	return seuils


## Budget 2024 de « groupe » personnages de niveau de jeu « niveau », interpolé de même.
static func budget_2024(niveau: float, groupe: int) -> float:
	var d := clampf(niveau / 5.0, 1.0, 20.0)
	var n := int(d)
	return lerpf(BUDGET_2024[n], BUDGET_2024[mini(n + 1, 20)], d - n) * groupe


static func difficulte(xp_ajustes: float, seuils: Array[float]) -> int:
	for i in 4:
		if xp_ajustes < seuils[i]:
			return i
	return MORTELLE


## La jauge à bandes fixes (R15 de [03], Proposé (provisoire)) : pour les menaces, les expéditions et
## l'aperçu sur la carte ; avant un combat joué, c'est l'estimation en 20 essais.
## Favorable = triviale ou facile ; incertaine = moyenne ou difficile, plus « mortelle »
## jusqu'à 1,5 fois le seuil difficile pour un groupe de 3 ou plus aux rangs 1 à 4, et
## jusqu'à 2 fois pour tout groupe de 2 ou plus dès le rang 5 ; défavorable = le reste.
## Un lanceur seul face à une seule créature au contact passe d'un cran vers le défavorable.
const BANDES: Array[String] = ["favorable", "incertaine", "defavorable"]


static func bande(xp_ajustes: float, seuils: Array[float], groupe: int, rang: int,
		lanceur_seul_au_contact: bool = false) -> String:
	var cran := 0
	match difficulte(xp_ajustes, seuils):
		TRIVIALE, FACILE:
			cran = 0
		MOYENNE, DIFFICILE:
			cran = 1
		_:
			var rapport := xp_ajustes / maxf(1.0, seuils[2])
			var tolere := 0.0
			if rang <= 4 and groupe >= 3:
				tolere = 1.5
			elif rang >= 5 and groupe >= 2:
				tolere = 2.0
			cran = 1 if rapport <= tolere else 2
	if lanceur_seul_au_contact:
		cran += 1
	return BANDES[mini(cran, 2)]
