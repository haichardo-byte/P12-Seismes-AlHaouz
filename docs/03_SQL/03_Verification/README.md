# Vérification et validation des données

## Objectif

Cette étape permet de vérifier que les données ont été correctement chargées dans les couches STG et ODS.

Les contrôles portent notamment sur :
- Le nombre de lignes chargées.
- La cohérence des données.
- Les éventuelles erreurs de chargement.
- La saturation des centres d'hébergement.

## Résultats des vérifications

### Couche STG

Les données des cinq sources ont été chargées avec succès :

| Source | Lignes chargées |
|---|---:|
| Rapports de terrain | 179 |
| Centres d'hébergement | 40 |
| USGS | 331 |
| GeoNames | 153 872 |
| World Bank | 66 |

### Couche ODS

Les principales tables ont été vérifiées :

| Table | Lignes |
|---|---:|
| Communes | 10 |
| Douars | 179 |
| Évaluations | 179 |
| Centres d'hébergement | 40 |
| Gestionnaires | 4 |
| Séismes | 331 |
| Localités | 46 946 |
| Population rurale | 66 |

## Bilan

- Les chargements STG et ODS ont été exécutés avec succès.
- Aucune ligne rejetée lors des chargements ODS.
- Les 40 centres d'hébergement ont été intégrés.
- 20 centres présentent un avertissement de saturation.

Les avertissements de saturation permettent d'identifier les centres dont la capacité d'accueil est dépassée. Ils ne représentent pas des erreurs de chargement.
