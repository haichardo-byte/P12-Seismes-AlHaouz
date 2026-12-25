# Couche ODS – Operational Data Store

## Présentation

La couche ODS contient les données nettoyées, transformées et organisées sous forme de tables relationnelles.

Elle permet de centraliser les informations provenant des différentes sources dans une structure cohérente.

## Tables créées

La couche ODS contient 12 tables :

1. `ods.commune`
2. `ods.etat_route`
3. `ods.etat_route_alias`
4. `ods.categorie_besoin`
5. `ods.besoin_alias`
6. `ods.douar`
7. `ods.evaluation_douar`
8. `ods.gestionnaire`
9. `ods.centre_hebergement`
10. `ods.seisme`
11. `ods.localite`
12. `ods.population_rurale`

Une vue a également été créée :

- `ods.v_centre_saturation`

## Procédures de chargement

- `ods.usp_charger_evaluations`
- `ods.usp_charger_centres`
- `ods.usp_charger_seismes`
- `ods.usp_charger_localites`
- `ods.usp_charger_population_rurale`
- `ods.usp_charger_tout`

## Résultats du chargement

| Table | Nombre de lignes |
|---|---:|
| Communes | 10 |
| Douars | 179 |
| Évaluations | 179 |
| Centres d'hébergement | 40 |
| Gestionnaires | 4 |
| Séismes | 331 |
| Localités | 46 946 |
| Population rurale | 66 |

## Gestion de la saturation

La vue `ods.v_centre_saturation` permet de consulter l'état de saturation des centres d'hébergement.

Lors des vérifications, 20 centres ont été signalés comme saturés.

Ces avertissements ne signifient pas que le chargement a échoué : les 40 centres ont bien été intégrés dans l'ODS.
