/*==============================================================================
  PROJECT     : Conflict Intelligence - SQL Server Analytics Warehouse
  SCRIPT      : 01 of 02  -  Build & Load
  SOURCE DATA : UCDP Georeferenced Event Dataset (GED)
  DATABASE    : Conflict_Analysis
  ENGINE      : SQL Server 2016 SP1 or later
------------------------------------------------------------------------------
  PURPOSE
    Takes the raw UCDP GED extract from a flat staging table to a fully
    normalised, integrity-checked five-table schema that is ready to analyse.

  WORKFLOW  (run top to bottom, in this order)
    PART 0     Guard: confirm the staging table exists
    PART 1     Clean and retype the staging table (every column arrives as text)
    PART 2     Create the five core tables in dependency order
    PART 3-7   Pre-load checks: tables, row counts, columns, sample rows
    PART 8-12  Load COUNTRIES -> ACTORS -> CONFLICTS -> DYADS -> EVENTS
    PART 13    Reconcile row counts: source against target
    PART 14    Integrity checks: orphans, duplicates, impossible values
    PART 15    Foreign key inventory
    PART 16    Flattened reporting view plus reconciliation queries

------------------------------------------------------------------------------
  SCHEMA AND TABLE RELATIONSHIPS

      CONFLICTS --1:N--> DYADS --1:N--> EVENTS <--1:N-- COUNTRIES
                           ^
                           | 1:N  (side A)
                           | 1:N  (side B)
                        ACTORS

  Foreign keys
      EVENTS.country_id      ->  COUNTRIES.country_id
      EVENTS.dyad_new_id     ->  DYADS.dyad_new_id
      DYADS.conflict_new_id  ->  CONFLICTS.conflict_new_id
      DYADS.side_a_new_id    ->  ACTORS.actor_new_id
      DYADS.side_b_new_id    ->  ACTORS.actor_new_id

  What each table holds
      EVENTS     the fact table: one row per recorded conflict event
      DYADS      one row per opposing pair inside a conflict
      CONFLICTS  one row per conflict episode
      ACTORS     one row per armed actor (state, rebel group, militia, ...)
      COUNTRIES  one row per country, carrying its region

  How to read a fact
      event -> dyad -> side A actor, side B actor, parent conflict
      event -> country -> region

------------------------------------------------------------------------------
  NOTES
    - Re-runnable: the five tables are dropped and rebuilt on every run.
    - The staging table is left untouched after loading, so the target can
      always be reconciled against the source.
    - Nothing outside the Conflict_Analysis schema is modified.
==============================================================================*/

 USE [Conflict_Analysis];
 GO

 /*==============================================================
    PART 0: CHECK SOURCE TABLE EXISTS
==============================================================*/

IF OBJECT_ID('dbo.GED_Cleaned_Data', 'U') IS NULL
    THROW 50000, 'Source table dbo.GED_Cleaned_Data was not found. Import it first.', 1;
GO

/*==============================================================
    PART 1: CLEAN & CONVERT SOURCE TABLE (GED_Cleaned_Data)
    The CSV was imported with every column typed as text, so that no value
    would be lost on the way in. This part converts each column to its real type.
    Run it after the import, and before the tables are created.
==============================================================*/

-- Convert 'true' / 'false' text to 1 / 0
UPDATE dbo.GED_Cleaned_Data
SET active_year =
    CASE
        WHEN LOWER(LTRIM(RTRIM(active_year))) = 'true' THEN '1'
        WHEN LOWER(LTRIM(RTRIM(active_year))) = 'false' THEN '0'
        ELSE active_year
    END;
GO


-- Convert numeric columns
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN id INT NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN year SMALLINT NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN active_year BIT NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN type_of_violence TINYINT NULL;

ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN conflict_dset_id REAL NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN conflict_new_id SMALLINT NULL;

ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN dyad_dset_id REAL NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN dyad_new_id SMALLINT NULL;

ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN side_a_dset_id REAL NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN side_a_new_id SMALLINT NULL;

ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN side_b_dset_id REAL NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN side_b_new_id SMALLINT NULL;

ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN number_of_sources SMALLINT NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN where_prec TINYINT NULL;

ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN latitude REAL NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN longitude REAL NULL;

ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN priogrid_gid INT NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN country_id SMALLINT NULL;

ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN event_clarity TINYINT NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN date_prec TINYINT NULL;

ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN date_start DATETIME2 NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN date_end DATETIME2 NULL;

ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN deaths_a INT NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN deaths_b SMALLINT NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN deaths_civilians INT NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN deaths_unknown INT NULL;

ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN best INT NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN high INT NULL;
ALTER TABLE dbo.GED_Cleaned_Data ALTER COLUMN low INT NULL;
GO


-- Quick look at the converted table (TOP 100 so SSMS does not hang)
SELECT TOP 100 *
FROM dbo.GED_Cleaned_Data;
GO


-- Check the new column types
SELECT
    TABLE_SCHEMA,
    TABLE_NAME,
    ORDINAL_POSITION,
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    NUMERIC_PRECISION,
    NUMERIC_SCALE,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME LIKE '%GED%'
ORDER BY TABLE_NAME, ORDINAL_POSITION;
GO


SELECT COUNT(*) AS Total_Columns
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'GED_Cleaned_Data';
GO


-- Check: empty strings that may have become 0 / 1900-01-01 during conversion
-- (the expected result is 0)
SELECT COUNT(*) AS Suspicious_Default_Dates
FROM dbo.GED_Cleaned_Data
WHERE date_start <= '1900-01-01'
   OR date_end <= '1900-01-01';
GO

/*==============================================================
    PART 2: CREATE TABLES
    (EVENTS already contains source_date NVARCHAR(MAX) and the
     deaths / dates columns, so no ALTER or UPDATE is needed later)
==============================================================*/

-- Drop in reverse dependency order so the script can be re-run
DROP TABLE IF EXISTS dbo.EVENTS;
DROP TABLE IF EXISTS dbo.DYADS;
DROP TABLE IF EXISTS dbo.CONFLICTS;
DROP TABLE IF EXISTS dbo.ACTORS;
DROP TABLE IF EXISTS dbo.COUNTRIES;
GO


-- 1. Create CONFLICTS Table
CREATE TABLE dbo.CONFLICTS (
    conflict_new_id INT PRIMARY KEY,
    conflict_dset_id INT,
    conflict_name NVARCHAR(255),
    type_of_violence INT
);


-- 2. Create ACTORS Table
CREATE TABLE dbo.ACTORS (
    actor_new_id INT PRIMARY KEY,
    actor_name NVARCHAR(255)
);


-- 3. Create COUNTRIES Table
CREATE TABLE dbo.COUNTRIES (
    country_id INT PRIMARY KEY,
    country NVARCHAR(255),
    region NVARCHAR(255)
);


-- 4. Create DYADS Table
CREATE TABLE dbo.DYADS (
    dyad_new_id INT PRIMARY KEY,
    dyad_dset_id INT,
    dyad_name NVARCHAR(255),

    conflict_new_id INT,
    side_a_dset_id INT,
    side_a_new_id INT,
    side_b_dset_id INT,
    side_b_new_id INT,

    FOREIGN KEY (conflict_new_id)
    REFERENCES dbo.CONFLICTS(conflict_new_id),

    FOREIGN KEY (side_a_new_id)
    REFERENCES dbo.ACTORS(actor_new_id),

    FOREIGN KEY (side_b_new_id)
    REFERENCES dbo.ACTORS(actor_new_id)
);


-- 5. Create EVENTS Table
CREATE TABLE dbo.EVENTS (
    id INT PRIMARY KEY,
    relid NVARCHAR(255) UNIQUE,
    year INT,
    active_year BIT,
    code_status NVARCHAR(255),

    dyad_new_id INT,
    country_id INT,

    number_of_sources INT,
    source_article NVARCHAR(MAX),
    source_office NVARCHAR(MAX),
    source_date NVARCHAR(MAX) NULL,
    source_headline NVARCHAR(MAX),
    source_original NVARCHAR(MAX),

    where_prec INT,
    where_coordinates NVARCHAR(255),
    where_description NVARCHAR(MAX),

    adm_1 NVARCHAR(255),
    adm_2 NVARCHAR(255),

    latitude DECIMAL(9,6),
    longitude DECIMAL(10,6),

    geom_wkt NVARCHAR(MAX),

    -- Fatalities and dates (previously added in script 2)
    deaths_a INT NULL,
    deaths_b INT NULL,
    deaths_civilians INT NULL,
    deaths_unknown INT NULL,
    best INT NULL,
    high INT NULL,
    low INT NULL,
    date_start DATE NULL,
    date_end DATE NULL,

    FOREIGN KEY (dyad_new_id)
    REFERENCES dbo.DYADS(dyad_new_id),

    FOREIGN KEY (country_id)
    REFERENCES dbo.COUNTRIES(country_id)
);
GO

/*==============================================================
    PART 3: CHECK TABLES
    Confirm the tables exist
==============================================================*/

SELECT name
FROM sys.tables;
GO

/*==============================================================
    PART 4: CHECK ROW COUNTS (BEFORE LOADING)
    Row counts per table, before any loading
==============================================================*/

SELECT 'GED_Cleaned_Data' AS TableName, COUNT(*) AS TotalRows
FROM dbo.GED_Cleaned_Data

UNION ALL

SELECT 'CONFLICTS', COUNT(*) FROM dbo.CONFLICTS

UNION ALL

SELECT 'ACTORS', COUNT(*) FROM dbo.ACTORS

UNION ALL

SELECT 'COUNTRIES', COUNT(*) FROM dbo.COUNTRIES

UNION ALL

SELECT 'DYADS', COUNT(*) FROM dbo.DYADS

UNION ALL

SELECT 'EVENTS', COUNT(*) FROM dbo.EVENTS;
GO


/*==============================================================
    PART 5: CHECK SOURCE DATA COLUMNS
    Column names and types in the staging table
==============================================================*/

SELECT COLUMN_NAME, DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'GED_Cleaned_Data'
ORDER BY ORDINAL_POSITION;
GO

/*==============================================================
    PART 6: VIEW SAMPLE DATA
    First ten rows, to eyeball the shape of the data
==============================================================*/

SELECT TOP 10
    id,
    year,
    type_of_violence,
    conflict_new_id,
    conflict_name,
    dyad_new_id,
    dyad_name,
    side_a_new_id,
    side_a,
    side_b_new_id,
    side_b,
    country_id,
    country,
    region,
    number_of_sources,
    deaths_a,
    deaths_b,
    deaths_civilians,
    deaths_unknown,
    best,
    high,
    low
FROM dbo.GED_Cleaned_Data;
GO

/*==============================================================
    PART 7: CHECK TABLE STRUCTURE
    Column names and types for the five core tables
==============================================================*/

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME IN (
    'CONFLICTS',
    'ACTORS',
    'COUNTRIES',
    'DYADS',
    'EVENTS'
)
ORDER BY TABLE_NAME, ORDINAL_POSITION;
GO


/*==============================================================
    PART 8: INSERT DATA INTO COUNTRIES
    Load countries (one row per country_id)
    (GROUP BY guarantees one row per ID, so no primary key errors)
==============================================================*/

INSERT INTO dbo.COUNTRIES
    (country_id, country, region)
SELECT
    country_id,
    MAX(country),
    MAX(region)
FROM dbo.GED_Cleaned_Data
WHERE country_id IS NOT NULL
GROUP BY country_id;
GO


/*==============================================================
    PART 9: INSERT DATA INTO ACTORS
    Load armed actors (one row per actor_new_id)
==============================================================*/

INSERT INTO dbo.ACTORS
    (actor_new_id, actor_name)
SELECT
    A.actor_id,
    MAX(A.actor_name)
FROM
(
    SELECT side_a_new_id AS actor_id, side_a AS actor_name
    FROM dbo.GED_Cleaned_Data

    UNION ALL

    SELECT side_b_new_id, side_b
    FROM dbo.GED_Cleaned_Data
) A
WHERE A.actor_id IS NOT NULL
GROUP BY A.actor_id;
GO


/*==============================================================
    PART 10: INSERT DATA INTO CONFLICTS
    Load conflict episodes
==============================================================*/

INSERT INTO dbo.CONFLICTS
    (conflict_new_id, conflict_dset_id,
     conflict_name, type_of_violence)
SELECT
    conflict_new_id,
    MAX(TRY_CONVERT(INT, conflict_dset_id)),
    MAX(conflict_name),
    MAX(type_of_violence)
FROM dbo.GED_Cleaned_Data
WHERE conflict_new_id IS NOT NULL
GROUP BY conflict_new_id;
GO


/*==============================================================
    PART 11: INSERT DATA INTO DYADS
    Load dyads: the opposing pairs inside each conflict
==============================================================*/

INSERT INTO dbo.DYADS
(
    dyad_new_id,
    dyad_dset_id,
    dyad_name,
    conflict_new_id,
    side_a_dset_id,
    side_a_new_id,
    side_b_dset_id,
    side_b_new_id
)
SELECT
    dyad_new_id,
    MAX(TRY_CONVERT(INT, dyad_dset_id)),
    MAX(dyad_name),
    MAX(conflict_new_id),
    MAX(TRY_CONVERT(INT, side_a_dset_id)),
    MAX(side_a_new_id),
    MAX(TRY_CONVERT(INT, side_b_dset_id)),
    MAX(side_b_new_id)
FROM dbo.GED_Cleaned_Data
WHERE dyad_new_id IS NOT NULL
GROUP BY dyad_new_id;
GO


/*==============================================================
    PART 12: INSERT DATA INTO EVENTS
    Load events, once, with every column
==============================================================*/

INSERT INTO dbo.EVENTS
(
    id, relid, year, active_year, code_status,
    dyad_new_id, country_id, number_of_sources,
    source_article, source_office, source_date,
    source_headline, source_original, where_prec,
    where_coordinates, where_description, adm_1,
    adm_2, latitude, longitude, geom_wkt,
    deaths_a, deaths_b, deaths_civilians, deaths_unknown,
    best, high, low, date_start, date_end
)
SELECT
    id,
    relid,
    year,
    active_year,
    code_status,
    dyad_new_id,
    country_id,
    number_of_sources,
    source_article,
    source_office,
    source_date,
    source_headline,
    source_original,
    where_prec,
    where_coordinates,
    where_description,
    adm_1,
    adm_2,
    TRY_CONVERT(DECIMAL(9,6), latitude),
    TRY_CONVERT(DECIMAL(10,6), longitude),
    geom_wkt,
    deaths_a,
    deaths_b,
    deaths_civilians,
    deaths_unknown,
    best,
    high,
    low,
    date_start,
    date_end
FROM dbo.GED_Cleaned_Data;
GO


/*==============================================================
    PART 13: CHECK FINAL ROW COUNTS
    Reconcile row counts: source against target
==============================================================*/

SELECT 'GED_Cleaned_Data (source)' AS TableName, COUNT(*) AS TotalRows
FROM dbo.GED_Cleaned_Data
UNION ALL
SELECT 'COUNTRIES', COUNT(*) FROM dbo.COUNTRIES
UNION ALL
SELECT 'ACTORS', COUNT(*) FROM dbo.ACTORS
UNION ALL
SELECT 'CONFLICTS', COUNT(*) FROM dbo.CONFLICTS
UNION ALL
SELECT 'DYADS', COUNT(*) FROM dbo.DYADS
UNION ALL
SELECT 'EVENTS', COUNT(*) FROM dbo.EVENTS;
GO


/*==============================================================
    PART 14: DATA INTEGRITY & DATA QUALITY CHECKS
    Integrity checks. Every count here should be zero
==============================================================*/

-- Check DYADS without matching CONFLICTS
SELECT COUNT(*) AS Missing_Conflicts
FROM dbo.DYADS d
LEFT JOIN dbo.CONFLICTS c
ON d.conflict_new_id = c.conflict_new_id
WHERE d.conflict_new_id IS NOT NULL
  AND c.conflict_new_id IS NULL;


-- Check DYADS without matching ACTORS (Side A)
SELECT COUNT(*) AS Missing_Actors_A
FROM dbo.DYADS d
LEFT JOIN dbo.ACTORS a
ON d.side_a_new_id = a.actor_new_id
WHERE d.side_a_new_id IS NOT NULL
  AND a.actor_new_id IS NULL;


-- Check DYADS without matching ACTORS (Side B)
SELECT COUNT(*) AS Missing_Actors_B
FROM dbo.DYADS d
LEFT JOIN dbo.ACTORS a
ON d.side_b_new_id = a.actor_new_id
WHERE d.side_b_new_id IS NOT NULL
  AND a.actor_new_id IS NULL;


-- Check EVENTS without matching DYADS
SELECT COUNT(*) AS Missing_Dyads
FROM dbo.EVENTS e
LEFT JOIN dbo.DYADS d
ON e.dyad_new_id = d.dyad_new_id
WHERE e.dyad_new_id IS NOT NULL
  AND d.dyad_new_id IS NULL;


-- Check EVENTS without matching COUNTRIES
SELECT COUNT(*) AS Missing_Countries
FROM dbo.EVENTS e
LEFT JOIN dbo.COUNTRIES c
ON e.country_id = c.country_id
WHERE e.country_id IS NOT NULL
  AND c.country_id IS NULL;


-- Check: EVENTS rows loaded vs source rows (difference should be 0)
SELECT
    (SELECT COUNT(*) FROM dbo.GED_Cleaned_Data)
  - (SELECT COUNT(*) FROM dbo.EVENTS) AS Rows_Not_Loaded;


-- Check: coordinates that became NULL after TRY_CONVERT
SELECT COUNT(*) AS Null_Coordinates_After_Convert
FROM dbo.EVENTS e
INNER JOIN dbo.GED_Cleaned_Data g
    ON e.id = g.id
WHERE (e.latitude IS NULL AND g.latitude IS NOT NULL)
   OR (e.longitude IS NULL AND g.longitude IS NOT NULL);

/*==============================================================
    PART 15: CHECK FOREIGN KEYS
    The foreign keys actually registered in the database
==============================================================*/

SELECT
    name AS ForeignKeyName,
    OBJECT_NAME(parent_object_id) AS TableName
FROM sys.foreign_keys
ORDER BY TableName;
GO


/*==============================================================
    PART 16: FULL DATA VIEW + VERIFICATION QUERIES
    One flattened view joining all five tables
    plus reconciliation queries: target against source
==============================================================*/


-- VIEW : Full Events (all tables joined)
-- LEFT JOIN everywhere so no event is ever lost.
-- Heavy text columns (source_*, geom_wkt) are left out to keep it fast.

CREATE OR ALTER VIEW dbo.vw_Events_Full
AS
SELECT
    e.id,
    e.relid,
    e.year,
    e.active_year,
    e.date_start,
    e.date_end,

    cf.conflict_new_id,
    cf.conflict_name,
    cf.type_of_violence,

    d.dyad_new_id,
    d.dyad_name,

    d.side_a_new_id,
    a.actor_name AS side_a,
    d.side_b_new_id,
    b.actor_name AS side_b,

    co.country_id,
    co.country,
    co.region,

    e.adm_1,
    e.adm_2,
    e.latitude,
    e.longitude,
    e.where_prec,
    e.where_description,
    e.number_of_sources,

    e.deaths_a,
    e.deaths_b,
    e.deaths_civilians,
    e.deaths_unknown,
    e.best,
    e.high,
    e.low
FROM dbo.EVENTS AS e
LEFT JOIN dbo.DYADS AS d
    ON e.dyad_new_id = d.dyad_new_id
LEFT JOIN dbo.CONFLICTS AS cf
    ON d.conflict_new_id = cf.conflict_new_id
LEFT JOIN dbo.ACTORS AS a
    ON d.side_a_new_id = a.actor_new_id
LEFT JOIN dbo.ACTORS AS b
    ON d.side_b_new_id = b.actor_new_id
LEFT JOIN dbo.COUNTRIES AS co
    ON e.country_id = co.country_id;
GO


-- CHECK 1: See the full data (all joins together)

SELECT TOP 100 *
FROM dbo.vw_Events_Full
ORDER BY id;
GO


-- CHECK 2: Rows in the full view must equal rows in EVENTS and in the source
-- (the three numbers must be identical: joins must not add or lose rows)

SELECT
    (SELECT COUNT(*) FROM dbo.GED_Cleaned_Data) AS Source_Rows,
    (SELECT COUNT(*) FROM dbo.EVENTS)           AS Events_Rows,
    (SELECT COUNT(*) FROM dbo.vw_Events_Full)   AS Full_View_Rows;
GO


-- CHECK 3: Events that failed to match a parent table (expected: all 0)

SELECT
    SUM(CASE WHEN dyad_new_id    IS NULL THEN 1 ELSE 0 END) AS No_Dyad,
    SUM(CASE WHEN conflict_name  IS NULL THEN 1 ELSE 0 END) AS No_Conflict,
    SUM(CASE WHEN side_a         IS NULL THEN 1 ELSE 0 END) AS No_Side_A,
    SUM(CASE WHEN side_b         IS NULL THEN 1 ELSE 0 END) AS No_Side_B,
    SUM(CASE WHEN country        IS NULL THEN 1 ELSE 0 END) AS No_Country
FROM dbo.vw_Events_Full;
GO


-- CHECK 4: Compare the joined data with the original source table
-- Rows that exist in the source but differ in the new tables (expected: 0)

SELECT COUNT(*) AS Rows_Different_From_Source
FROM
(
    SELECT
        id, year, type_of_violence, conflict_new_id, conflict_name,
        dyad_new_id, dyad_name, side_a_new_id, side_a,
        side_b_new_id, side_b, country_id, country, region,
        deaths_a, deaths_b, deaths_civilians, deaths_unknown,
        best, high, low
    FROM dbo.GED_Cleaned_Data

    EXCEPT

    SELECT
        id, year, type_of_violence, conflict_new_id, conflict_name,
        dyad_new_id, dyad_name, side_a_new_id, side_a,
        side_b_new_id, side_b, country_id, country, region,
        deaths_a, deaths_b, deaths_civilians, deaths_unknown,
        best, high, low
    FROM dbo.vw_Events_Full
) AS Diff;
GO


-- CHECK 5: Totals must match between source and the new tables

SELECT
    'Source' AS Origin,
    COUNT(*) AS Total_Events,
    SUM(CAST(best AS BIGINT)) AS Total_Best,
    SUM(CAST(deaths_civilians AS BIGINT)) AS Total_Civilians,
    MIN(year) AS Min_Year,
    MAX(year) AS Max_Year
FROM dbo.GED_Cleaned_Data

UNION ALL

SELECT
    'Full View',
    COUNT(*),
    SUM(CAST(best AS BIGINT)),
    SUM(CAST(deaths_civilians AS BIGINT)),
    MIN(year),
    MAX(year)
FROM dbo.vw_Events_Full;
GO


-- CHECK 6: best should equal the sum of the four death columns
-- (rows where it does not; a few are possible, a lot means a problem)

SELECT COUNT(*) AS Best_Not_Equal_Sum
FROM dbo.EVENTS
WHERE best <> COALESCE(deaths_a, 0) + COALESCE(deaths_b, 0)
            + COALESCE(deaths_civilians, 0) + COALESCE(deaths_unknown, 0);
GO



-- CHECK 7: Date problems (end before start, or date outside its year)

SELECT
    SUM(CASE WHEN date_end < date_start THEN 1 ELSE 0 END) AS End_Before_Start,
    SUM(CASE WHEN date_start IS NULL THEN 1 ELSE 0 END)    AS Null_Start,
    SUM(CASE WHEN YEAR(date_start) <> year THEN 1 ELSE 0 END) AS Start_Not_In_Year
FROM dbo.EVENTS;
GO


-- CHECK 8: Coordinates out of valid range or missing

SELECT
    SUM(CASE WHEN latitude  IS NULL THEN 1 ELSE 0 END) AS Null_Latitude,
    SUM(CASE WHEN longitude IS NULL THEN 1 ELSE 0 END) AS Null_Longitude,
    SUM(CASE WHEN latitude  NOT BETWEEN -90  AND 90  THEN 1 ELSE 0 END) AS Bad_Latitude,
    SUM(CASE WHEN longitude NOT BETWEEN -180 AND 180 THEN 1 ELSE 0 END) AS Bad_Longitude
FROM dbo.EVENTS;
GO


-- CHECK 9: Distribution overview (does it look reasonable?)

SELECT
    type_of_violence,
    COUNT(*) AS Total_Events,
    COUNT(DISTINCT conflict_new_id) AS Conflicts,
    COUNT(DISTINCT country_id) AS Countries,
    MIN(year) AS First_Year,
    MAX(year) AS Last_Year,
    SUM(CAST(best AS BIGINT)) AS Total_Deaths
FROM dbo.vw_Events_Full
GROUP BY type_of_violence
ORDER BY type_of_violence;
GO


-- CHECK 10: One conflict end-to-end (change the name to explore others)

SELECT TOP 50 *
FROM dbo.vw_Events_Full
WHERE conflict_name = 'Afghanistan: Government'
ORDER BY date_start;
GO


-- CHECK 11: Duplicate rows (expected: no rows returned)

SELECT relid, COUNT(*) AS Times
FROM dbo.EVENTS
GROUP BY relid
HAVING COUNT(*) > 1;
GO
