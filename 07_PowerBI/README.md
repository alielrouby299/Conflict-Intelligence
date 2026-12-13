# Conflict Intelligence: Power BI Project

A Power BI analysis of the UCDP Georeferenced Event Dataset (GED), Global v26.1. The work runs from the raw event file, through a relational database design and a star-schema semantic model with a 45-measure DAX layer, to a six-page interactive report. Every page of the report reproduces the same headline figures: 417,968 events, 4,257,891 deaths on the best estimate, 126 countries and 1,581 conflicts.

## 1. Project at a glance

| Item | Value |
| --- | --- |
| Source file | `GEDEvent_v26_1.csv`, UCDP GED Global v26.1 |
| Event records | 417,968 (418K on the report cards) |
| Period covered | 1989 to 2025, 37 years |
| Deaths, best estimate | 4,257,891 (4.26M on the report cards) |
| Countries and conflicts | 126 countries, 1,581 conflicts |
| Relational design | 5 tables: COUNTRIES, CONFLICTS, ACTORS, DYADS, EVENTS |
| Semantic model | 11 tables: 1 fact, 6 dimensions, measures table, 3 field parameters |
| Relationships | 6, all one-to-many with single cross-filter direction |
| DAX objects | 1 calculated table, 4 calculated columns, 45 measures, 3 field parameters |
| Report | 6 pages, branded CONFLIX |

## 2. Documents in this delivery

The three project documents ship as `.docx` and `.pdf`, named `Conflict_Intelligence_01_...`, `02_...` and `03_...`.

| Document | What it covers |
| --- | --- |
| 01 Database Design | ER diagram, logical and physical schema, constraints and indexes, load and validation steps |
| 02 Data Model and Base DAX | Semantic model, relationships, Calendar table, calculated columns, 19 base measures |
| 03 Advanced DAX and Parameters | 3 field parameters, 2 further calculated columns, 26 advanced measures |
| README | This overview, in Markdown and PDF |

The two DAX documents use the table names of the model, so every formula can be pasted without renaming anything.

## 3. Data source

UCDP GED records individual violent events, one row per event, with the location, the dates, three fatality estimates (low, best, high) and the source references behind each record. The project uses the best estimate for every headline death figure, and the low and high estimates for the uncertainty range on the Fatality Distribution page.

The supplied file is the global release 26.1: 417,968 records over 49 columns, covering 1989 to 2025 across 126 countries and 1,581 conflicts. A cleaned copy of that file feeds the model's fact table.

Dataset and codebook: <https://ucdp.uu.se/downloads/>

## 4. Data model

The model is a star schema with a small snowflake on the conflict side. `GED_Cleaned_Data` is the fact table; `DimCountries`, `Calendar` and `DimDyads` connect to it directly, and `DimConflicts`, `DimActorA` and `DimActorB` hang off `DimDyads`.

| Table | Type | Grain and key columns |
| --- | --- | --- |
| `GED_Cleaned_Data` | Fact | One row per event: `id`, `country_id`, `dyad_new_id`, dates, death counts |
| `DimCountries` | Dimension | `country_id`, `country`, `region` |
| `Calendar` | Date table (DAX) | `Date`, `Month`, `Month Number`, `Quarter`, `Period 5Y`. Marked as the model's date table |
| `DimDyads` | Dimension | `dyad_new_id`, the two opposing sides, `conflict_new_id` |
| `DimConflicts` | Dimension | `conflict_new_id`, `conflict_name`, `type_of_violence` |
| `DimActorA`, `DimActorB` | Dimensions | One actor list split by role: `side_a_new_id` and `side_b_new_id` |
| `_Measures` | Measures | Empty table that holds all 45 measures |
| 3 field parameters | Parameters | `Actor Metric`, `Metric`, `Season Metric` switch the measure in a visual |

| One side | Many side | Join column |
| --- | --- | --- |
| `DimCountries` | `GED_Cleaned_Data` | `country_id` |
| `Calendar` | `GED_Cleaned_Data` | `Date` = `date_start` |
| `DimDyads` | `GED_Cleaned_Data` | `dyad_new_id` |
| `DimConflicts` | `DimDyads` | `conflict_new_id` |
| `DimActorA` | `DimDyads` | `side_a_new_id` |
| `DimActorB` | `DimDyads` | `side_b_new_id` |

Three things follow from this design and hold for every page:

- Filters flow one way, from the dimension to the fact table. Measures that count dimension members, `Total Conflicts` and `Total Regions`, open the relationship with `CROSSFILTER` inside the measure.
- `Calendar` is related to `date_start` only, so all time intelligence is based on the start date of an event. Use `Calendar` columns on axes and slicers, not the dates in the fact table.
- `DimActorA` and `DimActorB` are two views of one actor list. The database design keeps a single ACTORS table; the split is a model choice, which is why the actor count unions both tables.

## 5. From the source file to the model

The relational layer loads the file in stages, so the raw record is never lost:

- Load all 49 source columns into a staging table unchanged, and keep the original file for audit.
- Fill the dimensions from distinct values: COUNTRIES, CONFLICTS, ACTORS (the union of the two actor sides), then DYADS.
- Check that each `conflict_new_id` carries one conflict name and one type of violence, and that each actor id carries one name, before the load relies on it.
- Check that every `dyad_new_id` and `country_id` in EVENTS resolves to its parent row.
- Keep missing optional source fields as NULL rather than filling them in.

## 6. DAX layer

- **Calendar** is a calculated table of continuous dates from 1 January 1989 to 31 December 2025, with `Year`, `Quarter`, `Month Number` and `Month`.
- **Four calculated columns:** `Violence Type` in `DimConflicts` (1 State-based, 2 Non-state, 3 One-sided), `Death Category` and `Fatality Band` in the fact table, and `Period 5Y` in `Calendar` (five-year buckets from 1989-1993 to 2024-2025).
- **19 base measures:** core counts, averages, the death breakdown, and time intelligence (previous year, year-over-year growth, cumulative deaths).
- **26 advanced measures:** conflict scope and duration (`Total Actors`, `Cross-border Conflicts`, `Conflict Lifespan (Years)`), severity and concentration shares (top 5 and top 10 countries, mass-casualty and low-severity shares, median deaths), and dynamic labels that name the top country, region, dyad, actor, conflict or month in the current selection.
- **3 field parameters** built with `NAMEOF`, so a visual switches measure without duplicating charts.

## 7. Report pages

One navigation strip and one filter bar (Violence Type, Region, Year, with a Reset button) run across all six pages.

| Page | The question it answers | Figures on the cards |
| --- | --- | --- |
| Overview | How much conflict, and is it getting worse? | 418K events, 4.26M deaths, 126 countries, 1.58K conflicts |
| Geography | Where the deaths concentrate | Rwanda top country by deaths, Africa top region, top 5 countries hold 56.5% of deaths, top 10 countries hold 65% of events and 73% of deaths |
| Violence and Civilians | Who dies, and in what kind of violence | civilian share 36.88%, 1.6M civilian deaths, 1M side A, 914.6K side B, 702.6K unknown |
| Actors and Dyads | Which actors and dyads carry the fighting | 1.8K dyads, Government of Syria top actor by events, 282 cross-border conflicts, 2.7K average deaths per conflict |
| Time Patterns | When events happen, and how long conflicts last | longest conflict Sudan: Government at 37.0 years, peak month May, 37 years covered, average conflict lifespan 7.45 years |
| Fatality Distribution | How lethal a single event is | median 2 deaths per event, mean 10.2, largest single event 121.8K deaths, 3K mass-casualty events, 80.7% of events with 5 deaths or fewer |

Reading the numbers together:

- The median event kills 2 people while the mean is 10.2, and 80.7% of events kill 5 people or fewer. Deaths are carried by a small number of very large events.
- Deaths are more concentrated than events: the top 10 countries hold 73% of deaths against 65% of events.
- Civilians account for 36.88% of recorded deaths, close to one in three.

## 8. Opening the report

1. Open the report file in Power BI Desktop. The connection details are not part of this documentation, so check the data source settings before the first refresh.
2. `Calendar` is already marked as the model's date table, with `Month` sorted by `Month Number`. Keep that setting: the time intelligence measures depend on it.
3. Use the `Metric`, `Actor Metric` and `Season Metric` slicers to switch the measure inside a visual.
4. Take slicer and axis fields from the dimension tables, for example `DimCountries[region]`, not from the duplicate columns in the fact table.
5. All measures live in `_Measures`, so a new measure goes there too.

## 9. Points to verify

- **Death Category against mass-casualty.** `Death Category` tops out at 100+ deaths, while the mass-casualty measures use more than 100 deaths. A 100-death event sits in the top band there and is not mass-casualty here. Align the two boundaries before quoting either number.
- **Active Events** assumes that `active_year = 1` means an active conflict-year.
- **Period 5Y** hard-codes 1989 and 2025; update both if the dataset range changes.
- **Total Actors** reads `DimActorA` and `DimActorB` directly, so a year or fact-table filter may not reduce it. Test it with a year slicer.
- **Countries in Scope** uses the same definition as `Total Countries` and does not divide by conflict.
- **Top 5 and Top 10 shares, and Cumulative Deaths Share,** clear the country filter only, so region, year and violence-type slicers still move the denominator.
- **Peak Month (Events)** works on the twelve month labels, so it is the seasonal peak across all years unless the page is filtered to one year.
- **Rounded card values.** The cards show 418K, 4.26M, 1.58K and 1.8K. The exact source figures are 417,968 events, 4,257,891 deaths and 1,581 conflicts; the exact dyad count is not documented.
- **Cleaning steps.** The transformation from the 49-column source file to the model's fact table is not documented in this delivery.
- **Execution status.** The DAX was reviewed against the model design, not run in Power BI Desktop. If a card moves after a formula is pasted, check that measure first.

## 10. References

- Uppsala Conflict Data Program (UCDP). UCDP Georeferenced Event Dataset (GED), Global version 26.1, and accompanying codebook.
- UCDP Dataset Download Center: <https://ucdp.uu.se/downloads/>
