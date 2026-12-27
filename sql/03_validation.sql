-- Capital Complaints validation checks
-- Run after loading staging and analytics tables.
-- Checks are ordered: completeness → uniqueness → missing fields →
--   date validity → resolution status → spatial coverage → standardization.

-- 1) Raw extraction completeness and uniqueness
SELECT
    COUNT(*) AS raw_row_count,
    COUNT(DISTINCT objectid) AS raw_distinct_objectid,
    COUNT(DISTINCT servicerequestid) AS raw_distinct_servicerequestid
FROM staging.raw_service_requests_2025;

-- 2) Deduplication impact
SELECT
    COUNT(*) AS analytical_rows,
    COUNT(DISTINCT servicerequestid) AS analytical_distinct_servicerequestid
FROM analytics.service_requests_2025;

-- 3) Missing key fields
SELECT
    COUNT(*) FILTER (WHERE adddate IS NULL) AS missing_adddate,
    COUNT(*) FILTER (WHERE servicetypecodedescription IS NULL) AS missing_service_category,
    COUNT(*) FILTER (WHERE servicecodedescription IS NULL) AS missing_service_code_description,
    COUNT(*) FILTER (WHERE xcoord IS NULL OR ycoord IS NULL) AS missing_projected_coordinates,
    COUNT(*) FILTER (WHERE latitude IS NULL OR longitude IS NULL) AS missing_latlon
FROM analytics.service_requests_2025;

-- 4) Date validity checks
SELECT
    COUNT(*) FILTER (WHERE resolutiondate IS NOT NULL AND resolutiondate < adddate) AS negative_duration_records,
    COUNT(*) FILTER (
        WHERE serviceduedate IS NOT NULL
          AND adddate IS NOT NULL
          AND serviceduedate < adddate
    ) AS due_before_adddate_records
FROM analytics.service_requests_2025;

-- 5) Resolution status and censoring summary
SELECT
    COUNT(*) AS total_requests,
    COUNT(*) FILTER (WHERE unresolved_at_period_end) AS unresolved_requests,
    ROUND(100.0 * COUNT(*) FILTER (WHERE unresolved_at_period_end) / NULLIF(COUNT(*), 0), 2) AS pct_unresolved,
    COUNT(*) FILTER (WHERE NOT unresolved_at_period_end) AS completed_requests
FROM analytics.service_requests_2025;

-- 6) Spatial assignment coverage
SELECT
    COUNT(*) FILTER (WHERE cluster_name IS NOT NULL) AS cluster_assigned_requests,
    COUNT(*) FILTER (WHERE cluster_name IS NULL) AS unmatched_cluster_requests,
    ROUND(100.0 * COUNT(*) FILTER (WHERE cluster_name IS NULL) / NULLIF(COUNT(*), 0), 3) AS pct_unmatched
FROM analytics.service_requests_2025;

-- 7) Geographic breadth
SELECT
    COUNT(DISTINCT cluster_name) AS matched_cluster_count
FROM analytics.service_requests_2025
WHERE cluster_name IS NOT NULL;

-- 8) Case-mix standardization weight coverage
-- Verifies that the covered_city_weight column is close to 1.0 for well-supported
-- clusters. Low coverage (< 0.70) suggests many qualifying categories are missing
-- and the standardized rate should be interpreted cautiously.
SELECT
    MIN(covered_city_weight)  AS min_covered_weight,
    MAX(covered_city_weight)  AS max_covered_weight,
    ROUND(AVG(covered_city_weight)::NUMERIC, 4) AS avg_covered_weight,
    COUNT(*) FILTER (WHERE covered_city_weight < 0.70) AS clusters_low_coverage,
    COUNT(*) AS total_clusters_in_case_mix
FROM analytics.v_analysis3_case_mix_adjusted;

-- 9) SWMA normalization check: the typo variant should not appear in analytics
SELECT
    COUNT(*) AS typo_variant_count
FROM analytics.service_requests_2025
WHERE servicetypecodedescription = 'SWMA- Solid Waste Management Admistration';

-- 10) Category normalization: distinct categories with their counts
SELECT
    COALESCE(servicetypecodedescription, 'NULL/Unknown') AS service_category,
    COUNT(*) AS request_count
FROM analytics.service_requests_2025
GROUP BY COALESCE(servicetypecodedescription, 'NULL/Unknown')
ORDER BY request_count DESC
LIMIT 20;
