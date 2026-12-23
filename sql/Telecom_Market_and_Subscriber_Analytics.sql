CREATE DATABASE IF NOT EXISTS trai_telecom_analytics
CHARACTER SET utf8mb4;

USE trai_telecom_analytics;

CREATE TABLE IF NOT EXISTS telecom_subscribers (

    reporting_month DATE NOT NULL,

    service_area VARCHAR(60) NOT NULL,

    operator VARCHAR(80) NOT NULL,

    subscriber_count BIGINT NULL,

    source_cell_status VARCHAR(20) NOT NULL,

    service_scope VARCHAR(100) NOT NULL,

    unit VARCHAR(30) NOT NULL,

    source_report VARCHAR(150) NOT NULL,

    press_release_no VARCHAR(20) NOT NULL,

    source_pdf_page SMALLINT UNSIGNED NOT NULL,

    source_table VARCHAR(150) NOT NULL,

    UNIQUE KEY uq_month_area_operator
    (reporting_month, service_area, operator)

);

SELECT COUNT(*)
FROM telecom_monthly_mobile_subscribers;

-- How has India's wireless mobile subscriber base changed between June and October 2026? -- 
SELECT COUNT(*) AS final_records
FROM telecom_subscribers;

WITH monthly_totals AS (
    SELECT
        reporting_month,
        SUM(subscriber_count) AS total_subscribers
    FROM telecom_subscribers
    GROUP BY reporting_month
),

monthly_comparison AS (
    SELECT
        reporting_month,
        total_subscribers,

        LAG(total_subscribers) OVER (
            ORDER BY reporting_month
        ) AS previous_subscribers

    FROM monthly_totals
)

SELECT
    DATE_FORMAT(reporting_month, '%b-%Y') AS month_label,

    total_subscribers,

    previous_subscribers,

    total_subscribers - previous_subscribers
        AS net_additions,

    ROUND(
        100.0 * (total_subscribers - previous_subscribers)
        / NULLIF(previous_subscribers, 0),
        3
    ) AS monthly_growth_pct

FROM monthly_comparison
ORDER BY reporting_month ASC;

-- Which telecom operators are gaining subscribers, and how has their market position changed between June and October 2026? --
WITH operator_totals AS (

    SELECT
        operator,

        SUM(
            CASE
                WHEN reporting_month = '2026-06-30'
                THEN subscriber_count
            END
        ) AS june_subscribers,

        SUM(
            CASE
                WHEN reporting_month = '2026-10-31'
                THEN subscriber_count
            END
        ) AS october_subscribers

    FROM telecom_subscribers
    GROUP BY operator
),

monthly_totals AS (

    SELECT
        reporting_month,
        SUM(subscriber_count) AS national_subscribers
    FROM telecom_subscribers
    GROUP BY reporting_month
),

market_comparison AS (

    SELECT
        o.operator,
        o.june_subscribers,
        o.october_subscribers,

        j.national_subscribers AS june_total,
        x.national_subscribers AS october_total

    FROM operator_totals o

    CROSS JOIN (
        SELECT national_subscribers
        FROM monthly_totals
        WHERE reporting_month = '2026-06-30'
    ) j

    CROSS JOIN (
        SELECT national_subscribers
        FROM monthly_totals
        WHERE reporting_month = '2026-10-31'
    ) x
)

SELECT
    operator,

    june_subscribers,
    october_subscribers,

    october_subscribers - june_subscribers
        AS net_additions,

    ROUND(
        100.0 * june_subscribers / june_total,
        6
    ) AS june_market_share_pct,

    ROUND(
        100.0 * october_subscribers / october_total,
        6
    ) AS october_market_share_pct,

    ROUND(
        100.0 * october_subscribers / october_total
        - 100.0 * june_subscribers / june_total,
        6
    ) AS market_share_change_pp

FROM market_comparison
ORDER BY october_subscribers DESC;

-- Which operators performed best in terms of subscriber additions and market-share gains? --
WITH operator_totals AS (
    SELECT
        operator,

        SUM(CASE
            WHEN reporting_month = '2026-06-30'
            THEN subscriber_count
        END) AS june_subscribers,

        SUM(CASE
            WHEN reporting_month = '2026-10-31'
            THEN subscriber_count
        END) AS october_subscribers

    FROM telecom_subscribers
    GROUP BY operator
),

national_totals AS (
    SELECT
        SUM(CASE
            WHEN reporting_month = '2026-06-30'
            THEN subscriber_count
        END) AS june_total,

        SUM(CASE
            WHEN reporting_month = '2026-10-31'
            THEN subscriber_count
        END) AS october_total

    FROM telecom_subscribers
),

operator_metrics AS (
    SELECT
        o.operator,
        o.june_subscribers,
        o.october_subscribers,

        o.october_subscribers - o.june_subscribers
            AS net_additions,

        100.0 * o.june_subscribers / n.june_total
            AS june_market_share,

        100.0 * o.october_subscribers / n.october_total
            AS october_market_share,

        100.0 * o.october_subscribers / n.october_total
        - 100.0 * o.june_subscribers / n.june_total
            AS market_share_change_pp

    FROM operator_totals o
    CROSS JOIN national_totals n
),

ranked_operators AS (
    SELECT
        *,

        CASE
            WHEN net_additions IS NOT NULL
            THEN RANK() OVER (
                ORDER BY net_additions DESC
            )
        END AS addition_rank,

        CASE
            WHEN market_share_change_pp IS NOT NULL
            THEN RANK() OVER (
                ORDER BY market_share_change_pp DESC
            )
        END AS market_share_rank

    FROM operator_metrics
)

SELECT
    operator,
    net_additions,
    market_share_change_pp,
    addition_rank,
    market_share_rank

FROM ranked_operators
ORDER BY addition_rank IS NULL, addition_rank;

-- Are telecom operators consistently gaining subscribers, or does their performance fluctuate from month to month? --
WITH operator_monthly AS (

    SELECT
        reporting_month,
        operator,
        SUM(subscriber_count) AS total_subscribers

    FROM telecom_subscribers

    GROUP BY
        reporting_month,
        operator
),

monthly_comparison AS (

    SELECT
        reporting_month,
        operator,
        total_subscribers,

        LAG(total_subscribers) OVER (
            PARTITION BY operator
            ORDER BY reporting_month
        ) AS previous_month_subscribers

    FROM operator_monthly
)

SELECT
    DATE_FORMAT(reporting_month, '%b-%Y') AS month_label,

    operator,

    total_subscribers,

    previous_month_subscribers,

    total_subscribers - previous_month_subscribers
        AS net_additions,

    ROUND(
        100.0 * (
            total_subscribers - previous_month_subscribers
        ) / NULLIF(previous_month_subscribers, 0),
        3
    ) AS monthly_growth_pct

FROM monthly_comparison

ORDER BY operator, reporting_month;

-- ach operator's market share for all five months and how that share changes month to month --
WITH operator_monthly AS (
    SELECT
        reporting_month,
        operator,
        SUM(subscriber_count) AS operator_subscribers
    FROM telecom_subscribers
    GROUP BY reporting_month, operator
),

national_monthly AS (
    SELECT
        reporting_month,
        SUM(subscriber_count) AS national_subscribers
    FROM telecom_subscribers
    GROUP BY reporting_month
),

market_share AS (
    SELECT
        o.reporting_month,
        o.operator,
        o.operator_subscribers,
        n.national_subscribers,
        ROUND(
            100.0 * o.operator_subscribers
            / NULLIF(n.national_subscribers, 0),
            6
        ) AS market_share_pct
    FROM operator_monthly o
    JOIN national_monthly n
        ON o.reporting_month = n.reporting_month
),

share_change AS (
    SELECT
        reporting_month,
        operator,
        operator_subscribers,
        national_subscribers,
        market_share_pct,
        LAG(market_share_pct) OVER (
            PARTITION BY operator
            ORDER BY reporting_month
        ) AS previous_month_share
    FROM market_share
)

SELECT
    DATE_FORMAT(reporting_month, '%b-%Y') AS month_label,
    operator,
    operator_subscribers,
    national_subscribers,
    market_share_pct,
    previous_month_share,
    ROUND(
        market_share_pct - previous_month_share,
        6
    ) AS share_change_pp
FROM share_change
ORDER BY operator, reporting_month;

-- Our next SQL analysis: Regional competitive landscape
-- We'll compare June and October 2026 across all 22 service areas. 
WITH lsa_operator_monthly AS (
    SELECT
        reporting_month,
        service_area,
        operator,
        SUM(subscriber_count) AS operator_subscribers
    FROM telecom_subscribers
    GROUP BY reporting_month, service_area, operator
),

lsa_market_shares AS (
    SELECT
        reporting_month,
        service_area,
        operator,
        operator_subscribers,

        100.0 * operator_subscribers /
        NULLIF(
            SUM(operator_subscribers) OVER (
                PARTITION BY reporting_month, service_area
            ),
            0
        ) AS market_share_pct

    FROM lsa_operator_monthly
),

lsa_ranked AS (
    SELECT
        reporting_month,
        service_area,
        operator,
        operator_subscribers,
        market_share_pct,

        DENSE_RANK() OVER (
            PARTITION BY reporting_month, service_area
            ORDER BY market_share_pct DESC
        ) AS market_rank

    FROM lsa_market_shares
    WHERE operator_subscribers IS NOT NULL
),

lsa_competition AS (
    SELECT
        reporting_month,
        service_area,

        MAX(
            CASE WHEN market_rank = 1
            THEN operator END
        ) AS market_leader,

        MAX(
            CASE WHEN market_rank = 1
            THEN market_share_pct END
        ) AS leader_share,

        MAX(
            CASE WHEN market_rank = 2
            THEN operator END
        ) AS runner_up,

        MAX(
            CASE WHEN market_rank = 2
            THEN market_share_pct END
        ) AS runner_up_share,

        ROUND(
            SUM(market_share_pct * market_share_pct),
            2
        ) AS hhi_score

    FROM lsa_ranked
    GROUP BY reporting_month, service_area
),

comparison AS (
    SELECT
        service_area,

        MAX(CASE
            WHEN reporting_month = '2026-06-30'
            THEN market_leader
        END) AS june_leader,

        MAX(CASE
            WHEN reporting_month = '2026-10-31'
            THEN market_leader
        END) AS october_leader,

        MAX(CASE
            WHEN reporting_month = '2026-06-30'
            THEN leader_share
        END) AS june_leader_share,

        MAX(CASE
            WHEN reporting_month = '2026-06-30'
            THEN runner_up
        END) AS june_runner_up,

        MAX(CASE
            WHEN reporting_month = '2026-06-30'
            THEN runner_up_share
        END) AS june_runner_up_share,

        MAX(CASE
            WHEN reporting_month = '2026-10-31'
            THEN leader_share
        END) AS october_leader_share,

        MAX(CASE
            WHEN reporting_month = '2026-10-31'
            THEN runner_up
        END) AS october_runner_up,

        MAX(CASE
            WHEN reporting_month = '2026-10-31'
            THEN runner_up_share
        END) AS october_runner_up_share,

        MAX(CASE
            WHEN reporting_month = '2026-06-30'
            THEN hhi_score
        END) AS june_hhi,

        MAX(CASE
            WHEN reporting_month = '2026-10-31'
            THEN hhi_score
        END) AS october_hhi

    FROM lsa_competition
    GROUP BY service_area
)

SELECT
    service_area,
    june_leader,
    october_leader,

    ROUND(june_leader_share, 4) AS june_leader_share,
    june_runner_up,
    ROUND(june_runner_up_share, 4) AS june_runner_up_share,

    ROUND(
        june_leader_share - june_runner_up_share, 4
    ) AS june_lead_gap_pp,

    ROUND(october_leader_share, 4) AS october_leader_share,
    october_runner_up,
    ROUND(october_runner_up_share, 4) AS october_runner_up_share,

    ROUND(
        october_leader_share - october_runner_up_share, 4
    ) AS october_lead_gap_pp,

    june_hhi,
    october_hhi,

    ROUND(october_hhi - june_hhi, 2) AS hhi_change,

    CASE
        WHEN june_leader = october_leader
        THEN 'No change'
        ELSE 'Leader changed'
    END AS leadership_change

FROM comparison
ORDER BY hhi_change DESC;

USE trai_telecom_analytics;

CREATE TABLE IF NOT EXISTS lsa_quarterly_wireless_metrics (
    reporting_quarter_end DATE NOT NULL,
    service_area VARCHAR(60) NOT NULL,
    circle_category VARCHAR(20) NOT NULL,
    prepaid_share_pct DECIMAL(5,2) NOT NULL,
    arpu_inr DECIMAL(7,2) NOT NULL,
    outgoing_sms_per_subscriber DECIMAL(6,2) NOT NULL,
    outgoing_mou_per_subscriber DECIMAL(7,2) NOT NULL,
    incoming_mou_per_subscriber DECIMAL(7,2) NOT NULL,
    total_mou_per_subscriber DECIMAL(7,2) NOT NULL,

    source_report VARCHAR(150) NOT NULL
        DEFAULT 'TRAI July-September 2026',

    source_table VARCHAR(150) NOT NULL
        DEFAULT 'Annexure 2.1 - LSA-wise Wireless Revenue and Usage',

    source_page SMALLINT UNSIGNED NOT NULL DEFAULT 127,

    PRIMARY KEY (reporting_quarter_end, service_area)
);

INSERT INTO lsa_quarterly_wireless_metrics (
    reporting_quarter_end,
    service_area,
    circle_category,
    prepaid_share_pct,
    arpu_inr,
    outgoing_sms_per_subscriber,
    outgoing_mou_per_subscriber,
    incoming_mou_per_subscriber,
    total_mou_per_subscriber
)
VALUES
('2026-09-30', 'Andhra Pradesh', 'Circle A', 85.24, 230, 6, 487, 482, 969),
('2026-09-30', 'Gujarat', 'Circle A', 80.68, 198, 13, 377, 369, 745),
('2026-09-30', 'Karnataka', 'Circle A', 70.19, 192, 7, 418, 414, 832),
('2026-09-30', 'Maharashtra', 'Circle A', 82.53, 210, 11, 401, 393, 793),
('2026-09-30', 'Tamil Nadu', 'Circle A', 84.06, 229, 5, 457, 457, 914),

('2026-09-30', 'Haryana', 'Circle B', 83.50, 169, 5, 421, 413, 833),
('2026-09-30', 'Kerala', 'Circle B', 91.83, 227, 3, 341, 346, 687),
('2026-09-30', 'Madhya Pradesh', 'Circle B', 88.03, 179, 8, 447, 445, 892),
('2026-09-30', 'Punjab', 'Circle B', 85.90, 201, 5, 393, 383, 776),
('2026-09-30', 'Rajasthan', 'Circle B', 88.50, 194, 7, 461, 467, 928),
('2026-09-30', 'U.P.(E)', 'Circle B', 90.27, 164, 7, 564, 575, 1139),
('2026-09-30', 'U.P.(W)', 'Circle B', 87.91, 187, 6, 467, 495, 962),
('2026-09-30', 'West Bengal', 'Circle B', 96.75, 204, 29, 564, 573, 1137),

('2026-09-30', 'Assam', 'Circle C', 85.95, 191, 15, 520, 523, 1043),
('2026-09-30', 'Bihar', 'Circle C', 86.62, 173, 7, 591, 614, 1205),
('2026-09-30', 'Himachal Pradesh', 'Circle C', 91.78, 203, 6, 485, 487, 972),
('2026-09-30', 'J & K', 'Circle C', 29.01, 197, 12, 542, 527, 1069),
('2026-09-30', 'North East', 'Circle C', 90.87, 216, 19, 475, 481, 956),
('2026-09-30', 'Odisha', 'Circle C', 85.69, 182, 10, 524, 530, 1054),

('2026-09-30', 'Kolkata', 'Metro', 84.69, 150, 6, 429, 416, 844),
('2026-09-30', 'Delhi', 'Metro', 51.08, 135, 4, 362, 319, 680),
('2026-09-30', 'Mumbai', 'Metro', 62.29, 165, 5, 350, 333, 683)

ON DUPLICATE KEY UPDATE
    circle_category = VALUES(circle_category),
    prepaid_share_pct = VALUES(prepaid_share_pct),
    arpu_inr = VALUES(arpu_inr),
    outgoing_sms_per_subscriber = VALUES(outgoing_sms_per_subscriber),
    outgoing_mou_per_subscriber = VALUES(outgoing_mou_per_subscriber),
    incoming_mou_per_subscriber = VALUES(incoming_mou_per_subscriber),
    total_mou_per_subscriber = VALUES(total_mou_per_subscriber);
    

SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT service_area) AS total_service_areas,
    MIN(arpu_inr) AS lowest_arpu,
    MAX(arpu_inr) AS highest_arpu
FROM lsa_quarterly_wireless_metrics
WHERE reporting_quarter_end = '2026-09-30';

USE trai_telecom_analytics;

WITH regional_metrics AS (
    SELECT
        service_area,
        circle_category,
        arpu_inr,
        prepaid_share_pct,
        outgoing_mou_per_subscriber,
        incoming_mou_per_subscriber,
        total_mou_per_subscriber,

        RANK() OVER (
            ORDER BY arpu_inr DESC
        ) AS arpu_rank,

        RANK() OVER (
            ORDER BY total_mou_per_subscriber DESC
        ) AS usage_rank,

        ROUND(AVG(arpu_inr) OVER (), 2)
            AS average_arpu_across_lsas,

        ROUND(AVG(total_mou_per_subscriber) OVER (), 2)
            AS average_mou_across_lsas

    FROM lsa_quarterly_wireless_metrics
    WHERE reporting_quarter_end = '2026-09-30'
)

SELECT
    service_area,
    circle_category,
    arpu_inr,
    arpu_rank,
    prepaid_share_pct,
    total_mou_per_subscriber,
    usage_rank,

    ROUND(
        arpu_inr - average_arpu_across_lsas, 2
    ) AS arpu_vs_lsa_average,

    CAST(usage_rank AS SIGNED)
	-
	CAST(arpu_rank AS SIGNED) AS arpu_rank_advantage,
    CASE
        WHEN arpu_inr >= average_arpu_across_lsas
         AND total_mou_per_subscriber >= average_mou_across_lsas
            THEN 'High ARPU / High Usage'

        WHEN arpu_inr >= average_arpu_across_lsas
         AND total_mou_per_subscriber < average_mou_across_lsas
            THEN 'High ARPU / Low Usage'

        WHEN arpu_inr < average_arpu_across_lsas
         AND total_mou_per_subscriber >= average_mou_across_lsas
            THEN 'Low ARPU / High Usage'

        ELSE 'Low ARPU / Low Usage'
    END AS regional_segment

FROM regional_metrics
ORDER BY arpu_rank;

/* Analysis: National Wireless Revenue and Usage Trends
   Source: TRAI, July-September 2026, Table 2.7, p.75
   Objective: Track revenue, voice usage and SMS indicators.
*/

USE trai_telecom_analytics;

CREATE TABLE IF NOT EXISTS national_wireless_kpi_trend (
    quarter_end DATE PRIMARY KEY,
    arpu_inr DECIMAL(7,2) NOT NULL,
    revenue_realization_per_gb_inr DECIMAL(7,2) NOT NULL,
    total_mou_per_subscriber INT NOT NULL,
    local_outgoing_mou INT NOT NULL,
    nld_outgoing_mou INT NOT NULL,
    ild_outgoing_mou DECIMAL(5,2) NOT NULL,
    outgoing_sms_per_subscriber DECIMAL(5,2) NOT NULL
);

REPLACE INTO national_wireless_kpi_trend VALUES
('2025-09-30', 183.13, 8.27, 963, 352, 130, 0.04, 10.58),
('2025-12-31', 184.98, 7.87, 962, 353, 128, 0.04, 9.43),
('2026-03-31', 184.91, 7.51, 959, 350, 129, 0.03, 8.40),
('2026-06-30', 187.12, 7.13, 933, 345, 121, 0.03, 8.79),
('2026-09-30', 190.34, 6.95, 924, 336, 126, 0.03, 8.44);


/* Analysis: National Wireless Data Consumption
   Source: TRAI, July-September 2026, Key Highlights
   Objective: Compare June and September data consumption.
*/

CREATE TABLE IF NOT EXISTS national_data_consumption (
    quarter_end DATE PRIMARY KEY,
    data_subscribers_million DECIMAL(9,2) NOT NULL,
    quarterly_data_usage_pb INT NOT NULL,
    avg_data_usage_gb_per_subscriber_month DECIMAL(6,2) NOT NULL
);

REPLACE INTO national_data_consumption VALUES
('2026-06-30', 1045.55, 84424, 28.39),
('2026-09-30', 1064.93, 88785, 29.38);

SELECT
    COUNT(*) AS total_quarters,
    MIN(quarter_end) AS first_quarter,
    MAX(quarter_end) AS latest_quarter
FROM national_wireless_kpi_trend;

SELECT
    COUNT(*) AS total_records
FROM national_data_consumption;

/* Analysis: National Wireless Revenue and Usage Trends
   Objective: Compare quarterly changes in revenue and usage.
   Source: TRAI, Table 2.7, September 2026.
*/

WITH quarterly_comparison AS (
    SELECT
        quarter_end,
        arpu_inr,
        revenue_realization_per_gb_inr,
        total_mou_per_subscriber,
        outgoing_sms_per_subscriber,

        LAG(arpu_inr) OVER (
            ORDER BY quarter_end
        ) AS previous_arpu,

        LAG(revenue_realization_per_gb_inr) OVER (
            ORDER BY quarter_end
        ) AS previous_revenue_per_gb,

        LAG(total_mou_per_subscriber) OVER (
            ORDER BY quarter_end
        ) AS previous_mou,

        LAG(outgoing_sms_per_subscriber) OVER (
            ORDER BY quarter_end
        ) AS previous_sms

    FROM national_wireless_kpi_trend
)

SELECT
    DATE_FORMAT(quarter_end, '%b-%Y') AS reporting_quarter,

    arpu_inr,
    ROUND(arpu_inr - previous_arpu, 2) AS arpu_change,
    ROUND(
        100.0 * (arpu_inr - previous_arpu)
        / NULLIF(previous_arpu, 0), 2
    ) AS arpu_growth_pct,

    revenue_realization_per_gb_inr,
    ROUND(
        revenue_realization_per_gb_inr - previous_revenue_per_gb, 2
    ) AS revenue_per_gb_change,

    total_mou_per_subscriber,
    total_mou_per_subscriber - previous_mou AS mou_change,

    outgoing_sms_per_subscriber,
    ROUND(
        outgoing_sms_per_subscriber - previous_sms, 2
    ) AS sms_change

FROM quarterly_comparison
ORDER BY quarter_end;

-- Are subscribers consuming more mobile data, and is total data consumption growing faster than the subscriber base? --
/* Analysis: National Mobile Data Consumption Trends
   Objective: Compare data subscribers and consumption.
   Source: TRAI, September 2026 quarterly report.
*/

WITH data_comparison AS (
    SELECT
        quarter_end,
        data_subscribers_million,
        quarterly_data_usage_pb,
        avg_data_usage_gb_per_subscriber_month,

        LAG(data_subscribers_million) OVER (
            ORDER BY quarter_end
        ) AS previous_data_subscribers,

        LAG(quarterly_data_usage_pb) OVER (
            ORDER BY quarter_end
        ) AS previous_data_usage_pb,

        LAG(avg_data_usage_gb_per_subscriber_month) OVER (
            ORDER BY quarter_end
        ) AS previous_avg_data_usage

    FROM national_data_consumption
)

SELECT
    DATE_FORMAT(quarter_end, '%b-%Y') AS reporting_quarter,

    data_subscribers_million,
    ROUND(
        data_subscribers_million - previous_data_subscribers, 2
    ) AS subscriber_change_million,

    ROUND(
        100.0 * (data_subscribers_million - previous_data_subscribers)
        / NULLIF(previous_data_subscribers, 0), 2
    ) AS subscriber_growth_pct,

    quarterly_data_usage_pb,
    quarterly_data_usage_pb - previous_data_usage_pb
        AS data_usage_change_pb,

    ROUND(
        100.0 * (quarterly_data_usage_pb - previous_data_usage_pb)
        / NULLIF(previous_data_usage_pb, 0), 2
    ) AS data_usage_growth_pct,

    avg_data_usage_gb_per_subscriber_month,

    ROUND(
        avg_data_usage_gb_per_subscriber_month - previous_avg_data_usage, 2
    ) AS avg_data_usage_change_gb,

    ROUND(
        100.0 * (
            avg_data_usage_gb_per_subscriber_month - previous_avg_data_usage
        ) / NULLIF(previous_avg_data_usage, 0), 2
    ) AS avg_data_usage_growth_pct

FROM data_comparison
ORDER BY quarter_end;

/* Analysis: Integrated National Revenue and Usage
   Objective: Compare revenue and customer usage trends.
   Source: TRAI, June and September 2026.
*/

USE trai_telecom_analytics;

WITH combined_metrics AS (
    SELECT
        k.quarter_end,
        k.arpu_inr,
        k.revenue_realization_per_gb_inr,
        k.total_mou_per_subscriber,

        d.data_subscribers_million,
        d.quarterly_data_usage_pb,
        d.avg_data_usage_gb_per_subscriber_month

    FROM national_wireless_kpi_trend k
    INNER JOIN national_data_consumption d
        ON k.quarter_end = d.quarter_end
),

quarterly_comparison AS (
    SELECT
        *,

        LAG(arpu_inr) OVER (
            ORDER BY quarter_end
        ) AS previous_arpu,

        LAG(revenue_realization_per_gb_inr) OVER (
            ORDER BY quarter_end
        ) AS previous_revenue_per_gb,

        LAG(total_mou_per_subscriber) OVER (
            ORDER BY quarter_end
        ) AS previous_mou,

        LAG(data_subscribers_million) OVER (
            ORDER BY quarter_end
        ) AS previous_data_subscribers,

        LAG(quarterly_data_usage_pb) OVER (
            ORDER BY quarter_end
        ) AS previous_data_usage_pb,

        LAG(avg_data_usage_gb_per_subscriber_month) OVER (
            ORDER BY quarter_end
        ) AS previous_avg_data_usage

    FROM combined_metrics
)

SELECT
    DATE_FORMAT(quarter_end, '%b-%Y') AS reporting_quarter,

    ROUND(arpu_inr - previous_arpu, 2)
        AS arpu_change_inr,

    ROUND(
        100.0 * (arpu_inr - previous_arpu)
        / NULLIF(previous_arpu, 0), 2
    ) AS arpu_growth_pct,

    ROUND(
        revenue_realization_per_gb_inr - previous_revenue_per_gb, 2
    ) AS revenue_per_gb_change_inr,

    ROUND(total_mou_per_subscriber - previous_mou, 2)
        AS voice_usage_change,

    ROUND(
        data_subscribers_million - previous_data_subscribers, 2
    ) AS data_subscriber_change_million,

    quarterly_data_usage_pb - previous_data_usage_pb
        AS total_data_usage_change_pb,

    ROUND(
        avg_data_usage_gb_per_subscriber_month - previous_avg_data_usage, 2
    ) AS avg_data_usage_change_gb

FROM quarterly_comparison
ORDER BY quarter_end;

/* Audit 01: Verify record counts across project tables */

USE trai_telecom_analytics;

SELECT
    'telecom_subscribers' AS table_name,
    COUNT(*) AS total_records
FROM telecom_subscribers

UNION ALL

SELECT
    'telecom_subscribers_staging',
    COUNT(*)
FROM telecom_subscribers_staging

UNION ALL

SELECT
    'lsa_quarterly_wireless_metrics',
    COUNT(*)
FROM lsa_quarterly_wireless_metrics

UNION ALL

SELECT
    'national_wireless_kpi_trend',
    COUNT(*)
FROM national_wireless_kpi_trend

UNION ALL

SELECT
    'national_data_consumption',
    COUNT(*)
FROM national_data_consumption;

/* Audit 02: Check monthly subscriber coverage */

USE trai_telecom_analytics;

SELECT
    DATE_FORMAT(reporting_month, '%b-%Y') AS reporting_month,
    COUNT(*) AS total_records,
    COUNT(DISTINCT service_area) AS service_areas,
    COUNT(DISTINCT operator) AS operators
FROM telecom_subscribers
GROUP BY reporting_month
ORDER BY reporting_month;

/* Audit 03: Verify subscriber value status */

USE trai_telecom_analytics;

SELECT
    source_cell_status,
    COUNT(*) AS total_records,
    SUM(subscriber_count IS NULL) AS null_values,
    SUM(subscriber_count = 0) AS zero_values
FROM telecom_subscribers
GROUP BY source_cell_status
ORDER BY source_cell_status;

/* Audit 04: Identify duplicate subscriber records */

SELECT
    reporting_month,
    service_area,
    operator,
    COUNT(*) AS duplicate_count
FROM telecom_subscribers
GROUP BY
    reporting_month,
    service_area,
    operator
HAVING COUNT(*) > 1;

/* Audit 05: Check service-area consistency across datasets */

USE trai_telecom_analytics;

SELECT
    'ARPU area missing from subscriber data' AS check_type,
    a.service_area AS unmatched_service_area
FROM lsa_quarterly_wireless_metrics a
LEFT JOIN (
    SELECT DISTINCT service_area
    FROM telecom_subscribers
) s
    ON a.service_area = s.service_area
WHERE s.service_area IS NULL

UNION ALL

SELECT
    'Subscriber area missing from ARPU data' AS check_type,
    s.service_area AS unmatched_service_area
FROM (
    SELECT DISTINCT service_area
    FROM telecom_subscribers
) s
LEFT JOIN (
    SELECT DISTINCT service_area
    FROM lsa_quarterly_wireless_metrics
) a
    ON s.service_area = a.service_area
WHERE a.service_area IS NULL

ORDER BY check_type, unmatched_service_area;

/* Audit 06: Reconcile national subscriber totals */

USE trai_telecom_analytics;

SELECT
    DATE_FORMAT(reporting_month, '%b-%Y') AS reporting_month,
    COUNT(*) AS total_records,
    COUNT(subscriber_count) AS numeric_records,
    SUM(subscriber_count) AS national_subscriber_total,

    SUM(
        CASE WHEN source_cell_status = 'reported_zero'
        THEN 1 ELSE 0 END
    ) AS reported_zero_records,

    SUM(
        CASE WHEN source_cell_status IN ('blank', 'printed_dash')
        THEN 1 ELSE 0 END
    ) AS unavailable_records

FROM telecom_subscribers
GROUP BY reporting_month
ORDER BY reporting_month;

/* Audit 07A: Regional ARPU dataset validation */

SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT service_area) AS distinct_areas,
    COUNT(DISTINCT circle_category) AS circle_categories,
    MIN(arpu_inr) AS lowest_arpu,
    MAX(arpu_inr) AS highest_arpu,
    MIN(prepaid_share_pct) AS lowest_prepaid_share,
    MAX(prepaid_share_pct) AS highest_prepaid_share,
    MIN(total_mou_per_subscriber) AS lowest_total_mou,
    MAX(total_mou_per_subscriber) AS highest_total_mou,
    SUM(arpu_inr IS NULL) AS missing_arpu_values
FROM lsa_quarterly_wireless_metrics
WHERE reporting_quarter_end = '2026-09-30';

/* Audit 07B: National wireless KPI source values */

SELECT *
FROM national_wireless_kpi_trend
ORDER BY quarter_end;

/* Audit 07C: National data consumption source values */

SELECT *
FROM national_data_consumption
ORDER BY quarter_end;

/* Analysis: Provider-wise Access Services AGR
   Objective: Compare quarterly regulatory revenue.
   Source: TRAI, Table 3.3, printed page 79.
   Unit: ₹ crore.
*/

USE trai_telecom_analytics;

CREATE TABLE IF NOT EXISTS provider_access_agr (
    quarter_end DATE NOT NULL,
    provider_name VARCHAR(120) NOT NULL,
    agr_crore DECIMAL(12,2) NULL,

    source_report VARCHAR(150) NOT NULL
        DEFAULT 'TRAI July-September 2026',

    source_table VARCHAR(150) NOT NULL
        DEFAULT 'Table 3.3 - Access Services AGR',

    source_report_page SMALLINT UNSIGNED NOT NULL DEFAULT 79,

    PRIMARY KEY (quarter_end, provider_name)
);

INSERT IGNORE INTO provider_access_agr (
    quarter_end,
    provider_name,
    agr_crore
)
VALUES

-- September 2025
('2025-09-30', 'Reliance Jio Infocomm Ltd.', 30573.37),
('2025-09-30', 'Bharti Group', 27720.14),
('2025-09-30', 'Vodafone Idea Ltd.', 8062.17),
('2025-09-30', 'BSNL', 2020.55),
('2025-09-30', 'Tata Teleservices Ltd. & TTML', 737.95),
('2025-09-30', 'Reliance Group', 39.26),
('2025-09-30', 'ZVC India Pvt. Ltd.', 2.43),
('2025-09-30', 'Transmedia DigiComm Pvt. Ltd.', 11.23),
('2025-09-30', 'Veeno Communications Pvt Ltd', 0.31),
('2025-09-30', 'Simple Telecom Pvt. Ltd.', 2.84),

-- June 2026
('2026-06-30', 'Reliance Jio Infocomm Ltd.', 33226.12),
('2026-06-30', 'Bharti Group', 29803.04),
('2026-06-30', 'Vodafone Idea Ltd.', 8448.09),
('2026-06-30', 'BSNL', 2117.44),
('2026-06-30', 'Tata Teleservices Ltd. & TTML', 760.31),
('2026-06-30', 'Reliance Group', NULL),
('2026-06-30', 'ZVC India Pvt. Ltd.', 5.26),
('2026-06-30', 'Transmedia DigiComm Pvt. Ltd.', 9.26),
('2026-06-30', 'Veeno Communications Pvt Ltd', 5.39),
('2026-06-30', 'Simple Telecom Pvt. Ltd.', 2.91),

-- September 2026
('2026-09-30', 'Reliance Jio Infocomm Ltd.', 33879.15),
('2026-09-30', 'Bharti Group', 30811.36),
('2026-09-30', 'Vodafone Idea Ltd.', 8488.05),
('2026-09-30', 'BSNL', 2058.16),
('2026-09-30', 'Tata Teleservices Ltd. & TTML', 796.64),
('2026-09-30', 'Reliance Group', 38.83),
('2026-09-30', 'ZVC India Pvt. Ltd.', 11.84),
('2026-09-30', 'Transmedia DigiComm Pvt. Ltd.', 9.71),
('2026-09-30', 'Veeno Communications Pvt Ltd', 7.22),
('2026-09-30', 'Simple Telecom Pvt. Ltd.', 6.83);

/* Audit 08: Verify provider AGR records */

SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT provider_name) AS total_providers,
    COUNT(agr_crore) AS reported_values,
    SUM(agr_crore IS NULL) AS unavailable_values,
    MIN(agr_crore) AS lowest_agr,
    MAX(agr_crore) AS highest_agr
FROM provider_access_agr;

/* Analysis: Provider-wise Access Services AGR Performance
   Objective: Compare provider revenue and growth.
   Source: TRAI, Table 3.3, September 2026.
   Unit: ₹ crore.
*/

USE trai_telecom_analytics;

WITH provider_comparison AS (
    SELECT
        provider_name,

        MAX(CASE
            WHEN quarter_end = '2025-09-30'
            THEN agr_crore
        END) AS sep_2025_agr,

        MAX(CASE
            WHEN quarter_end = '2026-06-30'
            THEN agr_crore
        END) AS june_2026_agr,

        MAX(CASE
            WHEN quarter_end = '2026-09-30'
            THEN agr_crore
        END) AS sep_2026_agr

    FROM provider_access_agr
    GROUP BY provider_name
)

SELECT
    provider_name,

    sep_2025_agr,
    june_2026_agr,
    sep_2026_agr,

    ROUND(
        sep_2026_agr - june_2026_agr, 2
    ) AS qoq_change_crore,

    ROUND(
        100.0 * (sep_2026_agr - june_2026_agr)
        / NULLIF(june_2026_agr, 0), 2
    ) AS qoq_growth_pct,

    ROUND(
        sep_2026_agr - sep_2025_agr, 2
    ) AS yoy_change_crore,

    ROUND(
        100.0 * (sep_2026_agr - sep_2025_agr)
        / NULLIF(sep_2025_agr, 0), 2
    ) AS yoy_growth_pct,

    RANK() OVER (
        ORDER BY sep_2026_agr DESC
    ) AS revenue_rank

FROM provider_comparison
ORDER BY revenue_rank;

/* Audit 09: Reconcile provider AGR with Access Services total */

WITH published_totals AS (
    SELECT '2025-09-30' AS quarter_end, 69229.89 AS official_agr
    UNION ALL
    SELECT '2026-06-30', 74456.60
    UNION ALL
    SELECT '2026-09-30', 76126.12
),

provider_totals AS (
    SELECT
        quarter_end,
        SUM(agr_crore) AS top_ten_agr,
        COUNT(agr_crore) AS reported_providers,
        COUNT(*) AS listed_providers
    FROM provider_access_agr
    GROUP BY quarter_end
)

SELECT
    p.quarter_end,
    p.top_ten_agr,
    p.reported_providers,
    p.listed_providers,
    t.official_agr,

    ROUND(t.official_agr - p.top_ten_agr, 2)
        AS unreconciled_difference

FROM provider_totals p
JOIN published_totals t
    ON p.quarter_end = t.quarter_end
ORDER BY p.quarter_end;

/* Audit 10: Provider financial data completeness */

USE trai_telecom_analytics;

SELECT
    DATE_FORMAT(quarter_end, '%b-%Y') AS reporting_quarter,
    COUNT(*) AS listed_providers,
    COUNT(DISTINCT provider_name) AS distinct_providers,
    COUNT(agr_crore) AS reported_values,
    SUM(agr_crore IS NULL) AS unavailable_values,
    SUM(agr_crore < 0) AS negative_values

FROM provider_access_agr
GROUP BY quarter_end
ORDER BY quarter_end;
