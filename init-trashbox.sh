#!/bin/bash
working_directory=sae_broyeur
if ! pwd | grep "$working_directory" > /dev/null 2>&1 ; then
  echo "Vous n'êtes pas dans le dossier $working_directory !!"
  exit 1
fi

# Nom du dossier de corbeille
TRASH_DIR=".sh-trashbox"

# Vérifie si le dossier existe, sinon, le crée
if [ ! -d "$TRASH_DIR" ]; then
    mkdir "$TRASH_DIR"
    echo "1" > "$TRASH_DIR/ID"  # Initialise ID avec 1
    touch "$TRASH_DIR/INDEX"     # Crée un fichier INDEX vide
    echo "Corbeille initialisée dans $TRASH_DIR."
else
    echo "La corbeille existe déjà."
fi