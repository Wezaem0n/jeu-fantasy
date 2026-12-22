# Conception — copie versionnée du dossier partagé

Décision d'Alexandre du 22 déc. 2026 : le travail de conception des fils [00] à [05] (scripts Python, JSON, notes, app de suivi, captures) est versionné ici pour en garder l'historique et pouvoir revenir en arrière.

- **Les originaux restent dans le dossier partagé du projet** (`/mnt/project-files/`) : les fils continuent d'y travailler. Ce dossier en est une copie.
- **Ne rien modifier ici à la main** : modifier dans le dossier partagé, puis relancer la copie depuis la racine du dépôt :
  `sh conception/synchroniser.sh` puis commit (« Conception : copie du <date> »).
- **Quand copier :** à la fin de chaque tâche d'un fil qui a touché le dossier partagé, et avant toute PR qui recopie un de ces fichiers dans `jeu/donnees/`.
- **Exclus :** les PDF du SRD (`regles-srd52/`, sources lourdes, téléchargeables), les caches Python, `export/` (déjà dans `jeu/donnees/app/fiches-app.json`) et `uploads/`.
- **Rien ici n'est lu par le jeu.** Ce qui est codé fait foi dans `jeu/donnees/` (décision du 22 déc.) ; ce dossier est l'historique de la conception.
