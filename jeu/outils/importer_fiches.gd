@tool
extends EditorScript
## Importe les fiches de l'app de suivi dans le jeu.
##
## 1. Exporte les fiches depuis l'app et remplace donnees/app/fiches-app.json.
## 2. Ouvre ce fichier dans l'éditeur de script de Godot.
## 3. Menu Fichier > Exécuter (Ctrl+Maj+X).
## Le résultat s'affiche dans le panneau Sortie.
##
## Sans éditeur (ligne de commande) :
##   godot --headless --path jeu -s res://outils/importer_fiches_cli.gd


func _run() -> void:
	var rapport := ImporteurFiches.importer()
	print(ImporteurFiches.resume(rapport))
	EditorInterface.get_resource_filesystem().scan()
