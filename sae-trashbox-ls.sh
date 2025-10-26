#!/bin/bash
working_directory=sae_broyeur
if ! pwd | grep $working_directory > /dev/null 2>&1 ; then
  echo "Vous n'êtes pas dans le dossier $working_directory !!";
  exit 1
fi

TRASH_DIR=".sh-trashbox"
INDEX_FILE="$TRASH_DIR/INDEX"

# Vérifie si la corbeille est initialisée
if [ ! -d "$TRASH_DIR" ]; then
    echo "La corbeille n'est pas initialisée. Veuillez exécuter init-trashbox.sh."
    exit 1
fi

# Lister les fichiers avec leurs informations
if [ -s "$INDEX_FILE" ]; then
    cat "$INDEX_FILE" | while IFS=":" read -r ORDER DIRNAME FILENAME TIMESTAMP; do
        echo "$ORDER:$DIRNAME/$FILENAME (Supprimé le : $TIMESTAMP)"
    done
else
    echo "La corbeille est vide."
fi