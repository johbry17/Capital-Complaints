# Capital Complaints: DC 311 Service Requests (2025)

**TL;DR:** I analyzed 440,562 Washington, D.C. 311 service requests from 2025 to understand how consistently the city closes requests — and whether geographic differences in responsiveness hold up after controlling for the mix of service types each neighborhood submits.

---

## Project Links

- **[Live Publication](https://johbry17.github.io/Capital-Complaints/)** — four-page interactive data journalism site
- **[GitHub Repository](https://github.com/johbry17/Capital-Complaints)**

---

## Project Overview

Washington, D.C. processes hundreds of thousands of 311 service requests every year — complaints about missed garbage pickups, illegally parked cars, damaged streetlights, overgrown trees. Each request is a small transaction: a resident reports a problem, the city logs it, and presumably does something about it. At scale, those transactions are a window into how a city government actually functions.

I built a reproducible end-to-end pipeline — extracting all 2025 requests from the DC GIS ArcGIS REST API, loading them into PostgreSQL, and running a suite of SQL analytical views — to answer a deceptively simple question: how consistently does D.C. close what residents report?

The headline numbers look reasonable: a citywide median closure time of 2.79 days and 3.5% still open at year end. But the aggregate conceals enormous variation. Parking enforcement closes in under two hours at the median; a niche inspection category called SIOD takes 57 days at the median and left more than half its requests unresolved. The 90th percentile citywide — 15.71 days — is more than five times the median, revealing a long right tail that summary statistics hide.

The most analytically interesting piece was the geographic comparison. Raw neighborhood comparisons are misleading: a cluster that generates mostly parking requests will look faster than one that generates mostly solid-waste requests regardless of how well either is served. I implemented direct standardization — reweighting each cluster's per-category completion rates to the citywide service-category distribution — to produce a composition-adjusted 7-day completion rate for each of the 37 neighborhood clusters with sufficient data. The adjusted gap spans about 16 percentage points, and the pattern defies simple narratives: several clusters in upper Northwest DC (traditionally wealthy neighborhoods) underperform, while some clusters in Southeast DC outperform the citywide average.

The publication was built with Quarto, using an Observatory light/dark theme I developed for the Field Notes / Studies publication series. Visualizations are Plotly — interactive HTML for the web, high-resolution PNGs for static use — generated programmatically from the same CSV exports that drive the analysis.

---

## Gallery

**Solid waste and parking dominate the city's inbox**

| Light | Dark |
|-------|------|
| ![Service category volume, light theme](reports/assets/img/category_volume_light.png) | ![Service category volume, dark theme](reports/assets/img/category_volume_dark.png) |

*Solid waste management (52%) and parking enforcement (20%) together account for nearly three-quarters of all 311 requests.*

---

**Case-mix-adjusted 7-day completion gap by neighborhood cluster**

| Light | Dark |
|-------|------|
| ![Case-mix adjusted gap, light theme](reports/assets/img/case_mix_adjusted_light.png) | ![Case-mix adjusted gap, dark theme](reports/assets/img/case_mix_adjusted_dark.png) |

*After controlling for each cluster's service-category mix, the gap between fastest and slowest neighborhoods spans ~16 percentage points. Positive bars = faster than city average; negative = slower.*

---

**Resolution time varies by more than an order of magnitude**

| Light | Dark |
|-------|------|
| ![Resolution stats, light theme](reports/assets/img/category_resolution_stats_light.png) | ![Resolution stats, dark theme](reports/assets/img/category_resolution_stats_dark.png) |

*Bubble size proportional to request volume; colour encodes the share of requests still open at year end.*

---

**How completed requests distribute across time buckets**

| Light | Dark |
|-------|------|
| ![Resolution distribution, light theme](reports/assets/img/category_resolution_distribution_light.png) | ![Resolution distribution, dark theme](reports/assets/img/category_resolution_distribution_dark.png) |

*Each row sums to 100%. Parking enforcement closes almost entirely within a day; street and bridge maintenance spreads across weeks.*

---

## References

- **[DC GIS ArcGIS REST — Service Requests 2025](https://maps2.dcgis.dc.gov/dcgis/rest/services/DCGIS_DATA/ServiceRequests/FeatureServer/18)** — primary data source, 440,562 deduplicated requests
- **[DC GIS ArcGIS REST — Neighborhood Clusters](https://maps2.dcgis.dc.gov/dcgis/rest/services/DCGIS_DATA/Administrative_Other_Boundaries/MapServer/17)** — official DC planning/reporting boundary units
- **[DC Open Data](https://opendata.dc.gov/)** — DC government open data portal
