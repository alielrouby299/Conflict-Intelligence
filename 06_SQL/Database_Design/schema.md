# Data Dictionary

Database: **Conflict_Analysis** · SQL Server · source table `dbo.GED_Cleaned_Data`

Five tables. Surrogate keys (`*_new_id`, `country_id`, `id`) are generated during the load; the `*_dset_id` columns keep the original dataset identifiers so every row can be traced back to the source.

---

## CONFLICTS — 1,581 rows

| Column | Type | Key | Description |
|---|---|---|---|
| `conflict_new_id` | INT | PK | Surrogate key for the conflict |
| `conflict_dset_id` | INT | | Identifier in the original dataset |
| `conflict_name` | NVARCHAR(255) | | Name of the conflict |
| `type_of_violence` | INT | | 1 state-based, 2 non-state, 3 one-sided |

---

## ACTORS — 1,689 rows

| Column | Type | Key | Description |
|---|---|---|---|
| `actor_new_id` | INT | PK | Surrogate key for the actor |
| `actor_name` | NVARCHAR(255) | | Name of the party involved in the conflict |

---

## COUNTRIES — 126 rows

| Column | Type | Key | Description |
|---|---|---|---|
| `country_id` | INT | PK | Surrogate key for the country |
| `country` | NVARCHAR(255) | | Country name |
| `region` | NVARCHAR(255) | | Geographical region (Africa, Americas, Asia, Europe, Middle East) |

---

## DYADS — 1,838 rows

| Column | Type | Key | Description |
|---|---|---|---|
| `dyad_new_id` | INT | PK | Surrogate key for the dyad |
| `dyad_dset_id` | INT | | Identifier in the original dataset |
| `dyad_name` | NVARCHAR(255) | | The two sides, e.g. "Government of X - Civilians" |
| `conflict_new_id` | INT | FK → CONFLICTS | The conflict this dyad belongs to |
| `side_a_dset_id` | INT | | Side A identifier in the original dataset |
| `side_a_new_id` | INT | FK → ACTORS | Side A actor |
| `side_b_dset_id` | INT | | Side B identifier in the original dataset |
| `side_b_new_id` | INT | FK → ACTORS | Side B actor |

---

## EVENTS — 417,968 rows

| Column | Type | Key | Description |
|---|---|---|---|
| `id` | INT | PK | Surrogate key for the event |
| `relid` | NVARCHAR(255) | UQ | Event identifier in the original dataset |
| `year` | INT | | Year of the event |
| `active_year` | BIT | | Whether the event falls in an active year of the conflict |
| `code_status` | NVARCHAR(255) | | Coding status of the record |
| `dyad_new_id` | INT | FK → DYADS | The dyad involved |
| `country_id` | INT | FK → COUNTRIES | The country where the event occurred |
| `number_of_sources` | INT | | How many sources reported the event |
| `source_article` | NVARCHAR(MAX) | | Source article |
| `source_office` | NVARCHAR(MAX) | | Reporting office |
| `source_date` | NVARCHAR(MAX) | | Date of the source report |
| `source_headline` | NVARCHAR(MAX) | | Source headline |
| `source_original` | NVARCHAR(MAX) | | Original source text |
| `where_prec` | INT | | Precision of the recorded location |
| `where_coordinates` | NVARCHAR(255) | | Coordinates as recorded in the source |
| `where_description` | NVARCHAR(MAX) | | Free-text location description |
| `adm_1` | NVARCHAR(255) | | First-level administrative area (province / oblast / governorate) |
| `adm_2` | NVARCHAR(255) | | Second-level administrative area |
| `latitude` | DECIMAL(9,6) | | Latitude, converted with TRY_CONVERT |
| `longitude` | DECIMAL(10,6) | | Longitude, converted with TRY_CONVERT |
| `geom_wkt` | NVARCHAR(MAX) | | Geometry in WKT format |
| `deaths_a` | INT | | Deaths on side A |
| `deaths_b` | INT | | Deaths on side B |
| `deaths_civilians` | INT | | Civilian deaths |
| `deaths_unknown` | INT | | Deaths of unknown affiliation |
| `best` | INT | | Best (most reliable) death estimate — used for all totals |
| `high` | INT | | High estimate |
| `low` | INT | | Low estimate |
| `date_start` | DATE | | Start date of the event |
| `date_end` | DATE | | End date of the event |

---

## Relationships

| From | To | Column |
|---|---|---|
| CONFLICTS | DYADS | `conflict_new_id` |
| ACTORS | DYADS | `side_a_new_id`, `side_b_new_id` |
| DYADS | EVENTS | `dyad_new_id` |
| COUNTRIES | EVENTS | `country_id` |

Five foreign keys are registered in the database. Every row that breaks one of these links is rejected by the engine, which is what the integrity checks in the documentation confirm.
