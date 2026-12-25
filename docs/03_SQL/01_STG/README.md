# Couche STG – Staging

## Présentation

La couche STG est la première étape du processus ETL. Elle reçoit les données provenant des différentes sources avant leur transformation.

## Tables créées

La couche STG contient 7 tables :

1. `stg.rapport_terrain`
2. `stg.centre_hebergement`
3. `stg.usgs_json_brut`
4. `stg.usgs_seisme`
5. `stg.geonames`
6. `stg.worldbank_json_brut`
7. `stg.worldbank_population_rurale`

## Procédures de chargement

- `stg.usp_charger_rapports_terrain`
- `stg.usp_charger_centres`
- `stg.usp_charger_usgs`
- `stg.usp_charger_geonames`
- `stg.usp_charger_worldbank`
- `stg.usp_charger_tout`

## Résultats du chargement

| Source | Nombre de lignes |
|---|---:|
| Rapports de terrain | 179 |
| Centres d'hébergement | 40 |
| USGS | 331 |
| GeoNames | 153 872 |
| World Bank | 66 |

Les fichiers JSON bruts sont stockés sous forme de documents et ne correspondent pas à des lignes d'observations individuelles.
