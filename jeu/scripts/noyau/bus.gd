class_name Bus
extends RefCounted
## Le bus d'événements : la simulation annonce ce qui arrive (monstre tué, quête
## échouée, bâtiment fini…) et qui veut écoute, sans que les systèmes se connaissent.
## Les écrans, le journal et les quêtes s'abonnent ici.

## Émis pour chaque annonce, pour qui veut tout entendre (journal, débogage).
signal evenement(nom: StringName, donnees: Dictionary)

var _ecouteurs: Dictionary = {}


## Prévient tous ceux qui écoutent « nom ». Les données doivent rester simples
## (nombres, textes, ids), pour pouvoir être écrites dans le journal.
func annoncer(nom: StringName, donnees: Dictionary = {}) -> void:
	for appel: Callable in _ecouteurs.get(nom, []).duplicate():
		if appel.is_valid():
			appel.call(donnees)
	evenement.emit(nom, donnees)


## Appelle « appel(donnees) » à chaque annonce de « nom ».
func ecouter(nom: StringName, appel: Callable) -> void:
	if not _ecouteurs.has(nom):
		_ecouteurs[nom] = []
	if not (_ecouteurs[nom] as Array).has(appel):
		(_ecouteurs[nom] as Array).append(appel)


func ne_plus_ecouter(nom: StringName, appel: Callable) -> void:
	if _ecouteurs.has(nom):
		(_ecouteurs[nom] as Array).erase(appel)
