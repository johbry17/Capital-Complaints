-- Capital Complaints schema
-- Creates staging and analytical tables for DC 311 calendar-year 2025.

CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS analytics;

CREATE TABLE IF NOT EXISTS staging.raw_service_requests_2025 (
    objectid BIGINT PRIMARY KEY,
    servicerequestid TEXT,
    streetaddress TEXT,
    city TEXT,
    state TEXT,
    zipcode INTEGER,
    servicecode TEXT,
    servicecodedescription TEXT,
    servicetypecodedescription TEXT,
    organizationacronym TEXT,
    servicecallcount SMALLINT,
    adddate TIMESTAMP,
    resolutiondate TIMESTAMP,
    serviceduedate TIMESTAMP,
    serviceorderdate TIMESTAMP,
    inspectionflag TEXT,
    inspectiondate TIMESTAMP,
    inspectorname TEXT,
    serviceorderstatus TEXT,
    status_code TEXT,
    priority TEXT,
    details TEXT,
    ward TEXT,
    xcoord DOUBLE PRECISION,
    ycoord DOUBLE PRECISION,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    maraddressrepositoryid DOUBLE PRECISION,
    globalid TEXT,
    created TIMESTAMP,
    edited TIMESTAMP,
    extracted_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS staging.neighborhood_clusters (
    objectid BIGINT PRIMARY KEY,
    cluster_name TEXT NOT NULL,
    cluster_label TEXT,
    nbh_names TEXT,
    type TEXT,
    gis_id TEXT,
    geometry_wkt TEXT NOT NULL,
    extracted_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS analytics.service_requests_2025 (
    servicerequestid TEXT PRIMARY KEY,
    objectid BIGINT NOT NULL,
    adddate TIMESTAMP NOT NULL,
    resolutiondate TIMESTAMP,
    serviceduedate TIMESTAMP,
    serviceorderdate TIMESTAMP,
    serviceorderstatus TEXT,
    status_code TEXT,
    servicecode TEXT,
    servicecodedescription TEXT,
    servicetypecodedescription TEXT,
    organizationacronym TEXT,
    ward TEXT,
    streetaddress TEXT,
    city TEXT,
    state TEXT,
    zipcode INTEGER,
    priority TEXT,
    details TEXT,
    xcoord DOUBLE PRECISION,
    ycoord DOUBLE PRECISION,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    cluster_name TEXT,
    cluster_label TEXT,
    cluster_join_method TEXT,
    unresolved_at_period_end BOOLEAN NOT NULL,
    resolved_with_negative_duration BOOLEAN NOT NULL,
    resolution_hours DOUBLE PRECISION,
    resolution_days DOUBLE PRECISION,
    extracted_at TIMESTAMP NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_source_objectid
        FOREIGN KEY (objectid) REFERENCES staging.raw_service_requests_2025(objectid),
    CONSTRAINT chk_nonnegative_resolution
        CHECK (
            resolution_hours IS NULL
            OR resolution_hours >= 0
            OR resolved_with_negative_duration = TRUE
        )
);

CREATE INDEX IF NOT EXISTS idx_raw_servicerequestid
    ON staging.raw_service_requests_2025 (servicerequestid);

CREATE INDEX IF NOT EXISTS idx_raw_adddate
    ON staging.raw_service_requests_2025 (adddate);

CREATE INDEX IF NOT EXISTS idx_analytics_adddate
    ON analytics.service_requests_2025 (adddate);

CREATE INDEX IF NOT EXISTS idx_analytics_category
    ON analytics.service_requests_2025 (servicetypecodedescription);

CREATE INDEX IF NOT EXISTS idx_analytics_cluster
    ON analytics.service_requests_2025 (cluster_name);

CREATE INDEX IF NOT EXISTS idx_analytics_status
    ON analytics.service_requests_2025 (serviceorderstatus, status_code);

CREATE INDEX IF NOT EXISTS idx_analytics_resolution
    ON analytics.service_requests_2025 (resolutiondate, unresolved_at_period_end);
