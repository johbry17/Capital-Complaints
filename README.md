# Capital Complaints
## How Quickly Does Washington, D.C., Answer the Call?

**[Overview](https://johbry17.github.io/Capital-Complaints/) · [Analysis](https://johbry17.github.io/Capital-Complaints/reports/analysis.html) · [Data](https://johbry17.github.io/Capital-Complaints/reports/data.html) · [Methods](https://johbry17.github.io/Capital-Complaints/reports/methods.html)**

---

A 311 request is a small transaction between a resident and their city government. At scale, 440,000 of them tell you something about how that government actually works.

This project examines DC 311 service requests for calendar year 2025: what residents reported, how quickly requests were resolved, and whether geographic differences in responsiveness persist after accounting for the mix of service types each neighborhood submits.

---

## Research question

> How consistently does Washington, D.C., resolve the service requests residents submit?

## Key findings

- **440,562** deduplicated 311 requests in 2025; **3.51%** remained unresolved at year end.
- Solid waste management and parking enforcement together account for **72.7%** of all requests.
- Citywide median closure time: **2.79 days**; 90th percentile: **15.71 days**.
- Resolution speed varies by more than an order of magnitude across service types — from under two hours (parking enforcement) to 57 days (SIOD median).
- After controlling for service-category composition, geographic differences in the 7-day completion rate span **~16 percentage points** across the 37 neighborhood clusters with sufficient data. The pattern does not follow a simple wealth gradient.

## Principal visualizations

| Light | Dark |
|-------|------|
| ![Service category volume](reports/assets/img/category_volume_light.png) | ![Service category volume](reports/assets/img/category_volume_dark.png) |
| ![Case-mix adjusted](reports/assets/img/case_mix_adjusted_light.png) | ![Case-mix adjusted](reports/assets/img/case_mix_adjusted_dark.png) |

---

## Data sources

| Source | Description |
|--------|-------------|
| [DC GIS ArcGIS REST — Service Requests 2025](https://maps2.dcgis.dc.gov/dcgis/rest/services/DCGIS_DATA/ServiceRequests/FeatureServer/18) | 440,562 deduplicated 311 requests |
| [DC GIS ArcGIS REST — Neighborhood Clusters](https://maps2.dcgis.dc.gov/dcgis/rest/services/DCGIS_DATA/Administrative_Other_Boundaries/MapServer/17) | 46 official planning/reporting units |

Neighborhood clusters are official DC planning/reporting units, not official neighborhood boundaries.

## Stack

- **Python:** pandas, GeoPandas, SQLAlchemy, psycopg, Plotly, kaleido
- **PostgreSQL:** staging and analytics schemas; SQL analytical views
- **Quarto:** four-page static website, deployed to GitHub Pages

## Repository layout

```
capital-complaints/
├── notebooks/
│   └── 01_exploration.ipynb      # End-to-end pipeline: extraction → DB → SQL → charts
├── sql/
│   ├── 01_schema.sql             # PostgreSQL schema and indexes
│   ├── 02_analysis.sql           # Analytical views
│   └── 03_validation.sql         # Validation checks
├── reports/
│   ├── index.qmd                 # Overview
│   ├── analysis.qmd              # Analysis
│   ├── data.qmd                  # Data documentation
│   ├── methods.qmd               # Methods
│   ├── assets/                   # Chart HTML exports + CSVs + validation JSON
│   │   └── img/                  # Static PNG exports (light + dark, 2× scale)
│   └── themes/                   # SCSS themes (Observatory light/dark)
├── data/
│   ├── requests_2025.parquet     # Cached raw extract
│   └── requests_2025_meta.json   # Cache metadata
├── docs/                         # Rendered site (GitHub Pages)
├── _quarto.yml
└── requirements.txt
```

**Visualization source code** lives in the final section of `notebooks/01_exploration.ipynb`. It reads the exported CSVs from `reports/assets/` and generates all chart HTML and PNG files. The chart assets are committed to the repository so the site can be re-rendered without re-running the notebook or the database.

## Reproduction

1. Clone the repository.
2. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```
3. Create a PostgreSQL database (e.g., `capital-complaints`).
4. Configure `.env` from `.env.example`:
   ```
   DB_HOST=localhost
   DB_PORT=5432
   DB_NAME=capital-complaints
   DB_USER=your_username
   DB_PASSWORD=your_password
   ```
5. Run the notebook top-to-bottom:
   ```
   notebooks/01_exploration.ipynb
   ```
   The notebook loads from `data/requests_2025.parquet` if the cache is current; otherwise it extracts from the ArcGIS API (requires network access and ~440K record pagination). The final section generates all chart HTML and PNG exports.
6. Render the site:
   ```bash
   quarto render
   ```
7. Open `docs/index.html`.

The Parquet cache and all chart assets are committed to the repository. The site can be re-rendered without re-running the notebook. Chart HTML and PNGs can be regenerated from the exported CSVs without re-running the full pipeline (requires the visualization cells only).

## Methodological notes

- Requests measure reported demand, not unique underlying problems or unmet need.
- Closure timestamps are administrative records, not quality audits.
- Open requests at period end are right-censored observations (true duration unknown).
- Geographic comparisons use case-mix-adjusted rates (direct standardization by service-category composition). This controls for one source of confounding — it does not establish causal or equity claims.
- 5.2% of requests lack a service category and cannot participate in the case-mix standardization.
- The source data contains a typographical variant in the SWMA agency label (`Admistration` vs `Administration`), normalized before analysis. Raw values are preserved in the staging table.

## License and attribution

Original project writing, documentation, and visual outputs: [CC BY 4.0](LICENSE.md). Source code: [MIT](LICENSE-CODE.md). DC source data remain subject to source terms and attribution requirements.

## Author

Bryan Johns, December 2025  
[bryan.johns@informedwanderer.com](mailto:bryan.johns@informedwanderer.com) | [LinkedIn](https://www.linkedin.com/in/b-johns/) | [GitHub](https://github.com/johbry17) | [Portfolio](https://informedwanderer.com)  
— Fluent in Data. Fluent in Human.