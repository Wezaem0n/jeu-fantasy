class_name Ordres
extends RefCounted
## La liste des ordres connus, pour relire un journal ou une sauvegarde.

## Nom de l'ordre (Ordre.type()) -> sa classe. Ajoute ici chaque nouvel ordre.
static func types() -> Dictionary:
	return {
		&"se_reposer": OrdreSeReposer,
		&"finir_journee": OrdreFinirJournee,
		&"abandonner": OrdreAbandonner,
		&"ressusciter": OrdreRessusciter,
		&"choisir_chef": OrdreChoisirChef,
		&"combattre": OrdreCombattre,
		&"recruter_compagnon": OrdreRecruterCompagnon,
		&"marcher": OrdreMarcher,
		&"construire": OrdreConstruire,
		&"changer_impots": OrdreChangerImpots,
		&"acheter": OrdreAcheter,
		&"vendre": OrdreVendre,
		&"parler_quete": OrdreParlerQuete,
		&"choisir_camp": OrdreChoisirCamp,
		&"equiper": OrdreEquiper,
		&"deplacer_objet": OrdreDeplacerObjet,
		&"ramasser": OrdreRamasser,
		&"choisir_don": OrdreChoisirDon,
		&"changer_statut": OrdreChangerStatut,
		&"explorer": OrdreExplorer,
		&"fourrager": OrdreFourrager,
		&"dormir_a_l_auberge": OrdreDormirALAuberge,
		&"soigner_au_temple": OrdreSoignerAuTemple,
		&"fonder_ville": OrdreFonderVille,
		&"choix_histoire": OrdreChoixHistoire,
		&"parler_histoire": OrdreParlerHistoire,
		&"choisir_religion": OrdreChoisirReligion,
		&"leguer": OrdreLeguer,
		&"convaincre": OrdreConvaincre,
		&"entrer_lieu": OrdreEntrerLieu,
		&"payer_tribut": OrdrePayerTribut,
	}


## Recrée un ordre à partir de ce qu'Ordre.vers_dict() a écrit, ou null s'il est inconnu.
static func depuis_dict(donnees: Dictionary) -> Ordre:
	var type := StringName(str(donnees.get("type", "")))
	var connus := types()
	if not connus.has(type):
		push_error("Ordre inconnu : %s" % type)
		return null
	var ordre: Ordre = (connus[type] as GDScript).new()
	ordre.charger_parametres(donnees.get("parametres", {}))
	return ordre
