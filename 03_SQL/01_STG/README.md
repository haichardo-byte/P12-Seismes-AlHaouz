# Couche STG — Staging

## 1. Présentation

La couche STG (Staging) est la première étape du processus ETL.

Elle permet de recevoir les données provenant des différentes sources avant leur transformation et leur intégration dans la couche ODS.

Dans notre projet, les données sont conservées autant que possible dans leur format d'origine afin de faciliter leur traitement.

## 2. Sources traitées

| Source | Format | Nombre de lignes |
|---|---|---:|
| Rapports de terrain | CSV | 179 |
| Centres d'hébergement | CSV | 40 |
| USGS | GeoJSON | 331 |
| GeoNames | TXT | 153 872 |
| World Bank | JSON | 66 |

## 3. Tables créées

La couche STG contient 7 tables :

1. `stg.rapport_terrain`
2. `stg.centre_hebergement`
3. `stg.usgs_json_brut`
4. `stg.usgs_seisme`
5. `stg.geonames`
6. `stg.worldbank_json_brut`
7. `stg.worldbank_population_rurale`

Les tables JSON brutes conservent le contenu original des fichiers. Les autres tables contiennent les données structurées.

## 4. Procédures de chargement

Les procédures stockées créées sont :

- `stg.usp_charger_rapports_terrain`
- `stg.usp_charger_centres`
- `stg.usp_charger_usgs`
- `stg.usp_charger_geonames`
- `stg.usp_charger_worldbank`
- `stg.usp_charger_tout`

La procédure globale permet de lancer le chargement des différentes sources.

## 5. Résultats obtenus

| Source | Lignes chargées |
|---|---:|
| Rapports de terrain | 179 |
| Centres | 40 |
| USGS | 331 |
| GeoNames | 153 872 |
| World Bank | 66 |
| **Total** | **154 488** |

Le chargement de la couche STG a permis de centraliser les données des cinq sources avant leur transformation dans l'ODS.

## 6. Passage vers l'ODS

Après le chargement dans STG, les données sont nettoyées, contrôlées et organisées dans la couche ODS.
