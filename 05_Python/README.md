# Conflict-Intelligence | Python Workstream

An end-to-end data analysis project on organized armed conflict (1989-2025), built on the UCDP Georeferenced Event Dataset (GED). It covers data ingestion, profiling, cleaning, validation, 14 analytical questions with interactive charts, a leakage-controlled machine-learning model for civilian risk, an interactive simulator and an automated report export.

![Python](https://img.shields.io/badge/Python-3.10+-blue) ![Pandas](https://img.shields.io/badge/Pandas-data-informational) ![Plotly](https://img.shields.io/badge/Plotly-charts-informational) ![CatBoost](https://img.shields.io/badge/CatBoost-model-informational) ![Gradio](https://img.shields.io/badge/Gradio-app-informational)

## Table of Contents
1. Project Overview
2. Data
3. Pipeline
4. Key Findings
5. Machine Learning Model
6. Limitations
7. Tech Stack
8. Folder Structure
9. How to Run
10. Author

## 1. Project Overview
The goal is to understand how organized violence has changed over time, where it concentrates, who it affects, and whether the characteristics of an event can indicate civilian risk. The notebook documents every stage, from raw file to final report, so the work can be reproduced and reviewed.

## 2. Data
- Source: UCDP GED v26.1 (Uppsala Conflict Data Program), file `GEDEvent_v26_1.csv`.
- Level: one row per organized-violence event, covering 1989-2025.
- The raw file is not included in this repository. Download it from the UCDP website and place it where the notebook expects it (`/content/` in Google Colab).
- Please check and follow UCDP's terms of use and citation requirements when sharing results.

## 3. Pipeline
1. **Environment setup:** installs and imports all libraries.
2. **Ingestion and assessment:** loads the CSV, reduces memory usage and computes a data-health score.
3. **Data anatomy and profiling:** per-column types, missing values, uniqueness, top values and IQR-based outlier flags.
4. **Cleaning:** drops columns with more than 40% missing values, converts dates, imputes numeric (median, or -1 for ID-like fields) and categorical ('Unknown') values, removes exact duplicates.
5. **Validation gate:** checks for no missing values, no duplicates and valid date logic (end date is not before start date).
6. **Export:** saves the cleaned dataset as CSV with a before/after summary.
7. **KPI scoreboard and EDA:** 12 core KPIs, distribution views and a correlation matrix.
8. **Analytical questions Q1-Q14:** one interactive Plotly chart per question, each with a written insight.
9. **Machine learning:** CatBoost civilian-risk classifier with a time-based split, baseline comparison, PR-AUC and feature importance.
10. **Simulator:** Gradio app to test the model with custom inputs.
11. **Report export:** standalone HTML report, PDF (when PNG export is available) and a ZIP package of 16 charts.

## 4. Key Findings
| Topic | Finding |
|---|---|
| Conflict intensity | Syria: Government (66,190 events), Afghanistan: Government (37,988) and Russia-Ukraine (37,892) are the most event-heavy conflicts. |
| Seasonality | Fatalities peak in April, with average lethality of 26.84 deaths per event against a global average of 10.19. |
| Active wars | Active-war years account for 96.9% of events and 99.3% of fatalities. |
| Concentration | The top 5 countries account for about 56.6% of fatalities, the top 10 for about 73.0%. |
| Footprint | Organized conflict appears in 126 countries. |
| Cross-border conflicts | 17.8% of conflicts are cross-border but cause 82.3% of fatalities. |
| Civilians | Civilians were 73% of fatalities in the 1990s, with the combatant share rising in later decades. |
| Violence types | One-sided violence is 15.4% of events but 29.9% of fatalities (19.8 deaths per event). |
| Duration | Conflicts lasting 10+ years are 15.7% of conflicts but 64.5% of fatalities. |
| Regions | Africa accounted for 78% of fatalities in the 1990s, the Middle East for 53% in the 2010s, and Africa (45%) plus Europe (30%) in the 2020s. |

All figures are reproduced from the insight cells of the notebook.

## 5. Machine Learning Model
- **Target:** `civilian_at_risk` = 1 when an event has at least one civilian death, otherwise 0.
- **Model:** CatBoostClassifier (300 iterations, learning rate 0.1, depth 6, seed 42, CPU).
- **Leakage control:** casualty fields, identifiers, names, source metadata, location text and date fields are removed, including 11 numeric ID columns. 12 features remain.
- **Validation:** time-based split. Train on 1989-2018, test on 2019-2025, so the model is tested on the future and not on shuffled data.

| Metric (test set, threshold 0.5) | Value |
|---|---|
| Accuracy | 85.0% |
| Always-Safe baseline accuracy | 74.9% |
| Recall (Risk class) | 51.7% |
| PR-AUC | 0.748 |
| No-skill PR-AUC | about 0.251 |

Accuracy alone is misleading because Safe events dominate, so the baseline, recall and PR-AUC are reported with it. Feature importance is included to show what the model relies on. It shows what the model uses, not what causes civilian harm.

## 6. Limitations
- `gwnoa` is a country code, not a meaningful numeric quantity.
- The `year` feature is outside its training range for the test years.
- Recall for the Risk class is 51.7%, so about half of civilian-harm events are missed at the 0.5 threshold.
- Subgroup performance (by region or conflict type) is not assessed.
- Cleaning choices (40% drop threshold, median / -1 / 'Unknown' imputation) affect results and should be reviewed for other uses.
- The model estimates risk from event characteristics. It is not a forecasting or decision tool for real operations.

## 7. Tech Stack
Python, Pandas, NumPy, Plotly, Matplotlib, Seaborn, scikit-learn, CatBoost, Gradio, Kaleido. Developed in Google Colab.

## 8. Folder Structure
```
01_Python/
  README.md
  requirements.txt
  notebooks/       Final project notebook
  Documentation/   Python technical documentation (Word)
  outputs/
    figures/       Charts
    reports/       HTML / PDF / ZIP reports
    tables/        Summary tables
    Screenshots/   Screenshots of results
```

## 9. How to Run
1. Open the notebook in Google Colab (or Jupyter).
2. Install dependencies: `pip install -r requirements.txt`
3. Upload `GEDEvent_v26_1.csv`, and set the file path in the ingestion cell if needed.
4. Run the cells from top to bottom. The first cell also installs Chrome for chart export (`!plotly_get_chrome -y`).
5. Outputs (cleaned CSV, charts, report, ZIP) are generated at the end of the notebook.

## 10. Author
Ali Elrouby
