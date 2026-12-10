extends GutTest
## Compagnons à la solde ou à la part ([03], 10 décembre, Provisoire).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(seed_partie: int = 2024) -> Partie:
	return Partie.lancer(Lancement.new(seed_partie, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


## Une partie dont le premier candidat a cette préférence.
func _partie_avec_candidat(preference: StringName) -> Partie:
	for seed_partie in range(1, 200):
		var partie := _partie(seed_partie)
		if partie.candidats_auberge[0]["personnage"]["preference"] == String(preference):
			return partie
	return null


func test_primes() -> void:
	assert_eq([Auberge.prime_part_po(1), Auberge.prime_part_po(10), Auberge.prime_part_po(20)], [25, 250, 1000])
	var vus := {}
	for seed_partie in range(1, 40):
		for candidat in _partie(seed_partie).candidats_auberge:
			vus[candidat["personnage"]["preference"]] = true
	assert_eq(vus.size(), 2, "les deux préférences sortent")


func test_a_la_part_pas_de_salaire_et_10_pourcent() -> void:
	var partie := _partie_avec_candidat(&"part")
	assert_eq(partie.executer(OrdreRecruterCompagnon.new(0)), "")
	var compagnon: Personnage = partie.groupe[1]
	assert_eq(compagnon.statut, &"part")
	var tresor := partie.tresor_pc
	partie._payer_les_salaires()
	assert_eq(partie.tresor_pc, tresor, "pas de salaire à la part")
	# Vente d'un objet unique d'un butin où il était : 10 % pour lui.
	var gemmes := {"uid": partie.nouvel_uid(), "objet": Tresor.GEMMES, "etat": "neuf", "valeur_pc": 1000, "parts": [compagnon.identifiant]}
	partie.coffre.append(gemmes)
	tresor = partie.tresor_pc
	assert_eq(partie.executer(OrdreVendre.unique(gemmes["uid"])), "")
	assert_eq(partie.tresor_pc, tresor + 900)
	assert_eq(compagnon.part_touchee_pc, 100)


func test_le_salaire_seulement_a_la_solde() -> void:
	var partie := _partie_avec_candidat(&"solde")
	assert_eq(partie.executer(OrdreRecruterCompagnon.new(0)), "")
	var compagnon: Personnage = partie.groupe[1]
	assert_eq(compagnon.statut, &"solde")
	var salaire := Auberge.salaire_pc(compagnon.niveau)
	var tresor := partie.tresor_pc
	partie._payer_les_salaires()
	assert_eq(partie.tresor_pc, tresor - salaire, "le salaire à la solde")
	# Passer à la part : refusé (préférence solde, affinité 0), puis accepté à +5.
	assert_string_contains(partie.executer(OrdreChangerStatut.new(compagnon.identifiant, &"part")), "affinité")
	compagnon.jour_arrivee = partie.horloge.jour - 89
	assert_false(OrdreChangerStatut.accepte_la_part(partie, compagnon))
	compagnon.jour_arrivee = partie.horloge.jour - 90
	assert_true(OrdreChangerStatut.accepte_la_part(partie, compagnon), "90 jours de service")
	compagnon.jour_arrivee = partie.horloge.jour
	compagnon.affinite = 5
	var actions := partie.horloge.actions_restantes()
	assert_eq(partie.executer(OrdreChangerStatut.new(compagnon.identifiant, &"part")), "")
	assert_eq(partie.horloge.actions_restantes(), actions - 1)
	assert_eq(compagnon.statut, &"part")
	assert_string_contains(partie.executer(OrdreChangerStatut.new(compagnon.identifiant, &"solde")), "ce mois-ci")


func test_retour_a_la_solde_contre_la_difference() -> void:
	var partie := _partie_avec_candidat(&"part")
	assert_eq(partie.executer(OrdreRecruterCompagnon.new(0)), "")
	var compagnon: Personnage = partie.groupe[1]
	assert_eq(partie.executer(OrdreChangerStatut.new(compagnon.identifiant, &"part")), "%s est déjà à la part." % compagnon.nom)
	var tresor := partie.tresor_pc
	var difference := OrdreChangerStatut.difference_de_prime_pc(compagnon)
	assert_eq(difference, (Auberge.prime_po(compagnon.niveau) - Auberge.prime_part_po(compagnon.niveau)) * 100)
	assert_eq(partie.executer(OrdreChangerStatut.new(compagnon.identifiant, &"solde")), "")
	assert_eq(partie.tresor_pc, tresor - difference)
	# Le mois suivant, il peut revenir à la part sans frais : c'est sa préférence.
	partie.horloge.jour = 31
	partie.position = partie.ville.case_ville
	tresor = partie.tresor_pc
	assert_eq(partie.executer(OrdreChangerStatut.new(compagnon.identifiant, &"part")), "")
	assert_eq(partie.tresor_pc, tresor)
	partie.position += Vector2i(1, 0)
	var relue := Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue)
	assert_eq(relue.groupe[1].statut, &"part")
	assert_eq(relue.groupe[1].preference, &"part")
	assert_eq(relue.groupe[1].mois_changement_statut, 2)


func test_part_de_l_or() -> void:
	var a := Personnage.new()
	a.statut = &"part"
	var b := Personnage.new()
	b.statut = &"solde"
	var c := Personnage.new()
	c.statut = &"part"
	var presents: Array[Personnage] = [a, b, c]
	assert_eq(OrdreCombattre.partager_l_or(1099, presents, Reglages.charger()), 1099 - 109 - 109)
	assert_eq(a.part_touchee_pc, 109)
	assert_eq(b.part_touchee_pc, 0)
