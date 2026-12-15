extends GutTest
## Conseil d'entrée dans un anneau et niveau normal du jour ([01], [02], [03], Proposé).

var catalogue: Catalogue
var reglages: Reglages


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()
	reglages = Partie.new(1, catalogue).reglages


func test_niveaux_conseilles() -> void:
	assert_eq(ConseilAnneau.niveau_conseille(1, 2, reglages), 0, "pas de conseil à l'anneau 1")
	assert_eq(ConseilAnneau.niveau_conseille(2, 2, reglages), 11)
	assert_eq(ConseilAnneau.niveau_conseille(3, 3, reglages), 21)
	assert_eq(ConseilAnneau.niveau_conseille(2, 1, reglages), 21, "solo : 10p + 1 (15 décembre)")
	assert_eq(ConseilAnneau.niveau_conseille(3, 6, reglages), 21, "au-delà de 4 : ligne 4")


## Cas 1 (2024) : duo de niveau 10 vers l'anneau 2 : élevé (38 %), un trio n'a que 13 %.
func test_cas_1_duo_niveau_10() -> void:
	assert_almost_eq(ConseilAnneau.risque(2, 2, 10, reglages), 0.380, 0.001)
	assert_eq(ConseilAnneau.mot(ConseilAnneau.risque(2, 2, 10, reglages), reglages), "élevé")
	assert_true(ConseilAnneau.un_compagnon_aiderait(2, 2, 10, reglages), "un trio n'a que 13 %")
	var texte := ConseilAnneau.texte_du_panneau(2, 2, 10, reglages)
	assert_string_contains(texte, "risque de défaite par combat est élevé")
	assert_string_contains(texte, "Conseillé : niveau 11, ou un compagnon de plus.")


## Cas 2 : trio de niveau 21 vers l'anneau 3, trait vert. Cas 3 : solo de niveau 16 vers
## l'anneau 2, trait rouge (il manque 5 niveaux pour 21) et risque élevé (43 %).
func test_cas_2_et_3() -> void:
	assert_eq(ConseilAnneau.couleur(3, 3, 21, reglages), "vert")
	assert_eq(ConseilAnneau.couleur(2, 1, 16, reglages), "rouge")
	assert_almost_eq(ConseilAnneau.risque(2, 1, 16, reglages), 0.429, 0.001)
	assert_eq(ConseilAnneau.mot(ConseilAnneau.risque(2, 1, 16, reglages), reglages), "élevé")
	assert_eq(ConseilAnneau.couleur(3, 2, 10, reglages), "rouge")
	assert_almost_eq(ConseilAnneau.risque(2, 2, 21, reglages), 0.087 * 0.5, 0.0001, "rang +2 : × 0,5")
	assert_almost_eq(ConseilAnneau.risque(7, 2, 10, reglages), 0.525, 0.0001, "au-delà de l'anneau 4 : ligne 4")


func test_niveau_normal_du_jour() -> void:
	assert_almost_eq(Auberge.niveau_normal(10, reglages), Auberge.niveau_du_joueur_normal(10), 0.001, "r = 1 jusqu'au jour 15")
	# r va de 1 au jour 15 à 0,78 au jour 90 (15 décembre).
	assert_almost_eq(Auberge.niveau_normal(30, reglages), sqrt(30 / 0.18 + 1.0) * 0.956, 0.01)
	assert_almost_eq(Auberge.niveau_normal(120, reglages), sqrt(120 / 0.18 + 1.0) * 0.78, 0.01)
	assert_almost_eq(Auberge.niveau_normal(1200, reglages), 63.7, 0.1)


func test_annonce_et_panneau_dans_la_partie() -> void:
	var partie := Partie.lancer(Lancement.new(31, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	assert_eq(partie.taille_du_groupe(), 1)
	var chemin: Array[Vector2i] = []
	for i in range(1, 9):
		chemin.append(Vector2i(i, 0))
	assert_eq(partie.anneau_a_signaler(chemin), 2, "solo de niveau 1 vers l'anneau 2")
	partie.anneaux_sans_avertir[2] = true
	assert_eq(partie.anneau_a_signaler(chemin), 0, "« Ne plus me prévenir »")
	var annonces: Array = []
	partie.bus.evenement.connect(func(nom: StringName, d: Dictionary) -> void:
		if nom == &"anneau_pret":
			annonces.append(int(d["anneau"])))
	partie.heros_principal().niveau = 21 # solo : 10p + 1
	partie.executer(OrdreFinirJournee.new())
	assert_eq(annonces, [2])
	partie.executer(OrdreFinirJournee.new())
	assert_eq(annonces, [2], "une fois par anneau")
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_true(relue.anneaux_prets.has(2) and relue.anneaux_sans_avertir.has(2))
