extends SceneTree
## Rejoue les combats de test de [02] et écrit le rapport des écarts :
##   godot --headless --path jeu -s res://outils/calibrer_combats_cli.gd -- [tirages] [sortie.md] [T01,T02… ou tous] [fin_de_rang]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var tirages := int(args[0]) if args.size() > 0 else -1
	var sortie := args[1] if args.size() > 1 else "user://ecarts_combats.md"
	var filtre: PackedStringArray = args[2].split(",") if args.size() > 2 and args[2] != "tous" else PackedStringArray()
	var fin_de_rang := args.size() > 3 and args[3] == "fin_de_rang"
	var catalogue := Catalogue.depuis_dossier()
	var reglages := Reglages.charger()
	var lignes: PackedStringArray = [
		"| Cas | Combat | Victoires attendues | Victoires du moteur | Tolérance | Rounds (réf. / moteur) | Morts pour 1000 (réf. / moteur) | PV restants (réf. / moteur) |",
		"|---|---|---|---|---|---|---|---|"]
	for un_cas: Dictionary in CalibrageCombats.cas():
		if not filtre.is_empty() and not filtre.has(str(un_cas.get("id"))):
			continue
		var debut := Time.get_ticks_msec()
		var resultat := CalibrageCombats.jouer(un_cas, catalogue, reglages, tirages, fin_de_rang)
		var ligne := CalibrageCombats.ligne(un_cas, resultat)
		print(ligne, "  (", Time.get_ticks_msec() - debut, " ms, ", resultat.get("issues", {}), ")")
		lignes.append(ligne)
	var f := FileAccess.open(sortie, FileAccess.WRITE)
	f.store_string("\n".join(lignes) + "\n")
	f.close()
	quit(0)
