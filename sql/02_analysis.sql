-- Capital Complaints core analytical SQL
-- Observation period: 2025-01-01 through 2025-12-31 (half-open [OBS_START, OBS_END)).
-- Population: deduplicated, category-normalized requests in analytics.service_requests_2025.
-- Category normalization: SWMA typo ("Admistration") corrected to "Administration" in Python
--   before loading; staging.raw_service_requests_2025 preserves the original source values.

-- Shared filtered base: unresolved requests are excluded from resolution-time
-- percentile calculations but retained for unresolved-rate denominators.
CREATE OR REPLACE VIEW analytics.v_requests_base AS
SELECT
    servicerequestid,
    adddate,
    resolutiondate,
    servicecodedescription,
    servicetypecodedescription,
    organizationacronym,
    cluster_name,
    cluster_label,
    unresolved_at_period_end,
    resolved_with_negative_duration,
    resolution_days
FROM analytics.service_requests_2025;

-- Analysis 1: The City's Inbox
CREATE OR REPLACE VIEW analytics.v_analysis1_service_category AS
WITH totals AS (
    SELECT COUNT(*)::NUMERIC AS total_requests
    FROM analytics.v_requests_base
)
SELECT
    COALESCE(servicetypecodedescription, 'Unknown') AS service_category,
    COUNT(*) AS request_count,
    ROUND(100.0 * COUNT(*) / NULLIF((SELECT total_requests FROM totals), 0), 2) AS pct_of_requests,
    COUNT(DISTINCT COALESCE(organizationacronym, 'Unknown')) AS agencies_involved
FROM analytics.v_requests_base
GROUP BY COALESCE(servicetypecodedescription, 'Unknown')
ORDER BY request_count DESC;

CREATE OR REPLACE VIEW analytics.v_analysis1_top_problem_types AS
SELECT
    COALESCE(servicecodedescription, 'Unknown') AS problem_type,
    COALESCE(servicetypecodedescription, 'Unknown') AS service_category,
    COUNT(*) AS request_count
FROM analytics.v_requests_base
GROUP BY 1, 2
HAVING COUNT(*) >= 100
ORDER BY request_count DESC
LIMIT 25;

CREATE OR REPLACE VIEW analytics.v_analysis1_cluster_volume AS
-- Supplementary: total request volume by neighborhood cluster.
-- Not used in the current publication (request volume is not a population-adjusted
-- measure and cannot be presented as evidence of unequal service).
-- Retained for exploratory use; may be promoted to the publication
-- if paired with population-denominator data.
SELECT
    COALESCE(cluster_name, 'Unmatched') AS cluster_name,
    COALESCE(cluster_label, 'Unmatched') AS cluster_label,
    COUNT(*) AS request_count
FROM analytics.v_requests_base
GROUP BY 1, 2
ORDER BY request_count DESC;

-- Analysis 2: The Waiting Game
CREATE OR REPLACE VIEW analytics.v_analysis2_resolution_by_category AS
SELECT
    COALESCE(servicetypecodedescription, 'Unknown') AS service_category,
    COUNT(*) AS total_requests,
    COUNT(*) FILTER (WHERE NOT unresolved_at_period_end) AS completed_requests,
    COUNT(*) FILTER (WHERE unresolved_at_period_end) AS unresolved_requests,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE unresolved_at_period_end) / NULLIF(COUNT(*), 0),
        2
    ) AS pct_unresolved,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY resolution_days)
        FILTER (WHERE NOT unresolved_at_period_end AND NOT resolved_with_negative_duration)
        AS median_resolution_days,
    PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY resolution_days)
        FILTER (WHERE NOT unresolved_at_period_end AND NOT resolved_with_negative_duration)
        AS p90_resolution_days
FROM analytics.v_requests_base
GROUP BY COALESCE(servicetypecodedescription, 'Unknown')
HAVING COUNT(*) >= 200
ORDER BY median_resolution_days NULLS LAST, total_requests DESC;

CREATE OR REPLACE VIEW analytics.v_analysis2_resolution_distribution AS
SELECT
    COALESCE(servicetypecodedescription, 'Unknown') AS service_category,
    CASE
        WHEN resolution_days < 1 THEN '<1 day'
        WHEN resolution_days < 3 THEN '1-2 days'
        WHEN resolution_days < 7 THEN '3-6 days'
        WHEN resolution_days < 14 THEN '7-13 days'
        WHEN resolution_days < 30 THEN '14-29 days'
        ELSE '30+ days'
    END AS resolution_bucket,
    COUNT(*) AS completed_requests
FROM analytics.v_requests_base
WHERE NOT unresolved_at_period_end
  AND NOT resolved_with_negative_duration
GROUP BY 1, 2
ORDER BY service_category, resolution_bucket;

-- Analysis 3: Unequal Service? (descriptive, not causal)
CREATE OR REPLACE VIEW analytics.v_analysis3_cluster_performance AS
WITH cluster_summary AS (
    SELECT
        COALESCE(cluster_name, 'Unmatched') AS cluster_name,
        COALESCE(cluster_label, 'Unmatched') AS cluster_label,
        COUNT(*) AS total_requests,
        COUNT(*) FILTER (WHERE NOT unresolved_at_period_end) AS completed_requests,
        COUNT(*) FILTER (WHERE unresolved_at_period_end) AS unresolved_requests,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY resolution_days)
            FILTER (WHERE NOT unresolved_at_period_end AND NOT resolved_with_negative_duration)
            AS median_resolution_days,
        PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY resolution_days)
            FILTER (WHERE NOT unresolved_at_period_end AND NOT resolved_with_negative_duration)
            AS p90_resolution_days
    FROM analytics.v_requests_base
    GROUP BY 1, 2
)
SELECT
    cluster_name,
    cluster_label,
    total_requests,
    completed_requests,
    unresolved_requests,
    ROUND(100.0 * unresolved_requests / NULLIF(total_requests, 0), 2) AS pct_unresolved,
    median_resolution_days,
    p90_resolution_days,
    CASE WHEN completed_requests >= 100 THEN TRUE ELSE FALSE END AS meets_sample_threshold
FROM cluster_summary
ORDER BY total_requests DESC;

-- Case-mix-adjusted comparison (direct standardization):
-- Estimates each cluster's within-7-day completion rate standardized to the
-- citywide service-category composition. The city weights are computed only
-- over non-null categories with >= 500 requests citywide; they sum to 1.0 within
-- that qualifying set. Because not every cluster has sufficient observations for
-- every qualifying category, the final rates are renormalized by the sum of
-- matched weights — equivalent to computing a weighted average over only the
-- categories a cluster can support. This makes the standardized rate and gap
-- comparable across clusters regardless of how many qualifying categories each
-- cluster covers.
--
-- Interpretation: standardized_rate_gap is the estimated difference (in
-- percentage points) between the cluster's composition-adjusted within-7-day
-- completion rate and the citywide rate computed over the same qualifying
-- categories. Positive = faster than city average; negative = slower. This is
-- a descriptive, compositional comparison — not a causal or equity finding.
CREATE OR REPLACE VIEW analytics.v_analysis3_case_mix_adjusted AS
WITH params AS (
    SELECT 7.0::DOUBLE PRECISION AS threshold_days
),
-- City weights: qualifying non-null categories (>= 500 requests). NULL category
-- is excluded because it cannot match any cluster record via equality join.
-- Weights sum to 1.0 within qualifying categories.
city_weights AS (
    SELECT
        servicetypecodedescription AS service_category,
        COUNT(*)::DOUBLE PRECISION / SUM(COUNT(*)) OVER () AS city_weight
    FROM analytics.v_requests_base
    WHERE servicetypecodedescription IS NOT NULL
    GROUP BY servicetypecodedescription
    HAVING COUNT(*) >= 500
),
-- Per-cluster, per-category completion rates.
-- Only categories with >= 30 completed requests in a cluster contribute;
-- this guards against unstable rates from very small samples.
cluster_rates AS (
    SELECT
        cluster_name,
        cluster_label,
        servicetypecodedescription AS service_category,
        COUNT(*) FILTER (WHERE NOT unresolved_at_period_end) AS completed_requests,
        AVG(
            CASE
                WHEN NOT unresolved_at_period_end
                     AND NOT resolved_with_negative_duration
                     AND resolution_days <= (SELECT threshold_days FROM params)
                THEN 1.0
                WHEN NOT unresolved_at_period_end
                     AND NOT resolved_with_negative_duration
                THEN 0.0
                ELSE NULL
            END
        ) AS resolved_within_threshold_rate
    FROM analytics.v_requests_base
    WHERE servicetypecodedescription IS NOT NULL
    GROUP BY cluster_name, cluster_label, servicetypecodedescription
    HAVING COUNT(*) FILTER (WHERE NOT unresolved_at_period_end) >= 30
),
-- Citywide rate per qualifying category (same eligible population as cluster_rates).
city_baseline AS (
    SELECT
        servicetypecodedescription AS service_category,
        AVG(
            CASE
                WHEN NOT unresolved_at_period_end
                     AND NOT resolved_with_negative_duration
                     AND resolution_days <= (SELECT threshold_days FROM params)
                THEN 1.0
                WHEN NOT unresolved_at_period_end
                     AND NOT resolved_with_negative_duration
                THEN 0.0
                ELSE NULL
            END
        ) AS city_rate
    FROM analytics.v_requests_base
    WHERE servicetypecodedescription IS NOT NULL
    GROUP BY servicetypecodedescription
)
SELECT
    cr.cluster_name,
    cr.cluster_label,
    -- Renormalize by SUM(matched city weights) so the rate is a true weighted
    -- average within the categories this cluster can support.
    SUM(cw.city_weight * cr.resolved_within_threshold_rate)
        / NULLIF(SUM(cw.city_weight), 0) AS standardized_within_7d_rate,
    SUM(cw.city_weight * cb.city_rate)
        / NULLIF(SUM(cw.city_weight), 0) AS city_mix_baseline_rate,
    SUM(cw.city_weight * (cr.resolved_within_threshold_rate - cb.city_rate))
        / NULLIF(SUM(cw.city_weight), 0) AS standardized_rate_gap,
    COUNT(*)                           AS categories_used,
    ROUND(SUM(cw.city_weight)::NUMERIC, 4) AS covered_city_weight
FROM cluster_rates cr
JOIN city_weights cw ON cr.service_category = cw.service_category
JOIN city_baseline cb ON cr.service_category = cb.service_category
GROUP BY cr.cluster_name, cr.cluster_label
HAVING COUNT(*) >= 8
ORDER BY standardized_rate_gap DESC;
