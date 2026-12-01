class_name EstimationRencontre
extends RefCounted
## L'estimation d'une rencontre avant de l'aborder ([02] 2.10, Proposé) : le moteur
## joue 20 combats rapides avec ce que les héros savent du groupe, dans un flux à part
## (domaine « estimation ») qui ne touche ni la partie ni le vrai combat.
## Bandes : favorable (au moins 85 % de victoires), incertain (50 à 85 %), défavorable
## (moins de 50 %) ; « risque de mort » si un héros meurt dans au moins 1 essai sur 10 ;
## « Résoudre » n'est proposé que si les 20 essais sont gagnés sans héros tombé.
##
## En attendant le brouillard ([01], [05]), les héros savent toute la composition.

const ESSAIS: int = 20
const ECART_DE_DEPART: int = 12


## composition : [{"fiche": id, "nombre": n}] ; numero : la rencontre estimée.
static func estimer(partie: Partie, composition: Array, numero: int) -> Dictionary:
	var victoires := 0
	var essais_mortels := 0
	var essais_avec_un_tombe := 0
	for essai in ESSAIS:
		var combat := Combat.preparer(partie.fabrique_de_plan.call(partie, numero), partie.groupe, composition,
			Hasard.flux(partie.hasard.seed_partie, "estimation", [numero, essai]), partie.catalogue, partie.reglages, ECART_DE_DEPART)
		var heros := combat.heros()
		if combat.jouer_jusqu_a_la_fin() in Combat.ISSUES_VICTOIRE:
			victoires += 1
		if heros.any(func(c: Combattant) -> bool: return c.mort):
			essais_mortels += 1
		if heros.any(func(c: Combattant) -> bool: return c.mort or c.pv <= 0):
			essais_avec_un_tombe += 1
	var part := float(victoires) / ESSAIS
	return {
		"victoires": victoires,
		"essais": ESSAIS,
		"bande": "favorable" if part >= 0.85 else ("incertain" if part >= 0.5 else "defavorable"),
		"risque_de_mort": essais_mortels * 10 >= ESSAIS,
		"resolution_possible": victoires == ESSAIS and essais_avec_un_tombe == 0,
	}
