/*==============================================================================
  PROJECT     : Conflict Intelligence - SQL Server Analytics Warehouse
  SCRIPT      : 02 of 02  -  Analytical Layer and Performance
  DATABASE    : Conflict_Analysis
  PREREQUISITE: Run 01_build_and_load_conflict_database.sql first.
------------------------------------------------------------------------------
  PURPOSE
    Turns the loaded warehouse into answers: reusable views, ranking and
    trend queries, parameterised reports, and a measured index experiment
    that shows the cost and the payoff in the same file.

  WORKFLOW
    PART 1  Views (4)          reusable, report-ready slices of the data
    PART 2  CTE queries (7)    trends, rankings, shares, regional comparison
    PART 3  Procedures (2)     parameterised country and conflict reports
    PART 4  Subquery           countries above the global average
    PART 5  Index experiment   measure -> index -> measure -> revert
    PART 6  Foreign key indexes

  WHAT EACH OBJECT ANSWERS
    vw_Country_Summary          events, active years, dyads and civilian
                                deaths per country
    vw_Yearly_Conflict_Summary  conflict volume and fatalities per year
    vw_Conflict_Duration        lifespan and intensity of each conflict
    vw_Civilian_Risk            civilian share of fatalities per country

    Query 1  year-over-year escalation, using LAG() to compare periods
    Query 2  longest conflicts, ranked inside each violence category
    Query 3  the seasonal pattern: which months carry the most activity
    Query 4  active years measured against inactive ones
    Query 5  top countries, with each one's share of the global total
    Query 6  the three worst provinces in every country, via RANK()
    Query 7  regional trends over time

  PERFORMANCE NOTE
    The index experiment clears the buffer cache before each measurement so
    that timings reflect disk reads rather than memory. That is a TEST SERVER
    technique: on a shared or production instance, keep DBCC DROPCLEANBUFFERS
    commented out.

------------------------------------------------------------------------------
  CONVENTIONS
    - Schema dbo, tables in UPPER CASE, views vw_, procedures usp_
    - Every object is created with CREATE OR ALTER, so the script is
      re-runnable without dropping anything by hand.
    - Reads the tables produced by script 01; it never writes to them.
==============================================================================*/

/*==============================================================
    PART 1: CREATE VIEWS
==============================================================*/

-- VIEW 1: Country Summary

CREATE OR ALTER VIEW dbo.vw_Country_Summary
AS
SELECT
    c.country_id,
    c.country,
    c.region,
    COUNT(e.id) AS Total_Events,
    MIN(e.year) AS First_Year,
    MAX(e.year) AS Last_Year,
    COUNT(DISTINCT e.dyad_new_id) AS Total_Dyads,
    SUM(COALESCE(e.deaths_civilians, 0))
        AS Total_Civilian_Deaths
FROM dbo.COUNTRIES AS c
LEFT JOIN dbo.EVENTS AS e
    ON c.country_id = e.country_id
GROUP BY
    c.country_id,
    c.country,
    c.region;
GO

-- Test Country Summary View

SELECT *
FROM dbo.vw_Country_Summary
ORDER BY Total_Events DESC;
GO


-- VIEW 2: Yearly Conflict Summary

CREATE OR ALTER VIEW dbo.vw_Yearly_Conflict_Summary
AS
SELECT
    e.year AS Conflict_Year,
    COUNT(e.id) AS Total_Events,
    COUNT(DISTINCT d.conflict_new_id) AS Total_Conflicts,
    COUNT(DISTINCT e.dyad_new_id) AS Total_Dyads,
    COUNT(DISTINCT e.country_id) AS Total_Countries,
    SUM(COALESCE(e.deaths_civilians, 0))
        AS Total_Civilian_Deaths,
    SUM(COALESCE(e.best, 0))
        AS Total_Deaths_Best_Estimate
FROM dbo.EVENTS AS e
LEFT JOIN dbo.DYADS AS d
    ON e.dyad_new_id = d.dyad_new_id
GROUP BY
    e.year;
GO

-- Test Yearly Conflict Summary View

SELECT *
FROM dbo.vw_Yearly_Conflict_Summary
ORDER BY Conflict_Year;
GO


-- VIEW 3: Conflict Duration

CREATE OR ALTER VIEW dbo.vw_Conflict_Duration
AS
SELECT
    c.conflict_new_id,
    c.conflict_name,
    MIN(e.year) AS First_Year,
    MAX(e.year) AS Last_Year,

    MAX(e.year) - MIN(e.year) + 1
        AS Conflict_Lifespan_Years,

    COUNT(DISTINCT e.year) AS Active_Years,
    COUNT(e.id) AS Total_Events,

    AVG(
        CASE
            WHEN e.date_start IS NOT NULL
             AND e.date_end IS NOT NULL
             AND e.date_end >= e.date_start
            THEN CAST(
                DATEDIFF(DAY, e.date_start, e.date_end) + 1
                AS DECIMAL(10,2)
            )
        END
    ) AS Average_Event_Duration_Days,

    MAX(
        CASE
            WHEN e.date_start IS NOT NULL
             AND e.date_end IS NOT NULL
             AND e.date_end >= e.date_start
            THEN DATEDIFF(DAY, e.date_start, e.date_end) + 1
        END
    ) AS Longest_Event_Duration_Days,

    SUM(COALESCE(e.deaths_civilians, 0))
        AS Total_Civilian_Deaths

FROM dbo.CONFLICTS AS c
LEFT JOIN dbo.DYADS AS d
    ON c.conflict_new_id = d.conflict_new_id
LEFT JOIN dbo.EVENTS AS e
    ON d.dyad_new_id = e.dyad_new_id
GROUP BY
    c.conflict_new_id,
    c.conflict_name;
GO

-- Test Conflict Duration View

SELECT *
FROM dbo.vw_Conflict_Duration
ORDER BY Conflict_Lifespan_Years DESC;
GO


-- VIEW 4: Civilian Risk Analysis

CREATE OR ALTER VIEW dbo.vw_Civilian_Risk
AS
SELECT
    co.region,
    cf.type_of_violence,
    COUNT(e.id) AS Total_Events,

    SUM(COALESCE(e.deaths_civilians, 0))
        AS Civilian_Deaths,

    SUM(COALESCE(e.deaths_a, 0))
        AS Side_A_Deaths,

    SUM(COALESCE(e.deaths_b, 0))
        AS Side_B_Deaths,

    SUM(COALESCE(e.deaths_unknown, 0))
        AS Unknown_Deaths,

    SUM(
        COALESCE(e.deaths_civilians, 0) +
        COALESCE(e.deaths_a, 0) +
        COALESCE(e.deaths_b, 0) +
        COALESCE(e.deaths_unknown, 0)
    ) AS Total_Deaths,

    CAST(
        100.0 * SUM(COALESCE(e.deaths_civilians, 0))
        /
        NULLIF(
            SUM(
                COALESCE(e.deaths_civilians, 0) +
                COALESCE(e.deaths_a, 0) +
                COALESCE(e.deaths_b, 0) +
                COALESCE(e.deaths_unknown, 0)
            ),
            0
        )
        AS DECIMAL(10,2)
    ) AS Civilian_Death_Percentage

FROM dbo.EVENTS AS e
INNER JOIN dbo.COUNTRIES AS co
    ON e.country_id = co.country_id
INNER JOIN dbo.DYADS AS d
    ON e.dyad_new_id = d.dyad_new_id
INNER JOIN dbo.CONFLICTS AS cf
    ON d.conflict_new_id = cf.conflict_new_id
GROUP BY
    co.region,
    cf.type_of_violence;
GO

-- Test Civilian Risk View

SELECT *
FROM dbo.vw_Civilian_Risk
ORDER BY Civilian_Death_Percentage DESC;
GO


/*==============================================================
    PART 2: CTE QUERIES
==============================================================*/


-- QUERY 1: Yearly Conflict Escalation
-- Compare yearly events and fatalities using LAG()
-- (fatalities use the "best" estimate, consistent with the rest of the script)

WITH Yearly_Stats AS
(
    SELECT
        year,
        COUNT(id) AS Total_Events,
        SUM(COALESCE(best, 0)) AS Total_Fatalities
    FROM dbo.EVENTS
    GROUP BY year
),

Yearly_Changes AS
(
    SELECT
        year,
        Total_Events,
        Total_Fatalities,

        LAG(Total_Events) OVER
            (ORDER BY year) AS Previous_Year_Events,

        LAG(Total_Fatalities) OVER
            (ORDER BY year) AS Previous_Year_Fatalities

    FROM Yearly_Stats
)

SELECT
    year,
    Total_Events,
    Previous_Year_Events,
    Total_Fatalities,
    Previous_Year_Fatalities,

    Total_Events - Previous_Year_Events
        AS Event_Change,

    Total_Fatalities - Previous_Year_Fatalities
        AS Fatality_Change,

    CASE
        WHEN Previous_Year_Events IS NULL
            THEN 'First Year (No Comparison)'

        WHEN Total_Events > Previous_Year_Events * 1.20
         AND Total_Fatalities > Previous_Year_Fatalities * 1.20
            THEN 'Major Event & Fatality Escalation'

        WHEN Total_Events > Previous_Year_Events * 1.20
            THEN 'Major Event Escalation'

        WHEN Total_Fatalities > Previous_Year_Fatalities * 1.20
            THEN 'Major Fatality Escalation'

        ELSE 'Normal'
    END AS Escalation_Status

FROM Yearly_Changes
ORDER BY year;
GO


-- QUERY 2: Top 10 Conflicts by Duration (within each category)
-- Classify conflicts and rank them within each category

WITH Conflict_Analysis AS
(
    SELECT
        conflict_new_id,
        conflict_name,
        First_Year,
        Last_Year,
        Conflict_Lifespan_Years,
        Active_Years,
        Total_Events,
        Average_Event_Duration_Days,
        Longest_Event_Duration_Days,
        Total_Civilian_Deaths,

        CASE
            WHEN Conflict_Lifespan_Years >= 20
                THEN 'Long-Term Conflict'

            WHEN Conflict_Lifespan_Years >= 5
                THEN 'Medium-Term Conflict'

            ELSE 'Short-Term Conflict'
        END AS Conflict_Category

    FROM dbo.vw_Conflict_Duration
    WHERE Total_Events > 0
),

Ranked_Conflicts AS
(
    SELECT
        *,

        ROW_NUMBER() OVER
        (
            PARTITION BY Conflict_Category
            ORDER BY
                Conflict_Lifespan_Years DESC,
                Active_Years DESC,
                Total_Events DESC,
                conflict_name
        ) AS Conflict_Rank

    FROM Conflict_Analysis
)

SELECT *
FROM Ranked_Conflicts
WHERE Conflict_Rank <= 10
ORDER BY
    Conflict_Category,
    Conflict_Rank;
GO


-- QUERY 3: Monthly Conflict Analysis
-- Identify the months with the highest conflict activity

WITH Monthly_Stats AS
(
    SELECT
        MONTH(date_start) AS Conflict_Month,
        DATENAME(MONTH, date_start) AS Month_Name,
        COUNT(id) AS Total_Events,
        SUM(COALESCE(best, 0)) AS Total_Fatalities,

        AVG(
            CAST(COALESCE(best, 0) AS DECIMAL(10,2))
        ) AS Average_Fatalities_Per_Event

    FROM dbo.EVENTS
    WHERE date_start IS NOT NULL
    GROUP BY
        MONTH(date_start),
        DATENAME(MONTH, date_start)
),

Monthly_Ranking AS
(
    SELECT
        *,

        RANK() OVER
            (ORDER BY Total_Events DESC) AS Events_Rank,

        RANK() OVER
            (ORDER BY Total_Fatalities DESC) AS Fatalities_Rank

    FROM Monthly_Stats
)

SELECT *
FROM Monthly_Ranking
ORDER BY Conflict_Month;
GO


-- QUERY 4: Activity Level Comparison
-- Compare events and fatalities by active_year

WITH Activity_Stats AS
(
    SELECT
        active_year,
        COUNT(id) AS Total_Events,
        COUNT(DISTINCT year) AS Total_Years,
        COUNT(DISTINCT dyad_new_id) AS Total_Dyads,
        SUM(COALESCE(best, 0)) AS Total_Fatalities,

        AVG(
            CAST(COALESCE(best, 0) AS DECIMAL(10,2))
        ) AS Average_Fatalities_Per_Event

    FROM dbo.EVENTS
    GROUP BY active_year
),

Activity_Comparison AS
(
    SELECT
        *,

        RANK() OVER
            (ORDER BY Total_Events DESC) AS Events_Rank,

        RANK() OVER
            (ORDER BY Total_Fatalities DESC) AS Fatalities_Rank

    FROM Activity_Stats
)

SELECT *
FROM Activity_Comparison
ORDER BY active_year;
GO


-- QUERY 5: Top 10 Countries by Conflict Events
-- Calculate country rankings and global percentages

WITH Country_Stats AS
(
    SELECT
        c.country_id,
        c.country,
        c.region,
        COUNT(e.id) AS Total_Events,
        SUM(COALESCE(e.best, 0)) AS Total_Fatalities

    FROM dbo.COUNTRIES AS c
    INNER JOIN dbo.EVENTS AS e
        ON c.country_id = e.country_id

    GROUP BY
        c.country_id,
        c.country,
        c.region
),

Country_Ranking AS
(
    SELECT
        *,

        ROW_NUMBER() OVER
            (ORDER BY Total_Events DESC, country) AS Events_Rank,

        RANK() OVER
            (ORDER BY Total_Fatalities DESC) AS Fatalities_Rank,

        SUM(Total_Events) OVER () AS Global_Events,

        SUM(Total_Fatalities) OVER () AS Global_Fatalities

    FROM Country_Stats
),

Top_Countries AS
(
    SELECT
        *,

        SUM(Total_Events) OVER
        (
            ORDER BY Events_Rank
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS Cumulative_Events,

        SUM(Total_Fatalities) OVER
        (
            ORDER BY Events_Rank
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS Cumulative_Fatalities

    FROM Country_Ranking
)

SELECT
    country,
    region,
    Total_Events,
    Total_Fatalities,
    Events_Rank,
    Fatalities_Rank,

    CAST(
        100.0 * Total_Events / NULLIF(Global_Events, 0)
        AS DECIMAL(10,2)
    ) AS Events_Percentage,

    CAST(
        100.0 * Total_Fatalities / NULLIF(Global_Fatalities, 0)
        AS DECIMAL(10,2)
    ) AS Fatalities_Percentage,

    CAST(
        100.0 * Cumulative_Events / NULLIF(Global_Events, 0)
        AS DECIMAL(10,2)
    ) AS Cumulative_Events_Percentage

FROM Top_Countries
WHERE Events_Rank <= 10
ORDER BY Events_Rank;
GO


-- QUERY 6: Top 3 Most Affected Provinces per Country
-- Rank administrative areas based on total conflict events

WITH Province_Stats AS
(
    SELECT
        c.country,
        e.adm_1 AS Province,
        COUNT(e.id) AS Total_Events,
        SUM(COALESCE(e.best, 0)) AS Total_Fatalities

    FROM dbo.EVENTS AS e
    INNER JOIN dbo.COUNTRIES AS c
        ON e.country_id = c.country_id

    WHERE e.adm_1 IS NOT NULL
      AND LTRIM(RTRIM(e.adm_1)) <> ''

    GROUP BY
        c.country,
        e.adm_1
),

Province_Ranking AS
(
    SELECT
        *,

        ROW_NUMBER() OVER
        (
            PARTITION BY country
            ORDER BY Total_Events DESC, Province
        ) AS Province_Rank

    FROM Province_Stats
)

SELECT
    country,
    Province,
    Total_Events,
    Total_Fatalities,
    Province_Rank

FROM Province_Ranking
WHERE Province_Rank <= 3
ORDER BY country, Province_Rank;
GO


-- QUERY 7: Regional Conflict Trends Over Time
-- Compare conflict activity across regions and time periods
-- (Events_Per_Year makes periods of different lengths comparable)

WITH Event_Periods AS
(
    SELECT
        c.region,
        e.year,
        e.id,
        e.best,

        CASE
            WHEN e.year BETWEEN 1989 AND 1999
                THEN '1989-1999'

            WHEN e.year BETWEEN 2000 AND 2009
                THEN '2000-2009'

            WHEN e.year BETWEEN 2010 AND 2019
                THEN '2010-2019'

            WHEN e.year BETWEEN 2020 AND 2025
                THEN '2020-2025'
        END AS Time_Period

    FROM dbo.EVENTS AS e
    INNER JOIN dbo.COUNTRIES AS c
        ON e.country_id = c.country_id

    WHERE e.year BETWEEN 1989 AND 2025
),

Regional_Periods AS
(
    SELECT
        region,
        Time_Period,
        COUNT(id) AS Total_Events,
        SUM(COALESCE(best, 0)) AS Total_Fatalities

    FROM Event_Periods

    GROUP BY
        region,
        Time_Period
),

Period_Years AS
(
    SELECT
        Time_Period,
        COUNT(DISTINCT year) AS Years_In_Data

    FROM Event_Periods

    GROUP BY Time_Period
),

Regional_Ranking AS
(
    SELECT
        r.region,
        r.Time_Period,
        r.Total_Events,
        r.Total_Fatalities,
        p.Years_In_Data,

        CAST(
            1.0 * r.Total_Events / NULLIF(p.Years_In_Data, 0)
            AS DECIMAL(12,2)
        ) AS Events_Per_Year,

        RANK() OVER
        (
            PARTITION BY r.Time_Period
            ORDER BY r.Total_Events DESC
        ) AS Events_Rank,

        RANK() OVER
        (
            PARTITION BY r.Time_Period
            ORDER BY r.Total_Fatalities DESC
        ) AS Fatalities_Rank

    FROM Regional_Periods AS r
    INNER JOIN Period_Years AS p
        ON r.Time_Period = p.Time_Period
)

SELECT *
FROM Regional_Ranking
ORDER BY
    Time_Period,
    Events_Rank;
GO


/*==============================================================
    PART 3: STORED PROCEDURES
==============================================================*/


-- PROCEDURE 1: Full Country Report
-- Returns general, yearly, and administrative area statistics

CREATE OR ALTER PROCEDURE dbo.usp_Country_Full_Report
    @CountryName NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. General Country Summary

    SELECT
        c.country,
        c.region,
        COUNT(e.id) AS Total_Events,
        COUNT(DISTINCT d.conflict_new_id) AS Total_Conflicts,
        MIN(e.year) AS First_Conflict_Year,
        MAX(e.year) AS Last_Conflict_Year,
        SUM(COALESCE(e.best, 0)) AS Total_Fatalities,
        SUM(COALESCE(e.deaths_civilians, 0)) AS Civilian_Deaths

    FROM dbo.COUNTRIES AS c
    LEFT JOIN dbo.EVENTS AS e
        ON c.country_id = e.country_id
    LEFT JOIN dbo.DYADS AS d
        ON e.dyad_new_id = d.dyad_new_id

    WHERE c.country = @CountryName

    GROUP BY
        c.country,
        c.region;


    -- 2. Yearly Statistics

    SELECT
        e.year,
        COUNT(e.id) AS Total_Events,
        SUM(COALESCE(e.best, 0)) AS Total_Fatalities,
        SUM(COALESCE(e.deaths_civilians, 0)) AS Civilian_Deaths

    FROM dbo.COUNTRIES AS c
    INNER JOIN dbo.EVENTS AS e
        ON c.country_id = e.country_id

    WHERE c.country = @CountryName

    GROUP BY e.year
    ORDER BY e.year;


    -- 3. Most Affected Administrative Areas

    SELECT TOP 10
        e.adm_1 AS Administrative_Area,
        COUNT(e.id) AS Total_Events,
        SUM(COALESCE(e.best, 0)) AS Total_Fatalities

    FROM dbo.COUNTRIES AS c
    INNER JOIN dbo.EVENTS AS e
        ON c.country_id = e.country_id

    WHERE c.country = @CountryName
      AND e.adm_1 IS NOT NULL
      AND LTRIM(RTRIM(e.adm_1)) <> ''

    GROUP BY e.adm_1
    ORDER BY Total_Events DESC;

END;
GO

-- Execute Country Report Procedure

EXEC dbo.usp_Country_Full_Report
    @CountryName = 'Syria';
GO


-- PROCEDURE 2: Conflict Report
-- Returns general conflict statistics and yearly breakdown
-- Use @ConflictName (as before) OR @ConflictID (safer if names repeat)

CREATE OR ALTER PROCEDURE dbo.usp_Conflict_Report
    @ConflictName NVARCHAR(255) = NULL,
    @ConflictID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. General Conflict Summary

    SELECT
        c.conflict_name,
        COUNT(e.id) AS Total_Events,
        COUNT(DISTINCT e.country_id) AS Countries_Count,
        MIN(e.year) AS First_Year,
        MAX(e.year) AS Last_Year,
        SUM(COALESCE(e.best, 0)) AS Total_Fatalities,
        SUM(COALESCE(e.deaths_civilians, 0)) AS Civilian_Deaths,
        SUM(COALESCE(e.deaths_a, 0)) AS Side_A_Deaths,
        SUM(COALESCE(e.deaths_b, 0)) AS Side_B_Deaths,
        SUM(COALESCE(e.deaths_unknown, 0)) AS Unknown_Deaths

    FROM dbo.CONFLICTS AS c
    INNER JOIN dbo.DYADS AS d
        ON c.conflict_new_id = d.conflict_new_id
    INNER JOIN dbo.EVENTS AS e
        ON d.dyad_new_id = e.dyad_new_id

    WHERE (@ConflictID IS NOT NULL AND c.conflict_new_id = @ConflictID)
       OR (@ConflictID IS NULL AND c.conflict_name = @ConflictName)

    GROUP BY
        c.conflict_new_id,
        c.conflict_name;


    -- 2. Yearly Breakdown

    SELECT
        e.year,
        COUNT(e.id) AS Total_Events,
        SUM(COALESCE(e.best, 0)) AS Total_Fatalities

    FROM dbo.CONFLICTS AS c
    INNER JOIN dbo.DYADS AS d
        ON c.conflict_new_id = d.conflict_new_id
    INNER JOIN dbo.EVENTS AS e
        ON d.dyad_new_id = e.dyad_new_id

    WHERE (@ConflictID IS NOT NULL AND c.conflict_new_id = @ConflictID)
       OR (@ConflictID IS NULL AND c.conflict_name = @ConflictName)

    GROUP BY e.year
    ORDER BY e.year;

END;
GO

-- Execute Conflict Report Procedure

EXEC dbo.usp_Conflict_Report
    @ConflictName = 'Afghanistan: Government';
GO


/*==============================================================
    PART 4: SUBQUERY
==============================================================*/


-- Find countries with above-average conflict events
-- (average is cast to DECIMAL so it is not truncated to an integer)

SELECT
    c.country,
    COUNT(e.id) AS Total_Events

FROM dbo.COUNTRIES AS c
INNER JOIN dbo.EVENTS AS e
    ON c.country_id = e.country_id

GROUP BY c.country

HAVING COUNT(e.id) >
(
    SELECT AVG(CAST(Country_Events AS DECIMAL(18,2)))
    FROM
    (
        SELECT
            COUNT(e2.id) AS Country_Events

        FROM dbo.COUNTRIES AS c2
        LEFT JOIN dbo.EVENTS AS e2
            ON c2.country_id = e2.country_id

        GROUP BY c2.country_id

    ) AS Country_Averages
)

ORDER BY Total_Events DESC;
GO


/*==============================================================
    PART 5: PERFORMANCE & INDEXING
    Read the results in the "Messages" tab (logical reads, CPU time).
    Run on a test server only if you enable the optional cache lines.
==============================================================*/

-- Make sure the test index does not exist before starting
DROP INDEX IF EXISTS IX_EVENTS_Year ON dbo.EVENTS;
GO

-- Optional (TEST SERVER ONLY): clear cache for a fair comparison
-- CHECKPOINT;
-- DBCC DROPCLEANBUFFERS;


-- STEP 1: Measure Query Performance Before Indexing

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    c.country,
    COUNT(e.id) AS Total_Events,
    SUM(COALESCE(e.best, 0)) AS Total_Fatalities

FROM dbo.COUNTRIES AS c
INNER JOIN dbo.EVENTS AS e
    ON c.country_id = e.country_id

WHERE e.year BETWEEN 2015 AND 2025

GROUP BY c.country
ORDER BY Total_Events DESC;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO


-- STEP 2: Create Nonclustered Index
-- (INCLUDE has only the columns the query actually uses)

CREATE NONCLUSTERED INDEX IX_EVENTS_Year
ON dbo.EVENTS (year)
INCLUDE
(
    country_id,
    best
);
GO


-- STEP 3: Measure Query Performance After Indexing

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    c.country,
    COUNT(e.id) AS Total_Events,
    SUM(COALESCE(e.best, 0)) AS Total_Fatalities

FROM dbo.COUNTRIES AS c
INNER JOIN dbo.EVENTS AS e
    ON c.country_id = e.country_id

WHERE e.year BETWEEN 2015 AND 2025

GROUP BY c.country
ORDER BY Total_Events DESC;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO


-- STEP 4: Drop Index for Comparison

DROP INDEX IX_EVENTS_Year
ON dbo.EVENTS;
GO


-- STEP 5: Run Query Without Index Again

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    c.country,
    COUNT(e.id) AS Total_Events,
    SUM(COALESCE(e.best, 0)) AS Total_Fatalities

FROM dbo.COUNTRIES AS c
INNER JOIN dbo.EVENTS AS e
    ON c.country_id = e.country_id

WHERE e.year BETWEEN 2015 AND 2025

GROUP BY c.country
ORDER BY Total_Events DESC;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO


-- STEP 6: Recreate Index

CREATE NONCLUSTERED INDEX IX_EVENTS_Year
ON dbo.EVENTS (year)
INCLUDE
(
    country_id,
    best
);
GO


-- STEP 7: Final Performance Test

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    c.country,
    COUNT(e.id) AS Total_Events,
    SUM(COALESCE(e.best, 0)) AS Total_Fatalities

FROM dbo.COUNTRIES AS c
INNER JOIN dbo.EVENTS AS e
    ON c.country_id = e.country_id

WHERE e.year BETWEEN 2015 AND 2025

GROUP BY c.country
ORDER BY Total_Events DESC;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO


/*==============================================================
    PART 6: EXTRA INDEXES ON FOREIGN KEYS
    (SQL Server does not index foreign keys automatically.
     Created after the performance test so it does not affect it.)
==============================================================*/

CREATE NONCLUSTERED INDEX IX_EVENTS_country
ON dbo.EVENTS (country_id);

CREATE NONCLUSTERED INDEX IX_EVENTS_dyad
ON dbo.EVENTS (dyad_new_id);

CREATE NONCLUSTERED INDEX IX_DYADS_conflict
ON dbo.DYADS (conflict_new_id);
GO


/*==============================================================
    END OF SCRIPT 02 - ANALYTICAL LAYER
==============================================================*/
