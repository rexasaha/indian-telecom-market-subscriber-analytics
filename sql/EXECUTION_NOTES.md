# SQL execution notes

- Database platform: MySQL 8.0 or compatible. The script uses CTEs and window functions such as `LAG`, `RANK` and `DENSE_RANK`.
- The supplied SQL file is an analysis script, not a complete source-data ingestion pipeline.
- Before running all sections, import/create the source table `telecom_monthly_mobile_subscribers`, the staging table `telecom_subscribers_staging`, and populate `telecom_subscribers` with the cleaned 660 monthly subscriber records.
- The audit section checks both `telecom_subscribers` and `telecom_subscribers_staging`; those objects must exist before that section is run.
- Run the sections in order and validate row counts and reconciliation queries before relying on the outputs.
