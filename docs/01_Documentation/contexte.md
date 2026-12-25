# Contexte du projet

## Contexte général

La région d'Al Haouz est exposée au risque sismique. La gestion de ce risque nécessite de disposer d'informations fiables et organisées concernant les séismes, les localités, les douars, les centres d'hébergement et les populations concernées.

Ces informations proviennent de différentes sources et sont disponibles dans plusieurs formats, notamment CSV, TXT, JSON et GeoJSON.

## Problématique

La diversité des sources et des formats rend difficile la centralisation et l'exploitation des données.

Il est donc nécessaire de mettre en place une base de données permettant de regrouper ces informations, de les structurer et de vérifier leur cohérence.

## Solution proposée

Le projet propose de concevoir une base de données sous Microsoft SQL Server en utilisant une architecture organisée en plusieurs couches :

- **STG (Staging)** : réception des données provenant des sources.
- **ODS (Operational Data Store)** : nettoyage, transformation et organisation des données.
- **Data Warehouse** : couche décisionnelle envisagée comme une étape future.

Cette architecture permet de structurer progressivement les données et de préparer leur exploitation pour l'analyse du risque sismique.
