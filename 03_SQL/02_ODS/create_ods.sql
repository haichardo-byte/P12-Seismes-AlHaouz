/* ============================================================================
   03_create_ods.sql
   Zone ODS : modèle relationnel normalisé (3NF)
   Projet P12 - Risque sismique et réponse d'urgence

   Types stricts, clés primaires/étrangères, CHECK, UNIQUE, NOT NULL.
   Les référentiels (communes, états de route, catégories de besoin) sont
   insérés ici : ce sont des données de référence, pas des données chargées.
   ============================================================================ */

USE P12_Seismes_Groupe;
GO

/* ---------------------------------------------------------------------------
   Référentiel des communes
   cle_rapprochement = nom sans espaces/apostrophes/underscores, en minuscules.
   --------------------------------------------------------------------------- */

IF OBJECT_ID(N'ods.commune') IS NULL
CREATE TABLE ods.commune (
    id_commune         SMALLINT IDENTITY(1,1) CONSTRAINT PK_commune PRIMARY KEY,
    nom_commune        NVARCHAR(100) NOT NULL CONSTRAINT UQ_commune_nom UNIQUE,
    cle_rapprochement  AS CAST(LOWER(REPLACE(REPLACE(REPLACE(nom_commune, N' ', N''), N'''', N''), N'_', N'')) AS NVARCHAR(100)) PERSISTED,
    CONSTRAINT UQ_commune_cle UNIQUE (cle_rapprochement)
);
GO

INSERT ods.commune (nom_commune)
SELECT v.nom
FROM (VALUES
    (N'Adassil'),
    (N'Amizmiz'),
    (N'Anougal'),
    (N'Asni'),
    (N'Ighil'),
    (N'Imi N''Tala'),
    (N'Moulay Brahim'),
    (N'Ouirgane'),
    (N'Talat N''Yaaqoub'),
    (N'Tizi N''Test')
) v(nom)
WHERE NOT EXISTS (
    SELECT 1
    FROM ods.commune c
    WHERE c.nom_commune = v.nom
);
GO

/* ---------------------------------------------------------------------------
   États de route : valeurs normalisées + alias
   --------------------------------------------------------------------------- */

IF OBJECT_ID(N'ods.etat_route') IS NULL
CREATE TABLE ods.etat_route (
    id_etat_route  TINYINT NOT NULL CONSTRAINT PK_etat_route PRIMARY KEY,
    code           VARCHAR(20) NOT NULL CONSTRAINT UQ_etat_route_code UNIQUE,
    libelle        NVARCHAR(60) NOT NULL
);

IF OBJECT_ID(N'ods.etat_route_alias') IS NULL
CREATE TABLE ods.etat_route_alias (
    alias          NVARCHAR(100) COLLATE Latin1_General_100_CI_AI NOT NULL CONSTRAINT PK_etat_route_alias PRIMARY KEY,
    id_etat_route  TINYINT NOT NULL CONSTRAINT FK_alias_etat_route REFERENCES ods.etat_route(id_etat_route)
);
GO

INSERT ods.etat_route (id_etat_route, code, libelle)
SELECT v.i, v.c, v.l
FROM (VALUES
    (1,'PRATICABLE',N'Praticable'),
    (2,'PRATICABLE_4X4',N'Praticable en 4x4 seulement'),
    (3,'COUPEE',N'Coupée'),
    (4,'INCONNU',N'Inconnu (non renseigné)')
) v(i,c,l)
WHERE NOT EXISTS (
    SELECT 1
    FROM ods.etat_route e
    WHERE e.id_etat_route = v.i
);

INSERT ods.etat_route_alias (alias, id_etat_route)
SELECT v.a, v.i
FROM (VALUES
    (N'praticable',1),
    (N'4x4 seulement',2),
    (N'coupee',3),
    (N'?',4)
) v(a,i)
WHERE NOT EXISTS (
    SELECT 1
    FROM ods.etat_route_alias x
    WHERE x.alias = v.a
);
GO

/* ---------------------------------------------------------------------------
   Catégories de besoin
   --------------------------------------------------------------------------- */

IF OBJECT_ID(N'ods.categorie_besoin') IS NULL
CREATE TABLE ods.categorie_besoin (
    id_categorie_besoin  TINYINT NOT NULL CONSTRAINT PK_categorie_besoin PRIMARY KEY,
    code                 VARCHAR(20) NOT NULL CONSTRAINT UQ_categorie_besoin_code UNIQUE,
    libelle              NVARCHAR(60) NOT NULL
);

IF OBJECT_ID(N'ods.besoin_alias') IS NULL
CREATE TABLE ods.besoin_alias (
    alias                NVARCHAR(200) COLLATE Latin1_General_100_CI_AI NOT NULL CONSTRAINT PK_besoin_alias PRIMARY KEY,
    id_categorie_besoin  TINYINT NOT NULL CONSTRAINT FK_alias_besoin REFERENCES ods.categorie_besoin(id_categorie_besoin)
);
GO

INSERT ods.categorie_besoin (id_categorie_besoin, code, libelle)
SELECT v.i, v.c, v.l
FROM (VALUES
    (1,'EAU',N'Eau'),
    (2,'NOURRITURE',N'Nourriture'),
    (3,'SOINS',N'Soins médicaux'),
    (4,'ABRI',N'Abri (tentes, couvertures)')
) v(i,c,l)
WHERE NOT EXISTS (
    SELECT 1
    FROM ods.categorie_besoin b
    WHERE b.id_categorie_besoin = v.i
);

INSERT ods.besoin_alias (alias, id_categorie_besoin)
SELECT v.a, v.i
FROM (VALUES
    (N'eau',1),
    (N'nourriture',2),
    (N'soins',3),
    (N'tentes',4),
    (N'tentes / couvertures',4)
) v(a,i)
WHERE NOT EXISTS (
    SELECT 1
    FROM ods.besoin_alias x
    WHERE x.alias = v.a
);
GO

/* ---------------------------------------------------------------------------
   Douars et évaluations de terrain
   --------------------------------------------------------------------------- */

IF OBJECT_ID(N'ods.douar') IS NULL
CREATE TABLE ods.douar (
    id_douar    INT IDENTITY(1,1) CONSTRAINT PK_douar PRIMARY KEY,
    id_commune  SMALLINT NOT NULL CONSTRAINT FK_douar_commune REFERENCES ods.commune(id_commune),
    nom_douar   NVARCHAR(200) NOT NULL,
    CONSTRAINT UQ_douar UNIQUE (id_commune, nom_douar)
);

IF OBJECT_ID(N'ods.evaluation_douar') IS NULL
CREATE TABLE ods.evaluation_douar (
    id_evaluation         INT IDENTITY(1,1) CONSTRAINT PK_evaluation_douar PRIMARY KEY,
    id_douar              INT NOT NULL CONSTRAINT FK_eval_douar REFERENCES ods.douar(id_douar),
    date_visite           DATE NOT NULL,
    menages               INT NOT NULL,
    maisons_detruites     INT NOT NULL,
    maisons_endommagees   INT NOT NULL,
    id_etat_route         TINYINT NOT NULL CONSTRAINT FK_eval_route REFERENCES ods.etat_route(id_etat_route),
    acces                 VARCHAR(10) NOT NULL,
    id_categorie_besoin   TINYINT NOT NULL CONSTRAINT FK_eval_besoin REFERENCES ods.categorie_besoin(id_categorie_besoin),
    stg_id                INT NULL,

    CONSTRAINT UQ_eval_douar_date UNIQUE (id_douar, date_visite),
    CONSTRAINT CK_eval_menages CHECK (menages >= 0),
    CONSTRAINT CK_eval_detruites CHECK (maisons_detruites >= 0),
    CONSTRAINT CK_eval_endom CHECK (maisons_endommagees >= 0),
    CONSTRAINT CK_eval_coherence CHECK (maisons_detruites + maisons_endommagees <= menages),
    CONSTRAINT CK_eval_acces CHECK (acces IN ('oui','non','partiel')),
    CONSTRAINT CK_eval_date CHECK (date_visite >= '2023-09-08')
);
GO

/* ---------------------------------------------------------------------------
   Centres d'hébergement
   --------------------------------------------------------------------------- */

IF OBJECT_ID(N'ods.gestionnaire') IS NULL
CREATE TABLE ods.gestionnaire (
    id_gestionnaire   SMALLINT IDENTITY(1,1) CONSTRAINT PK_gestionnaire PRIMARY KEY,
    nom_gestionnaire  NVARCHAR(100) NOT NULL CONSTRAINT UQ_gestionnaire UNIQUE
);

IF OBJECT_ID(N'ods.centre_hebergement') IS NULL
CREATE TABLE ods.centre_hebergement (
    id_centre            INT IDENTITY(1,1) CONSTRAINT PK_centre PRIMARY KEY,
    nom_centre           NVARCHAR(100) NOT NULL CONSTRAINT UQ_centre_nom UNIQUE,
    id_commune           SMALLINT NOT NULL CONSTRAINT FK_centre_commune REFERENCES ods.commune(id_commune),
    id_gestionnaire      SMALLINT NOT NULL CONSTRAINT FK_centre_gest REFERENCES ods.gestionnaire(id_gestionnaire),
    capacite             INT NOT NULL CONSTRAINT CK_centre_capacite CHECK (capacite > 0),
    personnes_hebergees  INT NOT NULL CONSTRAINT CK_centre_hebergees CHECK (personnes_hebergees >= 0),
    stg_id               INT NULL
);
GO

CREATE OR ALTER VIEW ods.v_centre_saturation AS
SELECT
    c.id_centre,
    c.nom_centre,
    co.nom_commune,
    g.nom_gestionnaire,
    c.capacite,
    c.personnes_hebergees,
    CAST(c.personnes_hebergees * 100.0 / c.capacite AS DECIMAL(7,2)) AS taux_occupation_pct,
    CASE WHEN c.personnes_hebergees > c.capacite THEN 1 ELSE 0 END AS est_sature,
    CASE
        WHEN c.personnes_hebergees > c.capacite
        THEN c.personnes_hebergees - c.capacite
        ELSE 0
    END AS places_manquantes,
    CASE
        WHEN c.capacite > c.personnes_hebergees
        THEN c.capacite - c.personnes_hebergees
        ELSE 0
    END AS places_disponibles
FROM ods.centre_hebergement c
JOIN ods.commune co
    ON co.id_commune = c.id_commune
JOIN ods.gestionnaire g
    ON g.id_gestionnaire = c.id_gestionnaire;
GO

/* ---------------------------------------------------------------------------
   Séismes USGS
   --------------------------------------------------------------------------- */

IF OBJECT_ID(N'ods.seisme') IS NULL
CREATE TABLE ods.seisme (
    id_seisme        INT IDENTITY(1,1) CONSTRAINT PK_seisme PRIMARY KEY,
    usgs_id          VARCHAR(30) NOT NULL CONSTRAINT UQ_seisme_usgs UNIQUE,
    date_heure_utc   DATETIME2(0) NOT NULL,
    magnitude        DECIMAL(4,2) NOT NULL CONSTRAINT CK_seisme_mag CHECK (magnitude BETWEEN 0 AND 10),
    type_magnitude   VARCHAR(10) NULL,
    profondeur_km    DECIMAL(7,2) NULL CONSTRAINT CK_seisme_prof CHECK (profondeur_km >= 0),
    lieu             NVARCHAR(300) NULL,
    statut           VARCHAR(30) NULL,
    latitude         DECIMAL(9,6) NOT NULL CONSTRAINT CK_seisme_lat CHECK (latitude BETWEEN -90 AND 90),
    longitude        DECIMAL(9,6) NOT NULL CONSTRAINT CK_seisme_lon CHECK (longitude BETWEEN -180 AND 180),
    epicentre        GEOGRAPHY NOT NULL
);

/* ---------------------------------------------------------------------------
   Localités GeoNames
   --------------------------------------------------------------------------- */

IF OBJECT_ID(N'ods.localite') IS NULL
CREATE TABLE ods.localite (
    id_localite        INT NOT NULL CONSTRAINT PK_localite PRIMARY KEY,
    nom                NVARCHAR(200) NOT NULL,
    nom_ascii          NVARCHAR(200) NULL,
    code_feature       VARCHAR(10) NULL,
    admin1_code        VARCHAR(20) NULL,
    admin2_code        VARCHAR(80) NULL,
    population         INT NULL CONSTRAINT CK_localite_pop CHECK (population > 0),
    latitude           DECIMAL(9,6) NOT NULL CONSTRAINT CK_localite_lat CHECK (latitude BETWEEN -90 AND 90),
    longitude          DECIMAL(9,6) NOT NULL CONSTRAINT CK_localite_lon CHECK (longitude BETWEEN -180 AND 180),
    date_modification  DATE NULL,
    position           GEOGRAPHY NOT NULL
);

/* ---------------------------------------------------------------------------
   Banque mondiale : population rurale nationale par année
   --------------------------------------------------------------------------- */

IF OBJECT_ID(N'ods.population_rurale') IS NULL
CREATE TABLE ods.population_rurale (
    annee             SMALLINT NOT NULL CONSTRAINT PK_population_rurale PRIMARY KEY,
    population_rurale BIGINT NOT NULL CONSTRAINT CK_pop_rurale CHECK (population_rurale >= 0),
    code_indicateur   VARCHAR(20) NOT NULL,
    pays_iso3         CHAR(3) NOT NULL
);
GO


USE P12_Seismes_Groupe;
GO

SELECT
    TABLE_SCHEMA AS schema_name,
    TABLE_NAME AS table_name
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'ods'
ORDER BY TABLE_NAME;
GO