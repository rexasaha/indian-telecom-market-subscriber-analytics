# Indian Telecom Market & Subscriber Analytics

A data analytics portfolio project using TRAI-derived Indian wireless telecom data to examine national subscriber trends, operator competition, regional service-area performance, and selected revenue and usage indicators.

## Project overview

The project combines Microsoft Excel analysis, MySQL querying and an IBM Cognos Analytics dashboard. It explores:

- How India's wireless subscriber base changed between June and October 2026.
- Which operators contributed most to subscriber additions and market-share movement.
- Which Licensed Service Areas (LSAs) led in absolute additions and percentage growth.
- How national ARPU, revenue realisation per GB, mobile data usage and provider Access Services AGR changed across the available reporting periods.

## Dashboard preview

[Open the exported three-tab Cognos dashboard PDF](dashboard/Telecom_Market_and_Subscriber_Analytics_Dashboard.pdf).

The PDF contains the three dashboard tabs plus a final filter-summary page. The repeated monthly operator chart is compressed in the static PDF export; the PDF is provided as a dashboard record alongside the Excel workbook and SQL analysis, not as an interactive dashboard link.

## Tools and methods

- **Microsoft Excel:** source-data review, PivotTables, operator trend analysis, LSA summaries, rankings and conditional formatting.
- **MySQL 8.0+:** CTEs, joins, conditional aggregation, window functions (`LAG`, `RANK`, `DENSE_RANK`), subscriber-growth calculations, market-share movement, HHI calculations and data-quality/reconciliation checks.
- **IBM Cognos Analytics:** three-tab dashboard with KPI summaries, operator comparisons, a regional map, quarterly trends and provider AGR comparison.

## Data coverage

| Dataset | Coverage |
|---|---|
| Monthly wireless subscriber base | 660 records: 22 LSAs × 6 operator categories × 5 month-end snapshots, June–October 2026 |
| Regional quarterly metrics | 22 LSAs, quarter ended 30 September 2026 |
| National revenue and usage KPIs | 5 quarter ends, September 2025–September 2026 |
| National data consumption | June and September 2026 quarter ends |
| Provider Access Services AGR | 10 provider rows for September 2025, June 2026 and September 2026 |

The datasets do not all use the same reporting frequency. Monthly subscriber trends, quarterly financial/usage indicators and the two-point national data-consumption series are therefore analysed separately.

## Key findings

### National subscriber base

- National wireless subscribers increased from **1,282,382,284** in June 2026 to **1,305,991,572** in October 2026.
- Net additions were **23,609,288** (approximately **1.84%** growth over the June base).
- September 2026 recorded the largest monthly net additions: **6,573,843**.

### Operator performance

- Reliance Jio added **10,129,587** subscribers and Bharti Airtel added **10,114,105** between June and October 2026.
- Together, these two operators contributed approximately **85.74%** of national net additions.
- Airtel's market share increased by approximately **0.088 percentage points** and Jio's by **0.066 pp**; Vodafone Idea's share declined by approximately **0.158 pp**.
- October 2026 subscriber data for Reliance Communications are unavailable in the supplied source, so no October net-addition figure is calculated for that operator.

### Regional performance

- Delhi had the largest net additions: **3,365,355**, with approximately **4.34%** subscriber growth.
- J & K recorded approximately **3.24%** growth.
- Kolkata declined by **90,401** subscribers (approximately **−0.39%**).

### Revenue and usage

- National ARPU increased from **₹183.13** in September 2025 to **₹190.34** in September 2026 (approximately **3.94%**).
- Revenue realisation per GB decreased from **₹8.27** to **₹6.95** (approximately **15.96%** decline).
- From June to September 2026, quarterly data usage increased from **84,424 PB** to **88,785 PB** (approximately **5.17%**); average monthly data usage per data subscriber increased from **28.39 GB** to **29.38 GB** (approximately **3.49%**).

### Provider Access Services AGR

- September 2026 reported AGR was highest for Reliance Jio Infocomm Ltd. (**₹33,879.15 crore**) and Bharti Group (**₹30,811.36 crore**).
- The sum of the ten listed provider values does not exactly reconcile to the supplied official Access Services totals. The residual differences are disclosed in the Business Insights Report and should not be described as a fully reconciled total.

## Repository contents

```text
indian-telecom-market-subscriber-analytics/
├── README.md
├── .gitignore
├── data/
│   └── Telecom_Analytics_Workbook.xlsx
├── sql/
│   ├── Telecom_Market_and_Subscriber_Analytics.sql
│   └── EXECUTION_NOTES.md
├── dashboard/
│   └── Telecom_Market_and_Subscriber_Analytics_Dashboard.pdf
└── docs/
    ├── Business_Insights_Report.docx
    └── Data_Dictionary_and_Glossary.docx
```

## SQL execution prerequisites

The supplied SQL file is an analysis script rather than a complete end-to-end import pipeline. It references `telecom_monthly_mobile_subscribers` and `telecom_subscribers_staging`, which are expected to exist from the source-data import workflow. Before running the full script, create/import those objects and populate `telecom_subscribers` with the cleaned 660 monthly records. See [`sql/EXECUTION_NOTES.md`](sql/EXECUTION_NOTES.md). Use MySQL 8.0 or a compatible version.

## Data quality and interpretation notes

- The source distinguishes `reported_value`, `reported_zero`, `blank` and `printed_dash`. Blank and printed-dash cells represent unavailable values and should not automatically be treated as zero.
- Reliance Communications has no reported October subscriber value in the supplied data.
- The Excel operator pivot grand total of **6,469,720,195** is the sum of five monthly subscriber snapshots; it is not a unique-subscriber count.
- LSA names are telecom service areas and do not always correspond to standard administrative boundaries. Cognos flagged `North East` as ambiguous and `U.P.(E)`, `U.P.(W)` and `J & K` as unrecognized in the filled-region map. The map therefore displays mapped service areas only.
- The provider AGR reconciliation has residual differences of **₹59.64 crore** (September 2025), **₹78.78 crore** (June 2026) and **₹18.33 crore** (September 2026). The supplied files do not explain these differences; source scope and table coverage should be checked before making a complete-reconciliation claim.
- The static Cognos PDF contains a filter-summary page and compresses the repeated monthly operator chart. These are export-layout limitations; the underlying workbook and SQL files are included to support review of the analysis.

## Dashboard tabs

1. **National Telecom Overview:** monthly net additions, total wireless subscribers, net additions, national ARPU and monthly national subscriber growth rate.
2. **Operator & Regional Performance:** monthly operator additions, October operator market share, mapped regional additions and the top ten LSAs by subscriber growth rate.
3. **Revenue & Usage:** quarterly ARPU, revenue realisation per GB, quarterly data consumption and provider-wise AGR.

## Further documentation

- [Business Insights Report](docs/Business_Insights_Report.docx)
- [Data Dictionary & Glossary](docs/Data_Dictionary_and_Glossary.docx)
- [SQL execution notes](sql/EXECUTION_NOTES.md)

## Suggested interview topics

- Why reported zero, blank and printed-dash source cells are handled separately.
- Why market-share movement is expressed in percentage points.
- Why the fastest-growing LSA may not be the largest contributor to subscriber additions.
- How CTEs and window functions support monthly comparisons, operator rankings and regional competition analysis.
- Why the map is labelled as mapped service areas only.
- How the AGR reconciliation difference was identified and why it is disclosed.
