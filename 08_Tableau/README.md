# Conflix | Conflict Intelligence

**37 years of organized violence, 1989 to 2025.**

Conflix is a Tableau story that uses the Uppsala Conflict Data Program's Georeferenced Event Dataset (UCDP GED v26.1) to answer four questions: When did recorded violence spike? How do its three types differ? Who bears the cost? Where are fatalities concentrated?

[Open the interactive story on Tableau Public](https://public.tableau.com/views/GEDProject/Story1) · [View the project documentation](docs/Conflix_Project_Documentation.docx) · [View the calculated fields](docs/Calculated_Fields_Documentation.docx)

| Recorded events | Estimated fatalities | Countries | Conflicts |
| ---: | ---: | ---: | ---: |
| 417,968 | 4,257,891 | 126 | 1,581 |

## Explore the story

Open the published story and use the numbered tabs to move through the five points. The screenshots below show the same sequence.

### 1. How organized violence escalated, 1989 to 2025

The opening dashboard pairs event counts and fatalities by year with year-over-year change. Events rose from **2,659** in 1989 to a peak of **30,066** in 2024. Fatalities peaked at **824,177** in 1994, a **+1,010%** increase over 1993, driven by the violence in Rwanda. The next-highest year was 2022, with **317,936** fatalities.

![Story point 1: Event and fatality totals, annual trends, and year-over-year change](screenshots/Tableau_Story_1_Escalation_1989_2025.png)

### 2. Three types of violence and who bears the cost

State-based violence accounts for the most events overall. One-sided violence has the highest average fatalities per event and the highest civilian share of recorded deaths.

| Violence type | Average fatalities per event | Civilian share of recorded deaths |
| --- | ---: | ---: |
| State-based | 8.8 | 11.0% |
| Non-state | 6.7 | 6.1% |
| One-sided | 19.8 | 99.1% |

![Story point 2: Trends, average fatalities per event, and civilian share by violence type](screenshots/Tableau_Story_2_Three_Types_of_Violence.png)

### 3. Where fatalities concentrate across countries

A country map, ranked bars, and a cumulative share chart show that **15 of 126 countries** account for **about 80%** of recorded deaths. Rwanda (**794,133**), Ethiopia (**509,670**), and Syria (**416,870**) account for **40.4%** together. Rankings depend on the measure: Syria recorded the most events (**88,289**), while Rwanda recorded the most fatalities.

![Story point 3: Country map, fatality rankings, and cumulative share](screenshots/Tableau_Story_3_Fatalities_by_Country.png)

### 4. Most events are small, a few are catastrophic

The fatality-band chart shows a skewed distribution: **80.7%** of events had a best fatality estimate of **five or fewer**, and **155,608** events had a best estimate of exactly one. The point also shows monthly event counts and conflict lifespan. Conflict lifespan is the span between the first and last recorded events; it does not imply continuous fighting.

![Story point 4: Fatality bands, monthly event counts, and conflict lifespan](screenshots/Tableau_Story_4_Small_Events_Catastrophic_Few.png)

### 5. Key takeaways

Recorded violence spikes rather than rising steadily. Lethality varies sharply by type, civilians account for nearly all recorded deaths in one-sided violence, and a small share of countries and events accounts for much of the total.

![Story point 5: Headline metrics and closing takeaways](screenshots/Tableau_Story_5_Key_Takeaways.png)

## Data and methods

- **Data source:** UCDP Georeferenced Event Dataset (GED), Global version 26.1. The Tableau build uses a cleaned CSV extract, `GED_Cleaned_Data.csv`, with one row per event.
- **Event count:** `COUNTD([id])`. Fatalities use `SUM([best])`, the dataset's best estimate rather than its low or high estimate.
- **Lethality and civilian share:** Average fatalities per event divides total fatalities by the distinct event count. Civilian share divides recorded civilian deaths by total estimated fatalities.
- **Year-over-year change:** Each year is compared with the preceding year. The country concentration chart accumulates fatalities after sorting countries from highest to lowest.
- **Workbook:** The project documentation covers the four dashboards and five story points. The calculated-fields document gives the exact Tableau formulas and table calculation settings.

## Limitations

- The project notes flag 2025 as potentially incomplete. Treat comparisons with earlier years with caution.
- Reporting coverage varies across countries and years. A best estimate of zero is not proof that no one died, and deaths recorded under an unknown category affect the civilian share.
- The analysis retains extreme observations, including Rwanda in 1994. It describes patterns in the recorded data and does not establish what caused them.

## Data credits

- [UCDP Dataset Download Center](https://ucdp.uu.se/downloads/) · [UCDP GED v26.1 codebook](https://ucdp.uu.se/downloads/ged/ged261.pdf)
- Davies, S., Pettersson, T., & Öberg, M. (2026). [Organized violence 1989–2025, and violent political protests](https://doi.org/10.1093/jopres/xjag046). *Journal of Peace Research*.
- Sundberg, R., & Melander, E. (2013). Introducing the UCDP Georeferenced Event Dataset. *Journal of Peace Research*, 50(4), 523–532.
