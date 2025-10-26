#!/bin/bash

# Vérification du répertoire de travail
working_directory="sae_broyeur"
if ! pwd | grep "$working_directory" > /dev/null 2>&1 ; then
  echo "Vous n'etes pas dans le dossier $working_directory !!"
  exit 1
fi

# Définition des fichiers et dossiers
TRASH_DIR=".sh-trashbox"
INDEX_FILE="$TRASH_DIR/INDEX"
C_SOURCE="transpose_mdp2.c"
TRANSPOSE_EXEC="./transpose_mdp"

# Compiler transpose_mdp.c si l'exécutable n'existe pas
if [ ! -x "$TRANSPOSE_EXEC" ]; then
    gcc "$C_SOURCE" -o "$TRANSPOSE_EXEC"
    if [ $? -ne 0 ]; then
        echo "Erreur : échec de la compilation de $C_SOURCE."
        exit 1
    fi
    chmod +x "$TRANSPOSE_EXEC"
fi

# Valeurs par défaut
OUTPUT_DIR="."
RECREATE_PATHS=false

while getopts "rd:" opt; do
    case $opt in
        r) RECREATE_PATHS=true ;;  # Mode recréer les chemins
        d) OUTPUT_DIR="$OPTARG" ;; # Spécification du dossier de sortie
        *) echo "Option invalide"; exit 1 ;;
    esac
done
shift $((OPTIND - 1))

if [ ! -d "$TRASH_DIR" ]; then
    echo "La corbeille n'est pas initialisée. Veuillez exécuter init-trashbox.sh."
    exit 1
fi

restore_item() {
    local ORDER="$1"
    local DIRNAME="$2"
    local FILENAME="$3"
    local TIMESTAMP="$4"
    local TRANS_KEY="$5"

    # Chemin vers le sous-dossier des fichiers transposés
    local TRASH_SUBDIR="$TRASH_DIR/$ORDER"

    if [ ! -d "$TRASH_SUBDIR" ]; then
        echo "Erreur : sous-dossier $TRASH_SUBDIR introuvable."
        return 1
    fi

    # Déplacer les fichiers transposés dans le répertoire courant
    for part_file in "$TRASH_SUBDIR"/output_part_*.txt; do
        if [ -f "$part_file" ]; then
            mv "$part_file" "./"
        fi
    done

    # Détransposer les fichiers dans le répertoire courant
    "$TRANSPOSE_EXEC" -d "$FILENAME" "$TRANS_KEY"
    if [ $? -ne 0 ]; then
        echo "Erreur : la détransposition a échoué pour $FILENAME."
        return 1
    fi

    # Supprimer les fichiers transposés dans le répertoire courant
    for part_file in output_part_*.txt; do
        if [ -f "$part_file" ]; then
            rm "$part_file"
        fi
    done

    # Nettoyer le sous-dossier de la corbeille
    rm -r "$TRASH_SUBDIR"

    # Déplacer le fichier restauré à sa destination finale
    if [ "$RECREATE_PATHS" = true ]; then
        local DEST_DIR="$OUTPUT_DIR/$DIRNAME"
        mkdir -p "$DEST_DIR"
        mv "$FILENAME" "$DEST_DIR/$FILENAME"
    fi
}

for FILE_ID in "$@"; do
    ENTRY=$(grep "^$FILE_ID:" "$INDEX_FILE")
    if [ -z "$ENTRY" ]; then
        echo "Erreur : ID $FILE_ID introuvable dans la corbeille."
        continue
    fi

    IFS=":" read -r ORDER DIRNAME FILENAME TIMESTAMP _ <<< "$ENTRY"

    read -p "Entrez la clé de transposition pour le fichier $FILENAME : " TRANS_KEY

    restore_item "$ORDER" "$DIRNAME" "$FILENAME" "$TIMESTAMP" "$TRANS_KEY"

    # Mise à jour de l'INDEX
    sed -i "/^$ORDER:/d" "$INDEX_FILE"
done
