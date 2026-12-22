#!/bin/sh
# Copie le travail de conception du dossier partagé du projet dans conception/
# (décision d'Alexandre du 22 déc.). Les originaux restent dans le dossier partagé,
# où les fils [01] à [05] continuent de travailler ; ce dossier en garde l'historique.
# Exclus : PDF (sources SRD, trop lourds), caches Python, export/ (déjà dans
# jeu/donnees/app/fiches-app.json), uploads/.
# Usage, depuis la racine du dépôt : sh conception/synchroniser.sh [dossier_partagé]
set -eu
SOURCE="${1:-/mnt/project-files}"
# La copie est refaite à neuf (sauf LISEZMOI.md et ce script) : un fichier retiré du
# dossier partagé disparaît aussi ici, et Git en garde l'historique.
find conception -mindepth 1 -maxdepth 1 ! -name LISEZMOI.md ! -name synchroniser.sh -exec rm -rf {} +
(cd "$SOURCE" && tar -cf - --exclude='*.pdf' --exclude='__pycache__' --exclude='*.pyc' \
  --exclude='./export' --exclude='./uploads' .) | tar -xf - -C conception
echo "Copie faite depuis $SOURCE. Vérifier avec : git status conception/"
