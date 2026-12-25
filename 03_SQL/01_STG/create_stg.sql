/* ============================================================================
   01_create_stg.sql  -  Base, schémas, objets techniques ETL, tables de staging
   Projet P12 - Risque sismique et réponse d'urgence
   Principe du staging : copie FIDÈLE des sources. Toutes les colonnes sont en
   texte (NVARCHAR), aucune conversion, aucun rejet, aucune règle métier.
   ============================================================================ */
IF DB_ID(N'P12_Seismes_Groupe') IS NULL CREATE DATABASE P12_Seismes_Groupe;
GO
USE P12_Seismes_Groupe;
GO

/* ---- Schémas : stg (brut), ods (nettoyé 3NF), dw (étoile), etl (technique) ---- */
IF SCHEMA_ID(N'stg') IS NULL EXEC(N'CREATE SCHEMA stg');
IF SCHEMA_ID(N'ods') IS NULL EXEC(N'CREATE SCHEMA ods');
IF SCHEMA_ID(N'dw')  IS NULL EXEC(N'CREATE SCHEMA dw');
IF SCHEMA_ID(N'etl') IS NULL EXEC(N'CREATE SCHEMA etl');
GO

/* ============================================================================
   Objets techniques : journal de chargement + table de rejets
   ============================================================================ */
IF OBJECT_ID(N'etl.journal_chargement') IS NULL
CREATE TABLE etl.journal_chargement (
    id_journal       INT IDENTITY(1,1) CONSTRAINT PK_journal_chargement PRIMARY KEY,
    couche           VARCHAR(10)   NOT NULL,            -- 'STG' / 'ODS' / 'DW'
    source           NVARCHAR(100) NOT NULL,            -- ex. 'rapports_terrain'
    objet_cible      NVARCHAR(128) NOT NULL,            -- ex. 'stg.rapport_terrain'
    date_debut       DATETIME2(0)  NOT NULL CONSTRAINT DF_journal_debut DEFAULT SYSDATETIME(),
    date_fin         DATETIME2(0)  NULL,
    lignes_lues      INT           NULL,
    lignes_chargees  INT           NULL,
    lignes_rejetees  INT           NULL,
    statut           VARCHAR(12)   NOT NULL CONSTRAINT DF_journal_statut DEFAULT 'EN_COURS',
    message          NVARCHAR(2000) NULL,
    CONSTRAINT CK_journal_statut CHECK (statut IN ('EN_COURS','SUCCES','ECHEC'))
);
GO
IF OBJECT_ID(N'etl.rejets') IS NULL
CREATE TABLE etl.rejets (
    id_rejet     INT IDENTITY(1,1) CONSTRAINT PK_rejets PRIMARY KEY,
    id_journal   INT           NOT NULL CONSTRAINT FK_rejets_journal REFERENCES etl.journal_chargement(id_journal),
    severite     VARCHAR(13)   NOT NULL CONSTRAINT DF_rejets_sev DEFAULT 'REJET',
    source       NVARCHAR(100) NOT NULL,
    cle_ligne    NVARCHAR(200) NULL,                    -- identifiant de la ligne source (stg_id, usgs_id...)
    motif        NVARCHAR(400) NOT NULL,
    contenu      NVARCHAR(MAX) NULL,                    -- ligne source sérialisée en JSON
    date_rejet   DATETIME2(0)  NOT NULL CONSTRAINT DF_rejets_date DEFAULT SYSDATETIME(),
    CONSTRAINT CK_rejets_sev CHECK (severite IN ('REJET','AVERTISSEMENT'))
);
GO

CREATE OR ALTER PROCEDURE etl.usp_journal_debut
    @couche VARCHAR(10), @source NVARCHAR(100), @objet_cible NVARCHAR(128), @id_journal INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT etl.journal_chargement(couche, source, objet_cible) VALUES (@couche, @source, @objet_cible);
    SET @id_journal = SCOPE_IDENTITY();
END;
GO
CREATE OR ALTER PROCEDURE etl.usp_journal_fin
    @id_journal INT, @lues INT = NULL, @chargees INT = NULL, @rejetees INT = NULL,
    @statut VARCHAR(12), @message NVARCHAR(2000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE etl.journal_chargement
       SET date_fin = SYSDATETIME(), lignes_lues = @lues, lignes_chargees = @chargees,
           lignes_rejetees = @rejetees, statut = @statut, message = @message
     WHERE id_journal = @id_journal;
END;
GO

/* ============================================================================
   Tables de staging  (une table par source, colonnes = celles de la source)
   Colonnes techniques ajoutées : stg_id, fichier_source, date_chargement
   ============================================================================ */

/* ---- 1. Rapports de terrain (10 CSV empilés ; la commune est dans fichier_source) ---- */
IF OBJECT_ID(N'stg.rapport_terrain') IS NULL
CREATE TABLE stg.rapport_terrain (
    stg_id               INT IDENTITY(1,1) CONSTRAINT PK_stg_rapport_terrain PRIMARY KEY,
    fichier_source       NVARCHAR(260) NOT NULL,        -- ex. rapport_terrain_Imi_NTala.csv
    douar                NVARCHAR(200) NULL,
    menages              NVARCHAR(50)  NULL,
    maisons_detruites    NVARCHAR(50)  NULL,
    maisons_endommagees  NVARCHAR(50)  NULL,
    etat_route           NVARCHAR(100) NULL,
    acces                NVARCHAR(50)  NULL,
    besoin_prioritaire   NVARCHAR(200) NULL,
    date_visite          NVARCHAR(50)  NULL,            -- 2 formats mélangés (ISO et jj/mm/aaaa)
    date_chargement      DATETIME2(0)  NOT NULL CONSTRAINT DF_stg_rt_date DEFAULT SYSDATETIME(),
    id_journal           INT NULL
);

/* ---- 2. Centres d'hébergement (Excel) ---- */
IF OBJECT_ID(N'stg.centre_hebergement') IS NULL
CREATE TABLE stg.centre_hebergement (
    stg_id               INT IDENTITY(1,1) CONSTRAINT PK_stg_centre PRIMARY KEY,
    fichier_source       NVARCHAR(260) NOT NULL,
    centre               NVARCHAR(200) NULL,
    commune              NVARCHAR(200) NULL,
    capacite             NVARCHAR(50)  NULL,
    personnes_hebergees  NVARCHAR(50)  NULL,
    gestionnaire         NVARCHAR(200) NULL,
    date_chargement      DATETIME2(0)  NOT NULL CONSTRAINT DF_stg_centre_date DEFAULT SYSDATETIME(),
    id_journal           INT NULL
);

/* ---- 3. USGS : réponse GeoJSON conservée telle quelle + éclatement OPENJSON ---- */
IF OBJECT_ID(N'stg.usgs_json_brut') IS NULL
CREATE TABLE stg.usgs_json_brut (
    stg_id           INT IDENTITY(1,1) CONSTRAINT PK_stg_usgs_json PRIMARY KEY,
    fichier_source   NVARCHAR(260) NOT NULL,
    contenu          NVARCHAR(MAX) NOT NULL,
    date_chargement  DATETIME2(0)  NOT NULL CONSTRAINT DF_stg_usgsj_date DEFAULT SYSDATETIME()
);
IF OBJECT_ID(N'stg.usgs_seisme') IS NULL
CREATE TABLE stg.usgs_seisme (
    stg_id           INT IDENTITY(1,1) CONSTRAINT PK_stg_usgs PRIMARY KEY,
    fichier_source   NVARCHAR(260) NOT NULL,
    usgs_id          NVARCHAR(50)  NULL,
    mag              NVARCHAR(50)  NULL,
    mag_type         NVARCHAR(20)  NULL,
    place            NVARCHAR(300) NULL,
    time_ms          NVARCHAR(50)  NULL,                -- epoch en millisecondes
    status           NVARCHAR(30)  NULL,
    type             NVARCHAR(30)  NULL,
    longitude        NVARCHAR(50)  NULL,
    latitude         NVARCHAR(50)  NULL,
    profondeur       NVARCHAR(50)  NULL,
    date_chargement  DATETIME2(0)  NOT NULL CONSTRAINT DF_stg_usgs_date DEFAULT SYSDATETIME(),
    id_journal       INT NULL
);

/* ---- 4. GeoNames MA.txt : 19 colonnes tabulées, ordre du readme GeoNames ---- */
IF OBJECT_ID(N'stg.geonames') IS NULL
CREATE TABLE stg.geonames (
    stg_id             INT IDENTITY(1,1) CONSTRAINT PK_stg_geonames PRIMARY KEY,
    geonameid          NVARCHAR(20)  NULL,
    name               NVARCHAR(200) NULL,
    asciiname          NVARCHAR(200) NULL,
    alternatenames     NVARCHAR(MAX) NULL,
    latitude           NVARCHAR(30)  NULL,
    longitude          NVARCHAR(30)  NULL,
    feature_class      NVARCHAR(5)   NULL,
    feature_code       NVARCHAR(10)  NULL,
    country_code       NVARCHAR(5)   NULL,
    cc2                NVARCHAR(200) NULL,
    admin1_code        NVARCHAR(20)  NULL,
    admin2_code        NVARCHAR(80)  NULL,
    admin3_code        NVARCHAR(20)  NULL,
    admin4_code        NVARCHAR(20)  NULL,
    population         NVARCHAR(30)  NULL,
    elevation          NVARCHAR(30)  NULL,
    dem                NVARCHAR(30)  NULL,
    timezone           NVARCHAR(40)  NULL,
    modification_date  NVARCHAR(20)  NULL
);
-- Colonnes techniques ajoutées en fin de table (le BULK INSERT s'appuie sur une vue, voir 02)
IF COL_LENGTH(N'stg.geonames', N'fichier_source') IS NULL
    ALTER TABLE stg.geonames ADD fichier_source NVARCHAR(260) NULL,
        date_chargement DATETIME2(0) NOT NULL CONSTRAINT DF_stg_geo_date DEFAULT SYSDATETIME(),
        id_journal INT NULL;

/* ---- 5. Banque mondiale : JSON brut + éclatement ---- */
IF OBJECT_ID(N'stg.worldbank_json_brut') IS NULL
CREATE TABLE stg.worldbank_json_brut (
    stg_id           INT IDENTITY(1,1) CONSTRAINT PK_stg_wb_json PRIMARY KEY,
    fichier_source   NVARCHAR(260) NOT NULL,
    contenu          NVARCHAR(MAX) NOT NULL,
    date_chargement  DATETIME2(0)  NOT NULL CONSTRAINT DF_stg_wbj_date DEFAULT SYSDATETIME()
);
IF OBJECT_ID(N'stg.worldbank_population_rurale') IS NULL
CREATE TABLE stg.worldbank_population_rurale (
    stg_id           INT IDENTITY(1,1) CONSTRAINT PK_stg_wb PRIMARY KEY,
    fichier_source   NVARCHAR(260) NOT NULL,
    indicateur_id    NVARCHAR(30)  NULL,
    pays_iso3        NVARCHAR(10)  NULL,
    pays             NVARCHAR(100) NULL,
    annee            NVARCHAR(10)  NULL,
    valeur           NVARCHAR(50)  NULL,
    date_chargement  DATETIME2(0)  NOT NULL CONSTRAINT DF_stg_wb_date DEFAULT SYSDATETIME(),
    id_journal       INT NULL
);
GO

USE P12_Seismes_Groupe;
GO

SELECT TABLE_SCHEMA, TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA IN ('stg', 'etl')
  AND TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_SCHEMA, TABLE_NAME;
GO

SELECT name
FROM sys.procedures
WHERE schema_id = SCHEMA_ID('etl')
ORDER BY name;
GO