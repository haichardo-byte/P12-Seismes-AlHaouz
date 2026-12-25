# Projet P12 – Gestion du risque sismique dans la région d'Al Haouz

## Présentation du projet

Ce projet consiste à concevoir une base de données sous SQL Server pour centraliser, organiser et exploiter des données liées au risque sismique dans la région d'Al Haouz.

Il s'appuie sur plusieurs sources de données : rapports de terrain, centres d'hébergement, événements sismiques, localités géographiques et données démographiques.

## Objectifs

- Centraliser les différentes sources de données.
- Mettre en place une couche de staging (STG).
- Transformer et organiser les données dans une couche ODS.
- Vérifier la qualité et la cohérence des données intégrées.

## Navigation du projet

| Partie | Description |
|---|---|
| [Contexte](01_Documentation/contexte.md) | Présentation du sujet et de la problématique |
| [Objectifs](01_Documentation/objectifs.md) | Objectifs du projet |
| [Sources de données](02_Sources/README.md) | Données originales et préparées |
| [Couche STG](03_SQL/01_STG/README.md) | Réception des données sources |
| [Couche ODS](03_SQL/02_ODS/README.md) | Transformation et organisation des données |
| [Vérifications](03_SQL/03_Verification/README.md) | Contrôles et résultats |

## Architecture technique

**Sources de données → STG → ODS → Data Warehouse (prévu)**

Le projet couvre actuellement les couches STG et ODS. La couche Data Warehouse constitue une étape ultérieure.

## Technologies utilisées

- Microsoft SQL Server 2019
- SQL
- Fichiers CSV, TXT, JSON et GeoJSON
- GitHub pour la gestion et la documentation du projet

## État d'avancement

- [x] Collecte des données sources
- [x] Chargement de la couche STG
- [x] Construction et chargement de la couche ODS
- [x] Vérifications des données
- [ ] Construction du Data Warehouse

## Structure du dépôt

- `01_Documentation/` : documentation générale
- `02_Sources/` : données originales et préparées
- `03_SQL/` : scripts SQL organisés par couche
- `04_Images_Captures/` : captures et illustrations du projet
