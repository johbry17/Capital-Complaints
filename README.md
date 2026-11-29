# Capital Complaints
## How Quickly Does Washington, D.C., Answer the Call?

Capital Complaints is a compact PostgreSQL + SQL portfolio project using District of Columbia 311 service-request data for calendar year 2025.

### Research question

How consistently does Washington, D.C., resolve the service requests residents submit?

### Analyses

1. **The City's Inbox**: request volume by service category, problem type, agency, and neighborhood cluster.
2. **The Waiting Game**: median and 90th-percentile closure times by service category, with unresolved shares.
3. **Unequal Service?**: cluster-level performance comparisons, including a case-mix-adjusted within-7-day completion comparison.

## Data sources

- DC GIS ArcGIS REST, Service Requests layer (2025): https://maps2.dcgis.dc.gov/dcgis/rest/services/DCGIS_DATA/ServiceRequests/FeatureServer/18
- DC GIS ArcGIS REST, Neighborhood Clusters layer: https://maps2.dcgis.dc.gov/dcgis/rest/services/DCGIS_DATA/Administrative_Other_Boundaries/MapServer/17

Neighborhood clusters are official planning/reporting units; they are not official neighborhood boundaries.

## Stack

- Python (pandas, GeoPandas, SQLAlchemy, psycopg, Plotly)
- PostgreSQL
- Quarto website

## Repository layout

```text
capital-complaints/
├── README.md
├── .env.example
├── requirements.txt
├── _quarto.yml
├── sql/
│   ├── 01_schema.sql
│   ├── 02_analysis.sql
│   └── 03_validation.sql
├── notebooks/
│   └── 01_exploration.ipynb
├── data/
│   └── .gitkeep
└── reports/
    ├── index.qmd
    ├── analysis.qmd
    ├── data.qmd
    ├── methods.qmd
    └── assets/
```

## Setup

1. Create and activate a Python environment.
2. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```
3. Create a PostgreSQL database (for example: `capital_complaints`).
4. Configure `.env` at project root:
   ```text
   DB_HOST=localhost
   DB_PORT=5432
   DB_NAME=capital-complaints
   DB_USER=your_username
   DB_PASSWORD=your_password
   ```

## Reproducible execution

1. Run the notebook top-to-bottom:
   - `notebooks/01_exploration.ipynb`
2. The notebook will:
   - extract and paginate API records,
   - inspect and clean fields,
   - run the neighborhood-cluster spatial join in GeoPandas,
   - load staging and analytical tables to PostgreSQL,
   - run SQL analysis and validation scripts,
   - export compact outputs and Plotly HTML artifacts to `reports/assets/`.
3. Render the Quarto site:
   ```bash
   quarto render
   ```
4. Open `docs/index.html`.

## Methodological notes

- Unresolved requests at period end are treated as right-censored observations.
- Unresolved records are excluded from completion-time percentiles but included in unresolved-rate denominators.
- Negative date differences are flagged and excluded from completion-time percentile calculations.
- Spatially unmatched requests are retained and reported.

## License and attribution

Original project writing, documentation, and visual outputs are licensed under [CC BY 4.0](LICENSE.md). Source code is licensed under [MIT](LICENSE-CODE.md). DC source data remain subject to source terms and attribution requirements.