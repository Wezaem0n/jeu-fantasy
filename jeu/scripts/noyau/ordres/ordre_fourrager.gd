class_name OrdreFourrager
extends Ordre
## Fourrager (Règles du jeu, Proposé ; écart E9 de [01]) : 1 action, hors de la ville.
## Le meilleur héros fait Sagesse (Survie) contre DD 20 − 5 × nourriture de la case (+
## saison, à venir) ; un autre héros debout l'aide (avantage). Réussite : 1d6 + Sagesse
## rations (1 au moins) dans son sac. Une fois par case et par jour.


func type() -> StringName:
	return &"fourrager"


static func dd(partie: Partie, c: Vector2i) -> int:
	var nourriture := int(partie.monde().valeur_de_case(c, "nourriture", 0))
	return int(partie.reglages.valeur("fourrage.dd_base", 20)) - int(partie.reglages.valeur("fourrage.dd_par_nourriture", 5)) * nourriture


func verifier(partie: Partie) -> String:
	if partie.horloge.actions_restantes() < 1:
		return "Plus d'action aujourd'hui."
	if partie.en_ville():
		return "On ne fourrage pas en ville."
	if partie.groupe.all(func(p: Personnage) -> bool: return p.pv <= 0):
		return "Aucun héros en état de fourrager."
	if int(partie.cases_fouillees.get(OrdreExplorer.cle(partie.position), 0)) == partie.horloge.jour:
		return "Déjà fouillée aujourd'hui."
	return ""


func appliquer(partie: Partie) -> void:
	partie.cases_fouillees[OrdreExplorer.cle(partie.position)] = partie.horloge.jour
	var debout := partie.groupe.filter(func(p: Personnage) -> bool: return p.pv > 0)
	var meilleur: Personnage = debout[0]
	for p: Personnage in debout:
		if p.modificateur("sagesse") > meilleur.modificateur("sagesse"):
			meilleur = p
	var flux := Hasard.flux(partie.hasard.seed_partie, "fourrage", [partie.horloge.jour, OrdreExplorer.cle(partie.position)])
	var de := flux.de(20)
	if debout.size() > 1:
		de = maxi(de, flux.de(20))  # aide d'un autre héros : avantage (D&D)
	var jet := de + meilleur.modificateur("sagesse") - Vivres.malus_d20(meilleur, partie.reglages)
	var difficulte := dd(partie, partie.position)
	var rations := 0
	if jet >= difficulte:
		rations = maxi(int(partie.reglages.valeur("fourrage.min_rations", 1)), flux.de(6) + meilleur.modificateur("sagesse"))
		Inventaire.changer(meilleur.sac, Vivres.RATION, "neuf", rations)
	partie.bus.annoncer(&"fourrage", {"case": [partie.position.x, partie.position.y], "jet": jet, "dd": difficulte,
		"rations": rations, "personnage": meilleur.identifiant})
	partie.horloge.terminer_actions(1)
