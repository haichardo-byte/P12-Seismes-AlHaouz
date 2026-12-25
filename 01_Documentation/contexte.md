# Contexte du projet

## 1. Contexte général

La région d'Al Haouz est exposée aux risques sismiques. Un séisme peut provoquer des dégâts matériels, perturber les routes et créer des besoins urgents pour les populations touchées.

La gestion de ces situations nécessite des informations fiables et centralisées.

## 2. Problématique

Les informations utiles à la gestion d'une catastrophe peuvent provenir de plusieurs sources et être enregistrées dans différents formats : CSV, TXT et JSON.

La difficulté consiste à regrouper, organiser, nettoyer et exploiter ces données dans une base de données centralisée.

## 3. Solution proposée

Nous proposons de mettre en place un processus ETL avec Microsoft SQL Server afin de :

- Collecter les données provenant de différentes sources.
- Les charger dans une zone de préparation (STG).
- Les nettoyer et les organiser dans une couche opérationnelle (ODS).
- Faciliter leur exploitation pour la gestion des urgences.

## 4. Périmètre actuel

Le travail réalisé couvre les couches STG et ODS.
