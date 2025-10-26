#!/bin/bash

working_directory="sae_broyeur"
if ! pwd | grep "$working_directory" > /dev/null 2>&1 ; then
  echo "Vous n'êtes pas dans le dossier $working_directory !!"
  exit 1
fi

# Définition des fichiers et dossiers
TRASH_DIR=".sh-trashbox"
ID_FILE="$TRASH_DIR/ID"
INDEX_FILE="$TRASH_DIR/INDEX"
C_SOURCE="transpose_mdp2.c"
TRANSPOSE_EXEC="./transpose_mdp"

if [ ! -d "$TRASH_DIR" ]; then
    echo "La corbeille n'est pas initialisée. Veuillez exécuter init-trashbox.sh."
    exit 1
fi

if [ ! -x "$TRANSPOSE_EXEC" ]; then
    echo "Compilation de $C_SOURCE..."
    gcc "$C_SOURCE" -o "$TRANSPOSE_EXEC"
    if [ $? -ne 0 ]; then
        echo "Erreur : échec de la compilation de $C_SOURCE."
        exit 1
    fi
    chmod +x "$TRANSPOSE_EXEC"
fi

delete_file() {
    local FILEPATH="$1"

    if [ ! -e "$FILEPATH" ]; then
        echo "Erreur : le fichier $FILEPATH n'existe pas."
        return 1
    fi

    local FILENAME=$(basename "$FILEPATH")
    local DIRNAME=$(dirname "$FILEPATH")
    local RELATIVE_PATH=$(realpath --relative-to="$PWD" "$DIRNAME")
    local ORDER=$(cat "$ID_FILE")
    local TRASH_SUBDIR="$TRASH_DIR/$ORDER"

    # Créer un sous-dossier spécifique pour l'ID dans la corbeille
    mkdir -p "$TRASH_SUBDIR"

    # Déplacer temporairement le fichier dans le sous-dossier
    if ! mv "$FILEPATH" "$TRASH_SUBDIR/$FILENAME"; then
        echo "Erreur : impossible de déplacer $FILEPATH dans la corbeille."
        return 1
    fi

    # Demander la clé de transposition
    read -p "Entrez la clé de transposition pour le fichier $FILENAME : " TRANS_KEY

    # Appel de l'outil transpose_mdp pour transposer le fichier
    "$TRANSPOSE_EXEC" -t "$TRASH_SUBDIR/$FILENAME" "$TRANS_KEY"
    if [ $? -ne 0 ]; then
        echo "Erreur : la transposition a échoué."
        rm "$TRASH_SUBDIR/$FILENAME"  # Nettoyage en cas d'erreur
        return 1
    fi

    # Déplacer les fichiers transposés dans le sous-dossier de la corbeille
    for part_file in output_part_*.txt; do
        if [ -f "$part_file" ]; then
            mv "$part_file" "$TRASH_SUBDIR/"
        fi
    done

    # Supprimer le fichier original après transposition
    rm "$TRASH_SUBDIR/$FILENAME"

    # Ajouter l'entrée dans INDEX avec la clé de transposition
    local TIMESTAMP=$(date +"%Y%m%d%H%M%S")
    echo "$ORDER:$RELATIVE_PATH:$FILENAME:$TIMESTAMP:$TRANS_KEY" >> "$INDEX_FILE"

    # Incrémenter l'ID
    local NEW_ORDER=$((ORDER + 1))
    echo "$NEW_ORDER" > "$ID_FILE"

    echo "Fichier $FILENAME transposé et placé dans la corbeille sous l'identifiant $ORDER."
}

# Fonction pour supprimer un dossier
delete_directory() {
    local DIRPATH="$1"

    if [ ! -d "$DIRPATH" ]; then
        echo "Erreur : $DIRPATH n'est pas un dossier."
        return 1
    fi

    for ITEM in "$DIRPATH"/*; do
        if [ -d "$ITEM" ]; then
            delete_directory "$ITEM"  # Appel récursif pour les sous-dossiers
        elif [ -f "$ITEM" ]; then
            delete_file "$ITEM"  # Suppression des fichiers
        fi
    done

    # Suppression du dossier lui-même
    local FILENAME=$(basename "$DIRPATH")
    local DIRNAME=$(dirname "$DIRPATH")
    local RELATIVE_PATH=$(realpath --relative-to="$PWD" "$DIRNAME")
    local ORDER=$(cat "$ID_FILE")
    local TRASH_SUBDIR="$TRASH_DIR/$ORDER"

    mkdir -p "$TRASH_SUBDIR"
    if ! mv "$DIRPATH" "$TRASH_SUBDIR/$FILENAME"; then
        echo "Erreur : impossible de déplacer le dossier $DIRPATH dans la corbeille."
        return 1
    fi

    local TIMESTAMP=$(date +"%Y%m%d%H%M%S")
    echo "$ORDER:$RELATIVE_PATH:$FILENAME:$TIMESTAMP" >> "$INDEX_FILE"

    local NEW_ORDER=$((ORDER + 1))
    echo "$NEW_ORDER" > "$ID_FILE"
    echo "Dossier $FILENAME déplacé dans la corbeille sous l'identifiant $ORDER."
}

# Parcourt chaque élément passé en argument
for FILEPATH in "$@"; do
    if [ -d "$FILEPATH" ]; then
        delete_directory "$FILEPATH"
    elif [ -f "$FILEPATH" ]; then
        delete_file "$FILEPATH"
    else
        echo "Erreur : $FILEPATH n'est ni un fichier ni un dossier valide."
    fi
done
