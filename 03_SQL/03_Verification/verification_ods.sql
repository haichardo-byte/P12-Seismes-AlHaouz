USE P12_Seismes_Groupe;
GO

SELECT 'Communes' AS table_ods, COUNT(*) AS nombre FROM ods.commune
UNION ALL
SELECT 'Douars', COUNT(*) FROM ods.douar
UNION ALL
SELECT 'Evaluations', COUNT(*) FROM ods.evaluation_douar
UNION ALL
SELECT 'Centres', COUNT(*) FROM ods.centre_hebergement
UNION ALL
SELECT 'Gestionnaires', COUNT(*) FROM ods.gestionnaire
UNION ALL
SELECT 'Séismes', COUNT(*) FROM ods.seisme
UNION ALL
SELECT 'Localités', COUNT(*) FROM ods.localite
UNION ALL
SELECT 'Population rurale', COUNT(*) FROM ods.population_rurale;
GO

USE P12_Seismes_Groupe;
GO

SELECT COUNT(*) AS nombre_centres_satures
FROM ods.v_centre_saturation
WHERE est_sature = 1;

SELECT id_journal, source, severite, COUNT(*) AS nombre
FROM etl.rejets
WHERE id_journal = 7
GROUP BY id_journal, source, severite;
GO