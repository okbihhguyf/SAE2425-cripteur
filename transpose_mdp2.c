#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAX_MESSAGE 10000
#define MAX_KEY 100
#define MAX_FILENAME 256

// Fonction pour creer une carte d'ordre basee sur une cle
void construire_carte(const char *cle, int *ordre) {
    int longueur = strlen(cle);
    int indices[MAX_KEY];

    for (int i = 0; i < longueur; i++) {
        indices[i] = i; // initialisation des indices
    }

    // Tri les indices selon le mdp
    for (int i = 0; i < longueur - 1; i++) {
        for (int j = i + 1; j < longueur; j++) {
            if (cle[indices[i]] > cle[indices[j]]) {
                int temp = indices[i];
                indices[i] = indices[j];
                indices[j] = temp;
            }
        }
    }

    // Construire l'ordre
    for (int i = 0; i < longueur; i++) {
        ordre[indices[i]] = i;
    }
}

void transposer_fichier(const char *fichier_source, const char *mot_de_passe) {
    char message[MAX_MESSAGE];
    char colonnes[MAX_KEY][MAX_MESSAGE] = {{0}};
    int ordre[MAX_KEY];

    // Lire le fichier source
    FILE *fichier = fopen(fichier_source, "r");
    if (!fichier) {
        printf("Erreur : impossible d'ouvrir le fichier %s\n", fichier_source);
        return;
    }
    size_t longueur_message = fread(message, 1, MAX_MESSAGE, fichier);
    fclose(fichier);
    message[longueur_message] = '\0';

    // Construire l'ordre de transposition
    construire_carte(mot_de_passe, ordre);
    int longueur_cle = strlen(mot_de_passe);

    // Repartir les caracteres
    for (size_t i = 0; i < longueur_message; i++) {
        int colonne_reelle = ordre[i % longueur_cle];
        size_t len = strlen(colonnes[colonne_reelle]);
        colonnes[colonne_reelle][len] = message[i];
        colonnes[colonne_reelle][len + 1] = '\0';
    }

    // Sauvegarder les colonnes dans des fichiers
    for (int i = 0; i < longueur_cle; i++) {
        char nom_fichier[MAX_FILENAME];
        sprintf(nom_fichier, "output_part_%d.txt", i + 1);
        FILE *fichier_sortie = fopen(nom_fichier, "w");
        if (fichier_sortie) {
            fprintf(fichier_sortie, "%s", colonnes[i]);
            fclose(fichier_sortie);
        } else {
            printf("Erreur : impossible de creer le fichier %s\n", nom_fichier);
        }
    }
}

void detransposer_fichier(const char *fichier_sortie, const char *mot_de_passe) {
    char colonnes[MAX_KEY][MAX_MESSAGE] = {{0}};
    int ordre[MAX_KEY];

    construire_carte(mot_de_passe, ordre);
    int longueur_cle = strlen(mot_de_passe);

    for (int i = 0; i < longueur_cle; i++) {
        char nom_fichier[MAX_FILENAME];
        sprintf(nom_fichier, "output_part_%d.txt", ordre[i] + 1);
        FILE *fichier = fopen(nom_fichier, "r");
        if (fichier) {
            fread(colonnes[i], 1, MAX_MESSAGE, fichier);
            fclose(fichier);
        } else {
            printf("Erreur : impossible d'ouvrir le fichier %s\n", nom_fichier);
            return;
        }
    }

    // Reconstituer et sauvegarder le message
    FILE *fichier_sortie_f = fopen(fichier_sortie, "w");
    if (!fichier_sortie_f) {
        printf("Erreur : impossible de creer le fichier %s\n", fichier_sortie);
        return;
    }

    size_t index = 0;
    while (1) {
        int fini = 1;
        for (int i = 0; i < longueur_cle; i++) {
            if (colonnes[i][index] != '\0') {
                fputc(colonnes[i][index], fichier_sortie_f);
                fini = 0;
            }
        }
        if (fini) break;
        index++;
    }
    fclose(fichier_sortie_f);
    printf("Fichier original reconstitue dans %s\n", fichier_sortie);
}

int main(int argc, char *argv[]) {
    if (argc != 4) {
        printf("Usage : %s [-t|-d] <fichier_source> <mot_de_passe>\n", argv[0]);
        return 1;
    }

    const char *option = argv[1];
    const char *fichier_source = argv[2];
    const char *mot_de_passe = argv[3];

    if (strcmp(option, "-t") == 0) {
        transposer_fichier(fichier_source, mot_de_passe);
    } else if (strcmp(option, "-d") == 0) {
        detransposer_fichier(fichier_source, mot_de_passe);
    } else {
        printf("Option invalide : utilisez -t pour transposer ou -d pour detransposer.\n");
        return 1;
    }

    return 0;
}