/* ============================================================================
   02_load_stg.sql
   Projet : Risque sismique et réponse d'urgence
   Base : P12_Seismes_Groupe
   Couche : STG
   Sources : C:\SQLData\
   ============================================================================ */

USE P12_Seismes_Groupe;
GO

/* ============================================================================
   1. CHARGEMENT DES RAPPORTS DE TERRAIN
   10 fichiers CSV - séparateur virgule
   ============================================================================ */

CREATE OR ALTER PROCEDURE stg.usp_charger_rapports_terrain
    @dossier NVARCHAR(260)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE
        @id INT,
        @n INT = 0,
        @i INT = 1,
        @fichier NVARCHAR(260),
        @nom NVARCHAR(260),
        @sql NVARCHAR(MAX),
        @message NVARCHAR(2000);

    DECLARE @fichiers TABLE (
        numero INT IDENTITY(1,1),
        nom NVARCHAR(260)
    );

    INSERT INTO @fichiers (nom)
    VALUES
    (N'rapport_terrain_Adassil.csv'),
    (N'rapport_terrain_Amizmiz.csv'),
    (N'rapport_terrain_Anougal.csv'),
    (N'rapport_terrain_Asni.csv'),
    (N'rapport_terrain_Ighil.csv'),
    (N'rapport_terrain_Imi_NTala.csv'),
    (N'rapport_terrain_Moulay_Brahim.csv'),
    (N'rapport_terrain_Ouirgane.csv'),
    (N'rapport_terrain_Talat_NYaaqoub.csv'),
    (N'rapport_terrain_Tizi_NTest.csv');

    EXEC etl.usp_journal_debut
        'STG', N'rapports_terrain',
        N'stg.rapport_terrain', @id OUTPUT;

    BEGIN TRY
        BEGIN TRANSACTION;

        TRUNCATE TABLE stg.rapport_terrain;

        CREATE TABLE #rapport (
            douar NVARCHAR(200),
            menages NVARCHAR(50),
            maisons_detruites NVARCHAR(50),
            maisons_endommagees NVARCHAR(50),
            etat_route NVARCHAR(100),
            acces NVARCHAR(50),
            besoin_prioritaire NVARCHAR(200),
            date_visite NVARCHAR(50)
        );

        WHILE @i <= 10
        BEGIN
            SELECT @nom = nom
            FROM @fichiers
            WHERE numero = @i;

            SET @fichier = @dossier + @nom;

            TRUNCATE TABLE #rapport;

            SET @sql = N'
                BULK INSERT #rapport
                FROM ''' + REPLACE(@fichier, '''', '''''') + N'''
                WITH (
                    FORMAT = ''CSV'',
                    FIRSTROW = 2,
                    FIELDTERMINATOR = '','',
                    ROWTERMINATOR = ''0x0a'',
                    CODEPAGE = ''65001''
                );';

            EXEC sys.sp_executesql @sql;

            INSERT INTO stg.rapport_terrain (
                fichier_source,
                douar,
                menages,
                maisons_detruites,
                maisons_endommagees,
                etat_route,
                acces,
                besoin_prioritaire,
                date_visite,
                id_journal
            )
            SELECT
                @nom,
                douar,
                menages,
                maisons_detruites,
                maisons_endommagees,
                etat_route,
                acces,
                besoin_prioritaire,
                REPLACE(date_visite, CHAR(13), N''),
                @id
            FROM #rapport;

            SET @n = @n + @@ROWCOUNT;

            SET @i = @i + 1;
        END;

        DROP TABLE #rapport;

        COMMIT TRANSACTION;

        EXEC etl.usp_journal_fin
            @id, @n, @n, 0, 'SUCCES';
    END TRY
    BEGIN CATCH
        SET @message = ERROR_MESSAGE();

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        EXEC etl.usp_journal_fin
            @id, @n, 0, 0, 'ECHEC', @message;

        THROW;
    END CATCH
END;
GO

/* ============================================================================
   2. CHARGEMENT DES CENTRES D'HEBERGEMENT
   Fichier CSV - séparateur point-virgule
   ============================================================================ */

CREATE OR ALTER PROCEDURE stg.usp_charger_centres
    @fichier_csv NVARCHAR(260)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE
        @id INT,
        @n INT = 0,
        @sql NVARCHAR(MAX),
        @message NVARCHAR(2000);

    EXEC etl.usp_journal_debut
        'STG', N'centres_hebergement',
        N'stg.centre_hebergement', @id OUTPUT;

    BEGIN TRY
        BEGIN TRANSACTION;

        TRUNCATE TABLE stg.centre_hebergement;

        CREATE TABLE #centres (
            centre NVARCHAR(200),
            commune NVARCHAR(200),
            capacite NVARCHAR(50),
            personnes_hebergees NVARCHAR(50),
            gestionnaire NVARCHAR(200)
        );

        SET @sql = N'
            BULK INSERT #centres
            FROM ''' + REPLACE(@fichier_csv, '''', '''''') + N'''
            WITH (
                FORMAT = ''CSV'',
                FIRSTROW = 2,
                FIELDTERMINATOR = '';'',
                ROWTERMINATOR = ''0x0a'',
                CODEPAGE = ''65001''
            );';

        EXEC sys.sp_executesql @sql;

        INSERT INTO stg.centre_hebergement (
            fichier_source,
            centre,
            commune,
            capacite,
            personnes_hebergees,
            gestionnaire,
            id_journal
        )
        SELECT
            N'centres_hebergement.csv',
            centre,
            commune,
            capacite,
            personnes_hebergees,
            REPLACE(gestionnaire, CHAR(13), N''),
            @id
        FROM #centres;

        SET @n = @@ROWCOUNT;

        DROP TABLE #centres;

        COMMIT TRANSACTION;

        EXEC etl.usp_journal_fin
            @id, @n, @n, 0, 'SUCCES';
    END TRY
    BEGIN CATCH
        SET @message = ERROR_MESSAGE();

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        EXEC etl.usp_journal_fin
            @id, @n, 0, 0, 'ECHEC', @message;

        THROW;
    END CATCH
END;
GO

/* ============================================================================
   3. CHARGEMENT DES SEISMES USGS
   Fichier GeoJSON
   ============================================================================ */

CREATE OR ALTER PROCEDURE stg.usp_charger_usgs
    @fichier_geojson NVARCHAR(260)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE
        @id INT,
        @n INT = 0,
        @sql NVARCHAR(MAX),
        @json NVARCHAR(MAX),
        @nom NVARCHAR(260),
        @message NVARCHAR(2000);

    SET @nom = RIGHT(
        @fichier_geojson,
        CHARINDEX(N'\', REVERSE(@fichier_geojson) + N'\') - 1
    );

    EXEC etl.usp_journal_debut
        'STG', N'usgs',
        N'stg.usgs_seisme', @id OUTPUT;

    BEGIN TRY
        SET @sql = N'
            SELECT @contenu = BulkColumn
            FROM OPENROWSET(
                BULK ''' + REPLACE(@fichier_geojson, '''', '''''') + N''',
                SINGLE_CLOB
            ) AS f;';

        EXEC sys.sp_executesql
            @sql,
            N'@contenu NVARCHAR(MAX) OUTPUT',
            @contenu = @json OUTPUT;

        IF ISJSON(@json) <> 1
            THROW 50001, N'Le fichier USGS n''est pas un JSON valide.', 1;

        BEGIN TRANSACTION;

        TRUNCATE TABLE stg.usgs_json_brut;
        TRUNCATE TABLE stg.usgs_seisme;

        INSERT INTO stg.usgs_json_brut (
            fichier_source,
            contenu
        )
        VALUES (
            @nom,
            @json
        );

        INSERT INTO stg.usgs_seisme (
            fichier_source,
            usgs_id,
            mag,
            mag_type,
            place,
            time_ms,
            status,
            type,
            longitude,
            latitude,
            profondeur,
            id_journal
        )
        SELECT
            @nom,
            usgs_id,
            mag,
            mag_type,
            place,
            time_ms,
            status,
            type,
            longitude,
            latitude,
            profondeur,
            @id
        FROM OPENJSON(@json, '$.features')
        WITH (
            usgs_id NVARCHAR(50) '$.id',
            mag NVARCHAR(50) '$.properties.mag',
            mag_type NVARCHAR(20) '$.properties.magType',
            place NVARCHAR(300) '$.properties.place',
            time_ms NVARCHAR(50) '$.properties.time',
            status NVARCHAR(30) '$.properties.status',
            type NVARCHAR(30) '$.properties.type',
            longitude NVARCHAR(50) '$.geometry.coordinates[0]',
            latitude NVARCHAR(50) '$.geometry.coordinates[1]',
            profondeur NVARCHAR(50) '$.geometry.coordinates[2]'
        );

        SET @n = @@ROWCOUNT;

        COMMIT TRANSACTION;

        EXEC etl.usp_journal_fin
            @id, @n, @n, 0, 'SUCCES';
    END TRY
    BEGIN CATCH
        SET @message = ERROR_MESSAGE();

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        EXEC etl.usp_journal_fin
            @id, @n, 0, 0, 'ECHEC', @message;

        THROW;
    END CATCH
END;
GO

/* ============================================================================
   4. CHARGEMENT DE GEONAMES
   Fichier MA.txt - séparateur tabulation
   ============================================================================ */

CREATE OR ALTER VIEW stg.v_geonames_bulk
AS
SELECT
    geonameid,
    name,
    asciiname,
    alternatenames,
    latitude,
    longitude,
    feature_class,
    feature_code,
    country_code,
    cc2,
    admin1_code,
    admin2_code,
    admin3_code,
    admin4_code,
    population,
    elevation,
    dem,
    timezone,
    modification_date
FROM stg.geonames;
GO

CREATE OR ALTER PROCEDURE stg.usp_charger_geonames
    @fichier NVARCHAR(260)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE
        @id INT,
        @n INT = 0,
        @sql NVARCHAR(MAX),
        @nom NVARCHAR(260),
        @message NVARCHAR(2000);

    SET @nom = RIGHT(
        @fichier,
        CHARINDEX(N'\', REVERSE(@fichier) + N'\') - 1
    );

    EXEC etl.usp_journal_debut
        'STG', N'geonames',
        N'stg.geonames', @id OUTPUT;

    BEGIN TRY
        BEGIN TRANSACTION;

        TRUNCATE TABLE stg.geonames;

        CREATE TABLE #geo (
            geonameid NVARCHAR(20),
            name NVARCHAR(200),
            asciiname NVARCHAR(200),
            alternatenames NVARCHAR(MAX),
            latitude NVARCHAR(30),
            longitude NVARCHAR(30),
            feature_class NVARCHAR(5),
            feature_code NVARCHAR(10),
            country_code NVARCHAR(5),
            cc2 NVARCHAR(200),
            admin1_code NVARCHAR(20),
            admin2_code NVARCHAR(80),
            admin3_code NVARCHAR(20),
            admin4_code NVARCHAR(20),
            population NVARCHAR(30),
            elevation NVARCHAR(30),
            dem NVARCHAR(30),
            timezone NVARCHAR(40),
            modification_date NVARCHAR(20)
        );

        SET @sql = N'
            BULK INSERT #geo
            FROM ''' + REPLACE(@fichier, '''', '''''') + N'''
            WITH (
                FIELDTERMINATOR = ''0x09'',
                ROWTERMINATOR = ''0x0a'',
                CODEPAGE = ''65001''
            );';

        EXEC sys.sp_executesql @sql;

        INSERT INTO stg.geonames (
            geonameid,
            name,
            asciiname,
            alternatenames,
            latitude,
            longitude,
            feature_class,
            feature_code,
            country_code,
            cc2,
            admin1_code,
            admin2_code,
            admin3_code,
            admin4_code,
            population,
            elevation,
            dem,
            timezone,
            modification_date,
            fichier_source,
            id_journal
        )
        SELECT
            geonameid,
            name,
            asciiname,
            alternatenames,
            latitude,
            longitude,
            feature_class,
            feature_code,
            country_code,
            cc2,
            admin1_code,
            admin2_code,
            admin3_code,
            admin4_code,
            population,
            elevation,
            dem,
            timezone,
            REPLACE(modification_date, CHAR(13), N''),
            @nom,
            @id
        FROM #geo;

        SET @n = @@ROWCOUNT;

        DROP TABLE #geo;

        COMMIT TRANSACTION;

        EXEC etl.usp_journal_fin
            @id, @n, @n, 0, 'SUCCES';
    END TRY
    BEGIN CATCH
        SET @message = ERROR_MESSAGE();

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        EXEC etl.usp_journal_fin
            @id, @n, 0, 0, 'ECHEC', @message;

        THROW;
    END CATCH
END;
GO

/* ============================================================================
   5. CHARGEMENT WORLD BANK
   Fichier JSON
   ============================================================================ */

CREATE OR ALTER PROCEDURE stg.usp_charger_worldbank
    @fichier_json NVARCHAR(260)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE
        @id INT,
        @n INT = 0,
        @sql NVARCHAR(MAX),
        @json NVARCHAR(MAX),
        @nom NVARCHAR(260),
        @message NVARCHAR(2000);

    SET @nom = RIGHT(
        @fichier_json,
        CHARINDEX(N'\', REVERSE(@fichier_json) + N'\') - 1
    );

    EXEC etl.usp_journal_debut
        'STG', N'worldbank',
        N'stg.worldbank_population_rurale', @id OUTPUT;

    BEGIN TRY
        SET @sql = N'
            SELECT @contenu = BulkColumn
            FROM OPENROWSET(
                BULK ''' + REPLACE(@fichier_json, '''', '''''') + N''',
                SINGLE_CLOB
            ) AS f;';

        EXEC sys.sp_executesql
            @sql,
            N'@contenu NVARCHAR(MAX) OUTPUT',
            @contenu = @json OUTPUT;

        IF ISJSON(@json) <> 1
            THROW 50002, N'Le fichier World Bank n''est pas un JSON valide.', 1;

        BEGIN TRANSACTION;

        TRUNCATE TABLE stg.worldbank_json_brut;
        TRUNCATE TABLE stg.worldbank_population_rurale;

        INSERT INTO stg.worldbank_json_brut (
            fichier_source,
            contenu
        )
        VALUES (
            @nom,
            @json
        );

        INSERT INTO stg.worldbank_population_rurale (
            fichier_source,
            indicateur_id,
            pays_iso3,
            pays,
            annee,
            valeur,
            id_journal
        )
        SELECT
            @nom,
            indicateur_id,
            pays_iso3,
            pays,
            annee,
            valeur,
            @id
        FROM OPENJSON(@json, '$[1]')
        WITH (
            indicateur_id NVARCHAR(30) '$.indicator.id',
            pays_iso3 NVARCHAR(10) '$.countryiso3code',
            pays NVARCHAR(100) '$.country.value',
            annee NVARCHAR(10) '$.date',
            valeur NVARCHAR(50) '$.value'
        );

        SET @n = @@ROWCOUNT;

        COMMIT TRANSACTION;

        EXEC etl.usp_journal_fin
            @id, @n, @n, 0, 'SUCCES';
    END TRY
    BEGIN CATCH
        SET @message = ERROR_MESSAGE();

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        EXEC etl.usp_journal_fin
            @id, @n, 0, 0, 'ECHEC', @message;

        THROW;
    END CATCH
END;
GO

/* ============================================================================
   6. PROCEDURE DE CHARGEMENT COMPLET
   Tous les fichiers sont directement dans C:\SQLData\
   ============================================================================ */

CREATE OR ALTER PROCEDURE stg.usp_charger_tout
    @racine NVARCHAR(260)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE
        @centres NVARCHAR(260),
        @usgs NVARCHAR(260),
        @geonames NVARCHAR(260),
        @worldbank NVARCHAR(260);

    SET @centres = @racine + N'centres_hebergement.csv';
    SET @usgs = @racine + N'seismes_usgs_2000_2026.geojson';
    SET @geonames = @racine + N'MA.txt';
    SET @worldbank = @racine + N'population_rurale_maroc.json';

    EXEC stg.usp_charger_rapports_terrain @racine;

    EXEC stg.usp_charger_centres @centres;

    EXEC stg.usp_charger_usgs @usgs;

    EXEC stg.usp_charger_geonames @geonames;

    EXEC stg.usp_charger_worldbank @worldbank;
END;
GO

/* ============================================================================
   7. VERIFICATION DES OBJETS STG
   ============================================================================ */

SELECT
    name,
    type_desc
FROM sys.objects
WHERE schema_id = SCHEMA_ID('stg')
  AND type IN ('P', 'V')
ORDER BY name;
GO