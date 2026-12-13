# Conflict Analysis Database Project

A relational database built in **Microsoft SQL Server** to store, validate and analyse armed-conflict data from the **UCDP Georeferenced Event Dataset (GED)**.

The source is a single flat table, `GED_Cleaned_Data`. It is normalised into five related tables so that every entity is stored once and analytical queries join only what they need.

| | |
|---|---|
| **Events** | 417,968 |
| **Period** | 1989 – 2025 |
| **Countries** | 126 |
| **Conflicts** | 1,581 |
| **Dyads** | 1,838 |
| **Actors** | 1,689 |
| **Total deaths (best estimate)** | 4,257,891 |
| **Civilian deaths** | 1,570,458 |

---

## Repository structure

```
02_SQL/
│
├── README.md                                  ← this file
│
├── Database_Design/                           ← the schema
│   ├── erd_full.png                           ERD: five tables, every column, every relationship
│   ├── erd_overview.png                       simplified ERD for the report
│   └── schema.md                              data dictionary: every table, column and key
│
├── Scripts/                                   ← all executable SQL
│   ├── 01_build_and_load_conflict_database.sql   tables, keys, data load, validation
│   └── 02_analytical_queries_and_performance.sql views, CTE queries, procedures, subquery, indexing
│
├── Documentation/                             ← the written report
│   ├── Conflict_Analysis_SQL_Documentation.docx  full report, all figures in place
│   └── Conflict_Analysis_All_Figures.docx        every figure on its own page
│
└── Screenshots/                               ← the evidence
    ├── Conflict_Analysis_Exhibits/             the analytical figures used in the report
    └── Conflict_Analysis_Screenshots/          the original SSMS screenshots of every result
```

---

## Requirements

- Microsoft SQL Server (2019 or later; Express is sufficient)
- SQL Server Management Studio (SSMS)
- A database named `Conflict_Analysis`
- The source table `GED_Cleaned_Data` loaded from the original dataset

---

## How to run

1. Create an empty database named `Conflict_Analysis`.
2. Open `Scripts/01_build_and_load_conflict_database.sql` and run it from the top. It creates the five tables with their primary keys and foreign keys, loads `GED_Cleaned_Data` into them, and then runs the validation block: row counts, orphan checks with `LEFT JOIN`, and reconciliation of totals before and after the joins. All seven checks must return zero.
3. Open `Scripts/02_analytical_queries_and_performance.sql` and run it section by section:
   - the four views,
   - the seven CTE queries,
   - the two stored procedures,
   - the subquery,
   - the indexing test with `SET STATISTICS IO ON` and `SET STATISTICS TIME ON`.
4. To reproduce the performance measurement, run the 2015–2025 query before creating the index, record logical reads and execution time, create `IX_EVENTS_Year`, then run the same query again and compare.

```sql
EXEC dbo.usp_Country_Full_Report @CountryName = 'Syria';
EXEC dbo.usp_Conflict_Report     @ConflictName = 'Afghanistan: Government';
```

---

## Database objects

### Tables

| Table | Rows | Purpose |
|---|---|---|
| `CONFLICTS` | 1,581 | One row per conflict: name, dataset id, type of violence |
| `ACTORS` | 1,689 | The parties involved in conflicts |
| `COUNTRIES` | 126 | Country and geographical region |
| `DYADS` | 1,838 | The two sides of a conflict, linked to the conflict and to the actors |
| `EVENTS` | 417,968 | One row per conflict event: date, location, source, casualties |

Full column-level detail is in `Database_Design/schema.md`.

### Views

| View | Returns |
|---|---|
| `vw_Country_Summary` | Events, first year, last year and distinct dyads per country |
| `vw_Yearly_Conflict_Summary` | Events, conflicts, countries and deaths per year |
| `vw_Conflict_Duration` | Time span, active years, event duration and civilian deaths per conflict |
| `vw_Civilian_Risk` | Civilian deaths as a share of total deaths, by region and violence type |

### Stored procedures

| Procedure | Parameter | Returns |
|---|---|---|
| `usp_Country_Full_Report` | `@CountryName NVARCHAR(255)` | Summary, yearly statistics and worst-affected areas for one country |
| `usp_Conflict_Report` | `@ConflictName NVARCHAR(255)` | Conflict summary and yearly activity for one conflict |

### Index

| Index | Table | Columns |
|---|---|---|
| `IX_EVENTS_Year` | `EVENTS` | key: `year`; included: `country_id`, `dyad_new_id`, `best`, `deaths_civilians` |

---

## Key results

- **The data is highly concentrated.** The top ten countries hold **65% of all events but only 42% of all deaths**, so event volume and lethality are not the same measure. Syria alone is one event in five.
- **24 of the 126 countries sit above the average event count**, and between them they hold **85% of the whole dataset** (354,628 of 417,968 events).
- **The longest conflicts are not the deadliest.** All ten of the longest-running conflicts span the full 37 years, yet Israel: Palestine is only second by event count and first by civilian deaths, at 32,981.
- **Fighting is concentrated in a few provinces.** Donetsk oblast records 20,282 events and 137,146 deaths; the Gaza Strip has the highest death rate, roughly seven deaths per recorded event.
- **One-sided violence is almost entirely civilian.** Civilian deaths are 94–99% of all recorded deaths in every region for violence type 3, against 7–10% for state-based and non-state conflict.

---

## Documentation

The full written report is `Documentation/Conflict_Analysis_SQL_Documentation.docx`. It covers the design, the relationships, the data insertion and validation, every analytical object, the performance test, and the findings above, with every figure in place.

`Documentation/Conflict_Analysis_All_Figures.docx` is the same set of figures, one per page, for quick review or printing.

---

## Notes

- Indexing does not improve every query. The index was measured with `SET STATISTICS IO ON` and `SET STATISTICS TIME ON`, and its effect should always be confirmed against the execution plan rather than assumed.
- The `*_dset_id` columns keep the original dataset identifiers, so every row in the normalised tables can be traced back to `GED_Cleaned_Data`.
