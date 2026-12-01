-- Business Insights SQL pipeline — Client ABC Customer Service Analysis
-- Engine: DuckDB. Run top to bottom against the raw CSVs (data/raw/),
-- working directory at the project root.

-- STAGING: raw load, no transformation.
CREATE OR REPLACE TABLE stg_csat AS
SELECT *
FROM read_csv_auto('data/raw/csat_data.csv', header = true);

CREATE OR REPLACE TABLE stg_self_audit AS
SELECT *
FROM read_csv_auto('data/raw/self_audit_data.csv', header = true);

-- should print 4395 and 117
SELECT 'stg_csat' AS table_name, COUNT(*) AS row_count FROM stg_csat
UNION ALL
SELECT 'stg_self_audit', COUNT(*) FROM stg_self_audit;


-- CLEAN: typing, normalization, and row-level labels. Pre/post cutoff
-- is 2024-03-08 (first real self-audit record). Only the columns the
-- dashboard actually uses are kept.
CREATE OR REPLACE TABLE fact_csat AS
SELECT
    response_date::DATE AS response_date,
    week::DATE AS week_start,
    TRIM(contact_method) AS contact_method,
    csat_count,
    sat_time,
    professionalism,   -- always 0, broken field in the client's export, unused
    knowledge,
    understand_needs,
    clarity,
    ability_solve,
    empathy,
    TRIM(SPLIT_PART(topic_1_2_3, '|', 1)) AS topic_1,
    TRIM(SPLIT_PART(topic_1_2_3, '|', 2)) AS topic_2,
    TRIM(Tenure_Bucket) AS tenure_bucket,
    TRIM(agent_name) AS agent_name,
    CASE WHEN response_date::DATE >= DATE '2024-03-08' THEN 'Post' ELSE 'Pre' END AS period,
    TRIM(Tenure_Bucket) NOT IN ('Training', 'Abay') AS is_production,
    CASE TRIM(Tenure_Bucket)
        WHEN 'Production 1-30 Days' THEN 1
        WHEN '31-60 Days'           THEN 2
        WHEN '61-90 Days'           THEN 3
        WHEN '91-180 Days'          THEN 4
        WHEN 'Days 180+'            THEN 5
    END AS tenure_order
FROM stg_csat;

CREATE OR REPLACE TABLE fact_self_audit AS
SELECT
    date::DATE AS audit_date,
    DATE_TRUNC('month', date::DATE)::DATE AS audit_month,  -- monthly, not weekly — too few audits per week
    TRIM(agent_name) AS agent_name,
    professionalism,
    clarity,
    empathy,
    value_guest_time,
    ability_solve,
    TRIM(opportunities) AS opportunities,
    TRIM(further_support) AS further_support,
    csat_count,   -- guest's real CSAT
    self_csat,    -- CSAT the agent predicted
    CASE
        WHEN self_csat = csat_count THEN 'Accurate'
        WHEN self_csat = 1 AND csat_count = 0 THEN 'Overestimated'
        WHEN self_csat = 0 AND csat_count = 1 THEN 'Underestimated'
    END AS self_perception_gap
FROM stg_self_audit;

-- validations, should return 0 rows / expected row counts
SELECT 'fact_csat rows with an invalid date' AS check_name, COUNT(*) AS n
FROM fact_csat WHERE response_date IS NULL
UNION ALL
SELECT 'fact_self_audit rows with an invalid date', COUNT(*)
FROM fact_self_audit WHERE audit_date IS NULL
UNION ALL
SELECT 'fact_csat total rows (expected 4395)', COUNT(*) FROM fact_csat
UNION ALL
SELECT 'fact_self_audit total rows (expected 117)', COUNT(*) FROM fact_self_audit
UNION ALL
SELECT 'fact_self_audit rows outside the self-audit date range', COUNT(*)
FROM fact_self_audit WHERE audit_date < DATE '2024-03-08' OR audit_date > DATE '2024-09-06';


-- SUPPORTING TABLE: one agent lookup table, used to connect the two
-- fact tables (fact-to-fact relationships aren't reliable in Power BI).
CREATE OR REPLACE TABLE dim_agent AS
SELECT DISTINCT
    agent_name,
    CASE WHEN agent_name IN (SELECT DISTINCT agent_name FROM fact_self_audit)
         THEN 'Audited agents' ELSE 'Non-audited agents' END AS agent_group
FROM (
    SELECT agent_name FROM fact_csat
    UNION
    SELECT agent_name FROM fact_self_audit
)
ORDER BY agent_name;

SELECT agent_group, COUNT(*) AS n_agents FROM dim_agent GROUP BY agent_group;


-- EXPORT: the 3 tables Power BI reads.
COPY (SELECT * FROM fact_csat)       TO 'data/clean/fact_csat.csv' (HEADER, DELIMITER ',');
COPY (SELECT * FROM fact_self_audit) TO 'data/clean/fact_self_audit.csv' (HEADER, DELIMITER ',');
COPY (SELECT * FROM dim_agent)       TO 'data/clean/dim_agent.csv' (HEADER, DELIMITER ',');
