# Vérifications et résultats

## 1. Objectif

Cette partie présente les contrôles effectués après les chargements des données dans les couches STG et ODS.

L'objectif est de vérifier que les données ont été correctement chargées et que les transformations ont donné les résultats attendus.

## 2. Vérification de la couche STG

Les volumes chargés dans STG sont les suivants :

| Source | Nombre de lignes |
|---|---:|
| Rapports de terrain | 179 |
| Centres d'hébergement | 40 |
| USGS | 331 |
| GeoNames | 153 872 |
| World Bank | 66 |

Total : 154 488 lignes structurées.

## 3. Vérification de la couche ODS

Les principaux résultats vérifiés sont :

| Table | Nombre de lignes |
|---|---:|
| Communes | 10 |
| Douars | 179 |
| Évaluations | 179 |
| Centres | 40 |
| Gestionnaires | 4 |
| Séismes | 331 |
| Localités | 46 946 |
| Population rurale | 66 |

## 4. Contrôle des chargements

Les journaux ETL ont permis de vérifier les résultats des chargements.

Les cinq chargements ODS se sont terminés avec le statut `SUCCES`.

- Rapports de terrain : 179 lus, 179 chargés, 0 rejeté.
- Centres : 40 lus, 40 chargés, 0 rejeté.
- USGS : 331 lus, 331 chargés, 0 rejeté.
- GeoNames : 46 946 chargés, les autres enregistrements ont été ignorés car hors périmètre.
- World Bank : 66 lus, 66 chargés, 0 rejeté.

## 5. Analyse de la saturation des centres

La vue `ods.v_centre_saturation` permet de comparer le nombre de personnes hébergées à la capacité de chaque centre.

Résultat : 20 centres présentent un dépassement de capacité.

Ce contrôle permet d'identifier les centres qui nécessitent une attention particulière.

## 6. Conclusion

Les contrôles réalisés confirment le bon déroulement des chargements STG et ODS. Les données sont disponibles dans les tables de l'ODS pour les prochaines étapes du projet.
