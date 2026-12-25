USE P12_Seismes_Groupe;
GO

EXEC stg.usp_charger_tout
    @racine = N'C:\SQLData\';
GO

SELECT 'Rapports terrain' AS table_stg, COUNT(*) AS nombre
FROM stg.rapport_terrain
UNION ALL
SELECT 'Centres', COUNT(*) FROM stg.centre_hebergement
UNION ALL
SELECT 'USGS', COUNT(*) FROM stg.usgs_seisme
UNION ALL
SELECT 'GeoNames', COUNT(*) FROM stg.geonames
UNION ALL
SELECT 'World Bank', COUNT(*) FROM stg.worldbank_population_rurale;
GO

USE P12_Seismes_Groupe;
GO

SELECT
    id_journal,
    couche,
    source,
    objet_cible,
    lignes_lues,
    lignes_chargees,
    lignes_rejetees,
    statut,
    message
FROM etl.journal_chargement
ORDER BY id_journal;
GO