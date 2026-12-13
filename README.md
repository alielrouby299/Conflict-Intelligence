# Conflict Intelligence

**Breaking war down into individual events: 417,968 events, 126 countries, 1989 to 2025.**

![Python](https://img.shields.io/badge/Python-3-3776AB?logo=python&logoColor=white) ![SQL Server](https://img.shields.io/badge/SQL%20Server-2016%2B-CC2927?logo=microsoftsqlserver&logoColor=white) ![Power BI](https://img.shields.io/badge/Power%20BI-report-F2C811?logo=powerbi&logoColor=black) ![Tableau](https://img.shields.io/badge/Tableau-Public-E97627?logo=tableau&logoColor=white) ![Licence](https://img.shields.io/badge/licence-MIT-green)

![Events](https://img.shields.io/badge/events-417%2C968-047954) ![Recorded fatalities](https://img.shields.io/badge/recorded%20fatalities-4.26M-0FAB7D) ![Countries](https://img.shields.io/badge/countries-126-047954) ![Conflicts](https://img.shields.io/badge/conflicts-1%2C581-0FAB7D) ![Years](https://img.shields.io/badge/years-1989%20to%202025-047954)

Conflict Intelligence analyses the UCDP Georeferenced Event Dataset one event at a time. Every record carries a place, a date, the armed actors involved, a type of violence and a fatality count, so instead of treating a war as a single headline number we can ask where violence actually concentrates, how its intensity moves across 37 years, and which patterns keep repeating. The project ships as a cleaned dataset, a SQL Server warehouse, a Python notebook, a six-page Power BI report and a five-point Tableau story.

**[Open the live Tableau story](https://public.tableau.com/views/GEDProject/Story1?:language=en-US&publish=yes)**

- **Two minutes?** Open the story and read its five points in order, then the [results](#results) below.
- **Twenty minutes?** Read [the problem](#the-problem) and [the data](#the-data), then [the approach](#approach), then open the notebook or the SQL scripts depending on which side of the work you care about.

| At a glance | |
| --- | --- |
| Events analysed | 417,968 |
| Recorded fatalities | 4.26M |
| Countries | 126 |
| Conflicts | 1,581 |
| Period | 1989 to 2025 |
| Source | UCDP Georeferenced Event Dataset |

> **The number that surprised us.** 80.7% of the 417,968 events record five deaths or fewer, while the deadliest 1% of events carry 58.3% of all recorded deaths. The mean event kills 10.2 people. The median kills 2.

## Contents

- [What is inside](#what-is-inside)
- [The problem](#the-problem)
- [The questions](#the-questions)
- [The data](#the-data)
- [Approach](#approach)
- [How it came together](#how-it-came-together)
- [Results](#results)
- [Limitations, and what this project does not claim](#limitations)
- [Repository structure](#repository-structure)
- [How to run it](#how-to-run-it)
- [The Team](#the-team)
- [Credits](#credits)
- [Licence](#licence)

## <a name="what-is-inside"></a>🗂️ What is inside

| Folder | What is in it | Go here if |
| --- | --- | --- |
| [`01_Project_Planning`](01_Project_Planning) | Gantt chart, project plan, project proposal | you want to see how the work was scheduled and who owned what |
| [`02_Project_Documentation`](02_Project_Documentation) | Project description, analytical questions, requirements specification, architecture and technology stack | you are reviewing the design decisions |
| [`03_Data_Documentation`](03_Data_Documentation) | Data dictionary, business glossary, dataset documentation | you need to know what a field means |
| [`04_Research`](04_Research) | Literature review and gap analysis | you want the academic context |
| [`05_Python`](05_Python) | Notebook: profiling, cleaning, EDA, model, demo app | you want to see the data preparation |
| [`06_SQL`](06_SQL) | `Scripts/01_build_and_load_conflict_database.sql`, `Scripts/02_analytical_queries_and_performance.sql` | you want the warehouse, the views and the queries |
| [`07_PowerBI`](07_PowerBI) | Power BI report | you want the management view |
| [`08_Tableau`](08_Tableau) | Tableau story, packaged workbook, story screenshots | you want the narrative view |
| [`09_Report`](09_Report) | Final presentation and the one-page infographic | you are marking this, or presenting it |

## <a name="the-problem"></a>❓ The problem

Conflict data is huge and awkward. A single event is tied to a location, a date, the parties involved, a type of violence and a number of casualties, and one war arrives as thousands of separate rows. Read the totals alone and the detail disappears: you cannot see where the violence sits, whether it is getting worse, which conflicts drag on for decades, or how much of the cost lands on civilians. This project takes the opposite route. It keeps every event as its own row and analyses it by place, time, actor, violence type and deaths, so any pattern we report has to hold up in the data.

## <a name="the-questions"></a>🎯 The questions

1. Which regions and countries carry the highest number of conflict events?
2. Are conflict events increasing or decreasing over time?
3. Which type of violence is most common: state-based, non-state or one-sided?
4. Which conflicts last the longest?
5. How large is the impact on civilians, and where is it heaviest?
6. Where do events concentrate geographically, using latitude and longitude?
7. Are there seasonal or repeating time patterns?

## <a name="the-data"></a>🗄️ The data

| | |
| --- | --- |
| Dataset | UCDP Georeferenced Event Dataset (GED) |
| Provider | Uppsala Conflict Data Program (UCDP), Uppsala University |
| Source | <https://ucdp.uu.se/downloads/> |
| Coverage | 1989 to 2025, worldwide |
| Grain | One row per organised-violence event |
| Key fields | Date, country and region, latitude and longitude, dyad and actors, type of violence, deaths (best, high, low, civilian, unknown) |

The raw extract carries 49 fields. 2025 is the most recent year in the extract and it is still incomplete, so its totals should be read as a partial year rather than a drop in violence.

The raw file is not committed to this repository. Download it from the UCDP link above if you want to rebuild everything from source.

## <a name="approach"></a>🛠️ Approach

Four stages, each one checked against the last. The rule the team set in the project plan was that the same number has to come out of SQL, Python, Power BI and Tableau, so a figure that only one tool could produce was treated as a bug until it was explained.

```mermaid
flowchart TD
    A["Raw UCDP GED extract<br/>49 fields, 1989 to 2025"] --> B["Python notebook<br/>clean, explore, model, demo app"]
    A --> C["SQL Server warehouse<br/>5 tables, 4 views, 2 procedures"]
    C --> D["Power BI report<br/>6 pages"]
    C --> E["Tableau story<br/>5 points"]
    B --> F["Cross-tool check<br/>SQL = Python = Power BI = Tableau"]
    D --> F
    E --> F
    F --> G["Results and limitations<br/>in this README"]
```

**1. Python: clean, explore, model** (`05_Python/01_Conflict_Intelligence.ipynb`)

- Profiled all 49 fields: 14 had missing values and 17 had outliers.
- Dropped the single column that was more than 40% missing and imputed the rest by field type. The cleaned frame keeps 48 columns, has no missing cells, and loses no rows.
- Explored the distributions that drive the rest of the analysis: events and deaths by year, by country, by violence type, and the shape of the fatality distribution.
- Trained a classifier that predicts whether an event records civilian fatalities. It reaches 85% accuracy against a 74.9% majority-class baseline on held-out data.
- Packaged the model in a small Gradio app so it can be tried without opening the notebook.

**2. SQL Server: a real warehouse** (`06_SQL/`)

- `01_build_and_load_conflict_database.sql` takes the raw extract from a flat staging table to a normalised five-table schema: `CONFLICTS`, `ACTORS`, `COUNTRIES`, `DYADS` and `EVENTS`, plus a `vw_Events_Full` view.
- `02_analytical_queries_and_performance.sql` holds the analysis layer: four reporting views (`vw_Country_Summary`, `vw_Yearly_Conflict_Summary`, `vw_Conflict_Duration`, `vw_Civilian_Risk`), two stored procedures (`usp_Country_Full_Report`, `usp_Conflict_Report`), the CTE-based queries behind the charts, and the indexes that keep them fast.
- Six referential integrity checks run at the end of the load and all return zero: dyads without a conflict, dyads with a missing side A or side B actor, events without a dyad, events without a country, and rows that never made it out of staging.

```mermaid
erDiagram
    CONFLICTS ||--o{ DYADS : "contains"
    ACTORS ||--o{ DYADS : "side A"
    ACTORS ||--o{ DYADS : "side B"
    DYADS ||--o{ EVENTS : "includes"
    COUNTRIES ||--o{ EVENTS : "has"
```

**3. Power BI: the management view** (`07_PowerBI/`)

Six report pages on a documented data model with a DAX measure layer: Overview, Geography, Violence and Civilians, Actors and Dyads, Time Patterns, and Fatality Distribution.

**4. Tableau: the story** (`08_Tableau/`)

Published as *37 Years of Organized Violence*, a five-point story built for a reader who has two minutes: the long view from 1989 to 2025, the three types of violence and their very different profiles, where the deaths concentrate, the gap between the many small events and the few catastrophic ones, and the takeaways.

## <a name="how-it-came-together"></a>🧭 How it came together

Five people, one dataset, and a deadline that never moved. The project ran from October to December 2026 on the DEPI Data Analyst track, round MIN5_DATA3_S1. Each member owned one area from start to finish, and the tools were built in sequence: clean in Python, load into SQL Server, report in Power BI, tell the story in Tableau. Documentation was written next to the work rather than after it, which is why the planning, the data dictionary, the KPI definitions and the design documents in `01` to `04` line up with what the dashboards actually show.

```mermaid
timeline
    title Conflict Intelligence, October to December 2026
    section Planning
        October : Proposal, project plan and Gantt chart
                : Task split and roles
    section Build
        November : Python cleaning, EDA and model
                 : SQL Server warehouse and queries
                 : Tableau story first published
    section Delivery
        December : Power BI report and documentation
                 : Final hand-in
```

## <a name="results"></a>🔎 Results

The figures below are the ones shown in the published dashboards.

- **Violence is episodic, not steady.** 1994 is the clearest spike in the series, with fatalities up 1,010% on the previous year, driven by Rwanda and roughly 824,000 recorded deaths. Long quiet stretches sit between the peaks.
- **The three types of violence behave nothing alike.** State-based conflict produces most of the events, but one-sided violence is the deadliest per event at 19.8 deaths per event, against 6.8 for non-state and 6.7 for state-based. Civilians make up 99.1% of the deaths in one-sided violence.
- **Deaths are concentrated in a small number of places.** 15 of the 126 countries account for about 80% of all recorded fatalities.
- **Most events are small, a few are catastrophic.** 80.7% of events record five deaths or fewer, while the deadliest 1% of events carry 58.3% of all deaths. Mean deaths per event is 10.2; the median is 2.
- **Civilians carry a third of the toll.** Civilian deaths are 36.88% of recorded fatalities, about 1.6 million people.
- **The country view is led by Syria**, with 88,289 events between 2001 and 2025 and 125,399 civilian deaths, followed by Afghanistan (42,476 events) and Ukraine (40,434 events).

## <a name="limitations"></a>⚠️ Limitations, and what this project does not claim

Being clear about the edges is part of the work, so here is what we would say to anyone reading a number on these dashboards.

- **2025 is a partial year.** It is the last year in the extract and it is still being recorded, so its lower totals are a matter of timing, not evidence that violence fell.
- **Unknown is not zero.** The dataset carries best, high, low and unknown fatality estimates, and the dashboards report recorded fatalities. An event whose toll is unknown contributes nothing to a total, so every figure here is a floor rather than a ceiling.
- **Recorded is not the same as happened.** UCDP codes organised violence from source reporting, and events in places that are hard to reach or poorly reported are easier to miss. The dataset is not a register of every death in a conflict.
- **One-sided violence is defined as violence against civilians.** That is why civilians are 99.1% of its deaths. That figure is a property of the definition, not something the analysis discovered.
- **The classifier classifies.** It separates events that record civilian fatalities from events that do not. It does not forecast future events and it should not be read as a prediction tool.
- **The dashboards describe, they do not explain.** Where two measures move together, the charts show the movement. They do not establish cause, and we make no causal claim and no policy recommendation.

## <a name="repository-structure"></a>📁 Repository structure

```
Conflict-Intelligence/
├── 01_Project_Planning/          Gantt chart, project plan, project proposal
├── 02_Project_Documentation/     Project description, analytical questions,
│                                 requirements specification, architecture
│                                 and technology stack
├── 03_Data_Documentation/        Data dictionary, business glossary,
│                                 dataset documentation
├── 04_Research/                  Literature review and gap analysis
├── 05_Python/
│   ├── notebooks/                the notebook, plus a Colab link
│   ├── data/                     where the raw CSV goes, not committed
│   ├── outputs/                  screenshots and the visual report
│   ├── Documentation/            Python technical documentation
│   └── requirements.txt
├── 06_SQL/
│   ├── Scripts/                  01 build and load, 02 analytical queries
│   ├── Database_Design/          ERD and schema notes
│   ├── Documentation/            SQL documentation
│   └── Screenshots/              query and view exhibits
├── 07_PowerBI/
│   ├── Dashboard/                the .pbix report
│   ├── Data_Model/               data model and DAX documentation
│   ├── Reports/                  dashboard insights
│   └── charts/Screenshots/       the six report pages
├── 08_Tableau/
│   ├── Dashboard/                the packaged workbook (.twbx)
│   ├── Calculations/             calculated fields documentation
│   └── Screenshots/              the five story points
├── 09_Report/                    Final presentation and infographic
├── LICENSE
└── README.md
```

## <a name="how-to-run-it"></a>▶️ How to run it

<details>
<summary><b>SQL Server, Python, Power BI and Tableau: the four ways to open this project</b></summary>

**SQL Server** (2016 SP1 or later)

1. Create the database: `CREATE DATABASE Conflict_Analysis;`
2. Load the raw UCDP extract into a staging table. The expected staging table and column names are listed in PART 0 of the first script.
3. Run `06_SQL/Scripts/01_build_and_load_conflict_database.sql` top to bottom. It cleans and retypes the staging data, builds the five tables, loads them, adds the indexes and runs the integrity checks.
4. Run `06_SQL/Scripts/02_analytical_queries_and_performance.sql` for the views, procedures and analytical queries.

**Python**

Install the environment from `05_Python/requirements.txt`, then open `05_Python/notebooks/01_Conflict_Intelligence.ipynb.ipynb` in Jupyter. Set the path to the raw CSV at the top of the notebook and run all cells.

**Power BI**

Open `07_PowerBI/Dashboard/Conflix_Dashboard.pbix` in Power BI Desktop, point the SQL Server connection at your own `Conflict_Analysis` database, and refresh.

**Tableau**

No install needed: the story is published on Tableau Public at the link at the top of this page. The packaged workbook in `08_Tableau/Dashboard/` is there if you want to open it locally.

</details>

## <a name="the-team"></a>👥 The Team

| Member | Role |
| --- | --- |
| Ali Elrouby | Team lead, Python and data analysis |
| Salma | SQL, geographic analysis and data validation |
| Sara | Power BI, KPIs and dashboard analytics |
| Yasmeen | Database design, BI data modelling and analytical results |
| Jessy | Tableau, requirements, QA and documentation |

**A note from the team**

Five people, one dataset, and somehow not a single argument. From the first week to the last commit this team stayed light-hearted and genuinely cooperative: whenever one of us got stuck, someone else was already halfway through the same problem and happy to hand over what they had. We kept each other going with a WhatsApp sticker collection that, as far as we can tell, no other team has ever come close to. We got on really well the whole way through. No problems, no drama, not once. Honestly, we were sweet with each other, and that is the part we will remember longer than any dashboard. Thank you, team.

## <a name="credits"></a>🙏 Credits

- Data: UCDP Georeferenced Event Dataset (GED), Uppsala Conflict Data Program, Uppsala University. Please cite UCDP if you reuse the data. <https://ucdp.uu.se/downloads/>
- Built as the final project of the DEPI Data Analyst track, round MIN5_DATA3_S1, October to December 2026.
- Tools: Python, SQL Server, Power BI, Tableau.

## <a name="licence"></a>📄 Licence

The code and documentation in this repository are released under the MIT Licence. See [LICENSE](LICENSE). The UCDP GED data is not ours and is not covered by that licence. It is used under UCDP's own terms of use, available from the download page above.
