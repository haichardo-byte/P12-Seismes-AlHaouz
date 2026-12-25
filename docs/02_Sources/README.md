# Sources de données

Le projet utilise cinq sources principales :

## 1. Rapports de terrain
- Format : CSV
- Nombre d'enregistrements : 179

## 2. Centres d'hébergement
- Format original : XLSX
- Format utilisé par SQL Server : CSV
- Nombre de centres : 40

## 3. USGS
- Format : GeoJSON
- Nombre de séismes : 331
- Période : 2000–2026

## 4. GeoNames
- Format : TXT
- Enregistrements bruts : 153 872
- Localités conservées dans l'ODS : 46 946

## 5. World Bank
- Format original : JSON
- Format utilisé par SQL Server : CSV
- Nombre d'observations : 66
- Période : 1960–2025

## Organisation

Les données originales sont conservées dans `02_Sources/01_Donnees_Originales`.

Les fichiers utilisés pour les chargements SQL sont conservés dans `02_Sources/02_Donnees_Preparees_SQL`.
