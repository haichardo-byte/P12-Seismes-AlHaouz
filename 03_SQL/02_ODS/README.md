# Couche ODS — Operational Data Store

## 1. Présentation

La couche ODS constitue la deuxième étape du processus ETL.

Elle reçoit les données provenant de la couche STG, puis les nettoie, les transforme et les organise dans des tables relationnelles.

Son objectif est de disposer de données plus propres, cohérentes et faciles à exploiter.

## 2. Les 12 tables de l'ODS

| Table | Rôle |
|---|---|
| `ods.commune` | Stocker les communes |
| `ods.etat_route` | Stocker les états officiels des routes |
| `ods.etat_route_alias` | Gérer les différentes écritures des états |
| `ods.categorie_besoin` | Stocker les catégories de besoins |
| `ods.besoin_alias` | Gérer les différentes écritures des besoins |
| `ods.douar` | Stocker les douars |
| `ods.evaluation_douar` | Stocker les évaluations de terrain |
| `ods.gestionnaire` | Stocker les gestionnaires |
| `ods.centre_hebergement` | Stocker les centres d'hébergement |
| `ods.seisme` | Stocker les séismes |
| `ods.localite` | Stocker les localités géographiques |
| `ods.population_rurale` | Stocker les observations de population |

## 3. Procédures de chargement

Les procédures stockées créées sont :

- `ods.usp_charger_evaluations`
- `ods.usp_charger_centres`
- `ods.usp_charger_seismes`
- `ods.usp_charger_localites`
- `ods.usp_charger_population_rurale`
- `ods.usp_charger_tout`

La procédure globale permet de lancer le chargement des différentes données depuis STG vers ODS.

## 4. Contrôles et transformations

Plusieurs traitements ont été effectués :

- Nettoyage et harmonisation des valeurs.
- Gestion des alias pour les états des routes et les besoins.
- Conversion des données dans les types appropriés.
- Organisation des données avec des clés primaires et étrangères.
- Filtrage des localités GeoNames pour conserver uniquement les lieux habités.

## 5. Résultats obtenus

| Élément | Nombre de lignes |
|---|---:|
| Communes | 10 |
| Douars | 179 |
| Évaluations | 179 |
| Centres d'hébergement | 40 |
| Gestionnaires | 4 |
| Séismes | 331 |
| Localités | 46 946 |
| Population rurale | 66 |

Les cinq chargements ODS ont été exécutés avec succès, sans lignes rejetées.

### Vue de contrôle

Une vue appelée `ods.v_centre_saturation` permet d'identifier les centres dont le nombre de personnes hébergées dépasse leur capacité.

Résultat : 20 centres présentent une situation de saturation.

## 6. Conclusion

La couche ODS permet de transformer les données brutes de STG en données structurées, cohérentes et reliées entre elles. Elle constitue une base pour les futures analyses du projet.
