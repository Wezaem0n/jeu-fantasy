extends SceneTree
## Import des fiches en ligne de commande :
##   godot --headless --path jeu -s res://outils/importer_fiches_cli.gd


func _init() -> void:
	var rapport := ImporteurFiches.importer()
	print(ImporteurFiches.resume(rapport))
	quit(1 if not rapport.erreurs.is_empty() else 0)
