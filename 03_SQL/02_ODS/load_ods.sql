
/* ============================================================================
   04_load_ods.sql - ETL STG -> ODS
   Projet P12 - Risque sismique et réponse d'urgence
   Base : P12_Seismes_Groupe

   Pour chaque source :
   1. Conversion défensive des types.
   2. Contrôles qualité.
   3. Enregistrement des lignes invalides dans etl.rejets.
   4. Chargement des lignes valides dans ODS.
   5. Journalisation du chargement.

   Chaque procédure permet un rechargement complet.
   ============================================================================ */

USE P12_Seismes_Groupe;
GO

/* ============================================================================
   4.1 RAPPORTS DE TERRAIN -> ods.douar + ods.evaluation_douar
   ============================================================================ */

CREATE OR ALTER PROCEDURE ods.usp_charger_evaluations
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @id INT, @lues INT, @rej INT, @ch INT;

    EXEC etl.usp_journal_debut
        'ODS', N'rapports_terrain',
        N'ods.evaluation_douar', @id OUTPUT;

    BEGIN TRY
        BEGIN TRAN;

        SELECT
            s.stg_id,
            c.id_commune,
            nom_douar = NULLIF(LTRIM(RTRIM(s.douar)), N''),
            menages = TRY_CAST(LTRIM(RTRIM(s.menages)) AS INT),
            detruites = TRY_CAST(LTRIM(RTRIM(s.maisons_detruites)) AS INT),
            endommagees = TRY_CAST(LTRIM(RTRIM(s.maisons_endommagees)) AS INT),

            date_visite = CASE
                WHEN d.v LIKE N'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
                    THEN TRY_CONVERT(DATE, d.v, 23)
                WHEN d.v LIKE N'[0-9][0-9]/[0-9][0-9]/[0-9][0-9][0-9][0-9]'
                    THEN TRY_CONVERT(DATE, d.v, 103)
            END,

            acces = LOWER(LTRIM(RTRIM(s.acces))),
            r.id_etat_route,
            b.id_categorie_besoin,
            motif = CAST(NULL AS NVARCHAR(400))

        INTO #net
        FROM stg.rapport_terrain s

        CROSS APPLY (
            SELECT nom_fichier =
                RIGHT(s.fichier_source,
                    CHARINDEX('\', REVERSE(s.fichier_source) + '\') - 1)
        ) f

        CROSS APPLY (
            SELECT cle = LOWER(
                REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
                    f.nom_fichier,
                    N'rapport_terrain_', N''),
                    N'.csv', N''),
                    N'_', N''),
                    N' ', N''),
                    N'''', N'')
            )
        ) k

        CROSS APPLY (
            SELECT v = LTRIM(RTRIM(s.date_visite))
        ) d

        LEFT JOIN ods.commune c
            ON c.cle_rapprochement = k.cle

        LEFT JOIN ods.etat_route_alias r
            ON r.alias = LTRIM(RTRIM(s.etat_route))
               COLLATE Latin1_General_100_CI_AI

        LEFT JOIN ods.besoin_alias b
            ON b.alias = LTRIM(RTRIM(s.besoin_prioritaire))
               COLLATE Latin1_General_100_CI_AI;


        UPDATE #net
        SET motif = CASE
            WHEN id_commune IS NULL
                THEN N'Commune inconnue : nom de fichier non rapproché du référentiel'
            WHEN nom_douar IS NULL
                THEN N'Nom de douar manquant'
            WHEN menages IS NULL OR detruites IS NULL OR endommagees IS NULL
                THEN N'Valeur numérique manquante ou non numérique'
            WHEN menages < 0 OR detruites < 0 OR endommagees < 0
                THEN N'Valeur négative'
            WHEN detruites + endommagees > menages
                THEN N'Maisons détruites + endommagées supérieures au nombre de ménages'
            WHEN date_visite IS NULL
                THEN N'Date de visite invalide ou format inconnu'
            WHEN date_visite < '20230908'
                THEN N'Date de visite antérieure au séisme'
            WHEN id_etat_route IS NULL
                THEN N'État de route non référencé (ajouter un alias)'
            WHEN id_categorie_besoin IS NULL
                THEN N'Besoin prioritaire non référencé (ajouter un alias)'
            WHEN acces IS NULL OR acces NOT IN (N'oui', N'non', N'partiel')
                THEN N'Valeur d''accès hors domaine'
        END;


        ;WITH dup AS
        (
            SELECT
                motif,
                rn = ROW_NUMBER() OVER (
                    PARTITION BY id_commune, nom_douar, date_visite
                    ORDER BY stg_id
                )
            FROM #net
            WHERE motif IS NULL
        )
        UPDATE dup
        SET motif = N'Doublon (même douar, même commune, même date de visite)'
        WHERE rn > 1;


        SELECT
            @lues = COUNT(*),
            @rej = COUNT(motif)
        FROM #net;


        INSERT etl.rejets
            (id_journal, severite, source, cle_ligne, motif, contenu)
        SELECT
            @id,
            'REJET',
            N'rapports_terrain',
            CAST(n.stg_id AS NVARCHAR(20)),
            n.motif,
            (
                SELECT s.*
                FROM stg.rapport_terrain s
                WHERE s.stg_id = n.stg_id
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
            )
        FROM #net n
        WHERE n.motif IS NOT NULL;


        DELETE FROM ods.evaluation_douar;
        DELETE FROM ods.douar;


        INSERT ods.douar (id_commune, nom_douar)
        SELECT DISTINCT
            id_commune,
            nom_douar
        FROM #net
        WHERE motif IS NULL;


        INSERT ods.evaluation_douar
            (id_douar, date_visite, menages, maisons_detruites,
             maisons_endommagees, id_etat_route, acces,
             id_categorie_besoin, stg_id)
        SELECT
            d.id_douar,
            n.date_visite,
            n.menages,
            n.detruites,
            n.endommagees,
            n.id_etat_route,
            n.acces,
            n.id_categorie_besoin,
            n.stg_id
        FROM #net n
        JOIN ods.douar d
            ON d.id_commune = n.id_commune
            AND d.nom_douar = n.nom_douar
        WHERE n.motif IS NULL;

        SET @ch = @@ROWCOUNT;


        IF @lues <> @ch + @rej
            THROW 50010, N'Incohérence : lues <> chargées + rejetées', 1;

        COMMIT;

        EXEC etl.usp_journal_fin
            @id, @lues, @ch, @rej, 'SUCCES';

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK;

        DECLARE @msg NVARCHAR(2000) = ERROR_MESSAGE();

        EXEC etl.usp_journal_fin
            @id, NULL, 0, 0, 'ECHEC', @msg;

        THROW;
    END CATCH
END;
GO


/* ============================================================================
   4.2 CENTRES D'HÉBERGEMENT -> ods.gestionnaire + ods.centre_hebergement
   ============================================================================ */

CREATE OR ALTER PROCEDURE ods.usp_charger_centres
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @id INT, @lues INT, @rej INT, @ch INT;

    EXEC etl.usp_journal_debut
        'ODS', N'centres_hebergement',
        N'ods.centre_hebergement', @id OUTPUT;

    BEGIN TRY
        BEGIN TRAN;

        SELECT
            s.stg_id,
            nom_centre = NULLIF(LTRIM(RTRIM(s.centre)), N''),
            c.id_commune,
            capacite = TRY_CAST(LTRIM(RTRIM(s.capacite)) AS INT),
            hebergees = TRY_CAST(LTRIM(RTRIM(s.personnes_hebergees)) AS INT),
            gestionnaire = NULLIF(LTRIM(RTRIM(s.gestionnaire)), N''),
            motif = CAST(NULL AS NVARCHAR(400))

        INTO #net
        FROM stg.centre_hebergement s

        CROSS APPLY (
            SELECT cle = LOWER(
                REPLACE(REPLACE(REPLACE(
                    s.commune, N' ', N''), N'''', N''), N'_', N'')
            )
        ) k

        LEFT JOIN ods.commune c
            ON c.cle_rapprochement = k.cle;


        UPDATE #net
        SET motif = CASE
            WHEN nom_centre IS NULL
                THEN N'Nom de centre manquant'
            WHEN id_commune IS NULL
                THEN N'Commune inconnue du référentiel'
            WHEN capacite IS NULL OR capacite <= 0
                THEN N'Capacité manquante, non numérique ou nulle'
            WHEN hebergees IS NULL OR hebergees < 0
                THEN N'Personnes hébergées manquantes, non numériques ou négatives'
            WHEN gestionnaire IS NULL
                THEN N'Gestionnaire manquant'
        END;


        ;WITH dup AS
        (
            SELECT
                motif,
                rn = ROW_NUMBER() OVER (
                    PARTITION BY nom_centre
                    ORDER BY stg_id
                )
            FROM #net
            WHERE motif IS NULL
        )
        UPDATE dup
        SET motif = N'Doublon (même nom de centre)'
        WHERE rn > 1;


        SELECT
            @lues = COUNT(*),
            @rej = COUNT(motif)
        FROM #net;


        INSERT etl.rejets
            (id_journal, severite, source, cle_ligne, motif, contenu)
        SELECT
            @id,
            'REJET',
            N'centres_hebergement',
            CAST(n.stg_id AS NVARCHAR(20)),
            n.motif,
            (
                SELECT s.*
                FROM stg.centre_hebergement s
                WHERE s.stg_id = n.stg_id
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
            )
        FROM #net n
        WHERE n.motif IS NOT NULL;


        INSERT etl.rejets
            (id_journal, severite, source, cle_ligne, motif, contenu)
        SELECT
            @id,
            'AVERTISSEMENT',
            N'centres_hebergement',
            CAST(n.stg_id AS NVARCHAR(20)),
            CONCAT(
                N'Centre saturé : ', n.hebergees,
                N' hébergés pour une capacité de ', n.capacite,
                N' (chargé avec signalement)'
            ),
            (
                SELECT s.*
                FROM stg.centre_hebergement s
                WHERE s.stg_id = n.stg_id
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
            )
        FROM #net n
        WHERE n.motif IS NULL
          AND n.hebergees > n.capacite;


        DELETE FROM ods.centre_hebergement;


        INSERT ods.gestionnaire (nom_gestionnaire)
        SELECT DISTINCT n.gestionnaire
        FROM #net n
        WHERE n.motif IS NULL
          AND NOT EXISTS
          (
              SELECT 1
              FROM ods.gestionnaire g
              WHERE g.nom_gestionnaire = n.gestionnaire
          );


        INSERT ods.centre_hebergement
            (nom_centre, id_commune, id_gestionnaire,
             capacite, personnes_hebergees, stg_id)
        SELECT
            n.nom_centre,
            n.id_commune,
            g.id_gestionnaire,
            n.capacite,
            n.hebergees,
            n.stg_id
        FROM #net n
        JOIN ods.gestionnaire g
            ON g.nom_gestionnaire = n.gestionnaire
        WHERE n.motif IS NULL;

        SET @ch = @@ROWCOUNT;


        IF @lues <> @ch + @rej
            THROW 50011, N'Incohérence : lues <> chargées + rejetées', 1;

        COMMIT;

        EXEC etl.usp_journal_fin
            @id, @lues, @ch, @rej, 'SUCCES';

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK;

        DECLARE @msg NVARCHAR(2000) = ERROR_MESSAGE();

        EXEC etl.usp_journal_fin
            @id, NULL, 0, 0, 'ECHEC', @msg;

        THROW;
    END CATCH
END;
GO


/* ============================================================================
   4.3 SÉISMES USGS -> ods.seisme
   ============================================================================ */

CREATE OR ALTER PROCEDURE ods.usp_charger_seismes
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @id INT, @lues INT, @rej INT, @ch INT;

    EXEC etl.usp_journal_debut
        'ODS', N'usgs', N'ods.seisme', @id OUTPUT;

    BEGIN TRY
        BEGIN TRAN;

        SELECT
            s.stg_id,
            usgs_id = NULLIF(LTRIM(RTRIM(s.usgs_id)), N''),
            mag = TRY_CAST(s.mag AS DECIMAL(4,2)),
            s.mag_type,
            s.place,
            s.status,
            evt_type = s.[type],
            prof = TRY_CAST(s.profondeur AS DECIMAL(7,2)),
            lat = TRY_CAST(s.latitude AS DECIMAL(9,6)),
            lon = TRY_CAST(s.longitude AS DECIMAL(9,6)),
            t.ms,

            date_utc = CASE
                WHEN t.ms BETWEEN -2147483647000 AND 2147483647000
                THEN DATEADD(
                    SECOND,
                    CAST(t.ms / 1000 AS INT),
                    CAST('19700101' AS DATETIME2(0))
                )
            END,

            motif = CAST(NULL AS NVARCHAR(400))

        INTO #net
        FROM stg.usgs_seisme s

        CROSS APPLY (
            SELECT ms = TRY_CAST(s.time_ms AS BIGINT)
        ) t;


        UPDATE #net
        SET motif = CASE
            WHEN usgs_id IS NULL
                THEN N'Identifiant USGS manquant'
            WHEN evt_type IS NULL OR evt_type <> N'earthquake'
                THEN N'Type d''événement différent de earthquake'
            WHEN mag IS NULL
                THEN N'Magnitude manquante ou non numérique'
            WHEN mag NOT BETWEEN 0 AND 10
                THEN N'Magnitude hors domaine'
            WHEN date_utc IS NULL
                THEN N'Date invalide (epoch millisecondes)'
            WHEN lat IS NULL OR lon IS NULL
                THEN N'Coordonnées manquantes ou non numériques'
            WHEN lat NOT BETWEEN -90 AND 90
              OR lon NOT BETWEEN -180 AND 180
                THEN N'Coordonnées hors limites'
            WHEN prof < 0
                THEN N'Profondeur négative'
        END;


        ;WITH dup AS
        (
            SELECT
                motif,
                rn = ROW_NUMBER() OVER (
                    PARTITION BY usgs_id
                    ORDER BY stg_id
                )
            FROM #net
            WHERE motif IS NULL
        )
        UPDATE dup
        SET motif = N'Doublon (même identifiant USGS)'
        WHERE rn > 1;


        SELECT
            @lues = COUNT(*),
            @rej = COUNT(motif)
        FROM #net;


        INSERT etl.rejets
            (id_journal, severite, source, cle_ligne, motif, contenu)
        SELECT
            @id,
            'REJET',
            N'usgs',
            COALESCE(n.usgs_id, CAST(n.stg_id AS NVARCHAR(20))),
            n.motif,
            (
                SELECT s.*
                FROM stg.usgs_seisme s
                WHERE s.stg_id = n.stg_id
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
            )
        FROM #net n
        WHERE n.motif IS NOT NULL;


        DELETE FROM ods.seisme;


        INSERT ods.seisme
            (usgs_id, date_heure_utc, magnitude, type_magnitude,
             profondeur_km, lieu, statut, latitude, longitude, epicentre)
        SELECT
            usgs_id,
            date_utc,
            mag,
            mag_type,
            prof,
            place,
            status,
            lat,
            lon,
            geography::Point(lat, lon, 4326)
        FROM #net
        WHERE motif IS NULL;

        SET @ch = @@ROWCOUNT;


        IF @lues <> @ch + @rej
            THROW 50012, N'Incohérence : lues <> chargées + rejetées', 1;

        COMMIT;

        EXEC etl.usp_journal_fin
            @id, @lues, @ch, @rej, 'SUCCES';

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK;

        DECLARE @msg NVARCHAR(2000) = ERROR_MESSAGE();

        EXEC etl.usp_journal_fin
            @id, NULL, 0, 0, 'ECHEC', @msg;

        THROW;
    END CATCH
END;
GO


/* ============================================================================
   4.4 GEONAMES -> ods.localite
   Lieux habités uniquement : feature_class = 'P'
   ============================================================================ */

CREATE OR ALTER PROCEDURE ods.usp_charger_localites
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE
        @id INT,
        @lues INT,
        @rej INT,
        @ch INT,
        @ignorees INT,
        @msg NVARCHAR(2000);

    EXEC etl.usp_journal_debut
        'ODS', N'geonames', N'ods.localite', @id OUTPUT;

    BEGIN TRY
        BEGIN TRAN;

        SELECT @ignorees = COUNT(*)
        FROM stg.geonames
        WHERE ISNULL(feature_class, N'') <> N'P';


        SELECT
            s.stg_id,
            gid = TRY_CAST(s.geonameid AS INT),
            nom = NULLIF(LTRIM(RTRIM(s.name)), N''),
            s.asciiname,
            s.feature_code,
            s.admin1_code,
            s.admin2_code,

            pop_txt = NULLIF(LTRIM(RTRIM(s.population)), N''),
            pop = TRY_CAST(
                NULLIF(LTRIM(RTRIM(s.population)), N'') AS INT
            ),

            lat = TRY_CAST(s.latitude AS DECIMAL(9,6)),
            lon = TRY_CAST(s.longitude AS DECIMAL(9,6)),
            date_modif = TRY_CONVERT(DATE, s.modification_date, 23),

            motif = CAST(NULL AS NVARCHAR(400))

        INTO #net
        FROM stg.geonames s
        WHERE s.feature_class = N'P';


        UPDATE #net
        SET motif = CASE
            WHEN gid IS NULL
                THEN N'geonameid manquant ou non numérique'
            WHEN nom IS NULL
                THEN N'Nom de localité manquant'
            WHEN lat IS NULL OR lon IS NULL
                THEN N'Coordonnées manquantes ou non numériques'
            WHEN lat NOT BETWEEN -90 AND 90
              OR lon NOT BETWEEN -180 AND 180
                THEN N'Coordonnées hors limites'
            WHEN pop_txt IS NOT NULL AND pop IS NULL
                THEN N'Population non numérique'
            WHEN pop < 0
                THEN N'Population négative'
        END;


        ;WITH dup AS
        (
            SELECT
                motif,
                rn = ROW_NUMBER() OVER (
                    PARTITION BY gid
                    ORDER BY stg_id
                )
            FROM #net
            WHERE motif IS NULL
        )
        UPDATE dup
        SET motif = N'Doublon (même geonameid)'
        WHERE rn > 1;


        SELECT
            @lues = COUNT(*),
            @rej = COUNT(motif)
        FROM #net;


        INSERT etl.rejets
            (id_journal, severite, source, cle_ligne, motif, contenu)
        SELECT
            @id,
            'REJET',
            N'geonames',
            CAST(n.stg_id AS NVARCHAR(20)),
            n.motif,
            (
                SELECT s.*
                FROM stg.geonames s
                WHERE s.stg_id = n.stg_id
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
            )
        FROM #net n
        WHERE n.motif IS NOT NULL;


        DELETE FROM ods.localite;


        INSERT ods.localite
            (id_localite, nom, nom_ascii, code_feature,
             admin1_code, admin2_code, population,
             latitude, longitude, date_modification, position)
        SELECT
            gid,
            nom,
            asciiname,
            feature_code,
            admin1_code,
            admin2_code,
            NULLIF(pop, 0),
            lat,
            lon,
            date_modif,
            geography::Point(lat, lon, 4326)
        FROM #net
        WHERE motif IS NULL;

        SET @ch = @@ROWCOUNT;


        IF @lues <> @ch + @rej
            THROW 50013, N'Incohérence : lues <> chargées + rejetées', 1;

        COMMIT;

        SET @msg = CONCAT(
            @ignorees,
            N' lignes hors périmètre ignorées (feature_class <> P)'
        );

        EXEC etl.usp_journal_fin
            @id, @lues, @ch, @rej, 'SUCCES', @msg;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK;

        SET @msg = ERROR_MESSAGE();

        EXEC etl.usp_journal_fin
            @id, NULL, 0, 0, 'ECHEC', @msg;

        THROW;
    END CATCH
END;
GO


/* ============================================================================
   4.5 BANQUE MONDIALE -> ods.population_rurale
   ============================================================================ */

CREATE OR ALTER PROCEDURE ods.usp_charger_population_rurale
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @id INT, @lues INT, @rej INT, @ch INT;

    EXEC etl.usp_journal_debut
        'ODS', N'worldbank',
        N'ods.population_rurale', @id OUTPUT;

    BEGIN TRY
        BEGIN TRAN;

        SELECT
            s.stg_id,
            annee = TRY_CAST(s.annee AS SMALLINT),
            valeur = TRY_CAST(
                TRY_CAST(s.valeur AS DECIMAL(18,0)) AS BIGINT
            ),
            s.indicateur_id,
            s.pays_iso3,
            motif = CAST(NULL AS NVARCHAR(400))

        INTO #net
        FROM stg.worldbank_population_rurale s;


        UPDATE #net
        SET motif = CASE
            WHEN annee IS NULL
                THEN N'Année manquante ou non numérique'
            WHEN valeur IS NULL
                THEN N'Valeur manquante ou non numérique'
            WHEN valeur < 0
                THEN N'Valeur négative'
            WHEN indicateur_id IS NULL OR LEN(pays_iso3) <> 3
                THEN N'Indicateur ou code pays invalide'
        END;


        ;WITH dup AS
        (
            SELECT
                motif,
                rn = ROW_NUMBER() OVER (
                    PARTITION BY annee
                    ORDER BY stg_id
                )
            FROM #net
            WHERE motif IS NULL
        )
        UPDATE dup
        SET motif = N'Doublon (même année)'
        WHERE rn > 1;


        SELECT
            @lues = COUNT(*),
            @rej = COUNT(motif)
        FROM #net;


        INSERT etl.rejets
            (id_journal, severite, source, cle_ligne, motif, contenu)
        SELECT
            @id,
            'REJET',
            N'worldbank',
            CAST(n.stg_id AS NVARCHAR(20)),
            n.motif,
            (
                SELECT s.*
                FROM stg.worldbank_population_rurale s
                WHERE s.stg_id = n.stg_id
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
            )
        FROM #net n
        WHERE n.motif IS NOT NULL;


        DELETE FROM ods.population_rurale;


        INSERT ods.population_rurale
            (annee, population_rurale, code_indicateur, pays_iso3)
        SELECT
            annee,
            valeur,
            indicateur_id,
            pays_iso3
        FROM #net
        WHERE motif IS NULL;

        SET @ch = @@ROWCOUNT;


        IF @lues <> @ch + @rej
            THROW 50014, N'Incohérence : lues <> chargées + rejetées', 1;

        COMMIT;

        EXEC etl.usp_journal_fin
            @id, @lues, @ch, @rej, 'SUCCES';

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK;

        DECLARE @msg NVARCHAR(2000) = ERROR_MESSAGE();

        EXEC etl.usp_journal_fin
            @id, NULL, 0, 0, 'ECHEC', @msg;

        THROW;
    END CATCH
END;
GO


/* ============================================================================
   4.6 PROCÉDURE GLOBALE
   ============================================================================ */

CREATE OR ALTER PROCEDURE ods.usp_charger_tout
AS
BEGIN
    SET NOCOUNT ON;

    EXEC ods.usp_charger_evaluations;
    EXEC ods.usp_charger_centres;
    EXEC ods.usp_charger_seismes;
    EXEC ods.usp_charger_localites;
    EXEC ods.usp_charger_population_rurale;
END;
GO


/* ============================================================================
   FIN DU SCRIPT
   Les procédures sont créées.
   Le chargement des données sera lancé séparément.
   ============================================================================ */

USE P12_Seismes_Groupe;
GO

SELECT
    id_journal,
    source,
    objet_cible,
    lignes_lues,
    lignes_chargees,
    lignes_rejetees,
    statut,
    message
FROM etl.journal_chargement
WHERE couche = 'ODS'
ORDER BY id_journal DESC;
GO