# ACME General Ledger System

Legacy General Ledger application backing the enterprise's daily financial batch processing. This system manages the chart of accounts, transaction posting, sub-ledger reconciliation, and GL reporting.

## Architecture

- **Database**: IBM DB2 for z/OS (GLDB, ACCTDB)
- **Batch layer**: COBOL programs invoked via JCL on z/OS (scheduled by Tidal Workload Automation)
- **Application layer**: Java/Spring service for GL inquiry and reporting
- **Stored procedures**: DB2 native stored procedures for validation and aggregation

## Key Components

| Component | Description |
|---|---|
| `db2/ddl/` | DB2 table definitions — GL_MASTER, GL_TRANSACTIONS, CHART_OF_ACCOUNTS, GL_CONTROL_TOTALS |
| `db2/stored_procedures/` | DB2 stored procedures called by batch jobs (SP_GL_VALIDATION, SP_GL_PERIOD_CLOSE) |
| `src/main/java/` | Spring Boot GL inquiry service (read-only API for dashboards and reporting) |
| `config/` | DB2 connection configs, batch job parameters, environment-specific properties |

## Batch Integration

This system is tightly coupled to the Tidal batch job schedule. The following jobs interact directly with GL tables and stored procedures:

- `ACCT_DAILY_EXTRACT` — reads from `GL_TRANSACTIONS` and `ACCTDB.DAILY_TRANS`
- `ACCT_VALIDATION` — calls `SP_GL_VALIDATION` to verify referential integrity
- `GL_POSTING_BATCH` — writes to `GL_MASTER` and `GL_CONTROL_TOTALS`
- `GL_REPORT_DAILY` — reads from `GL_MASTER` to generate summary reports
- `EOD_RECONCILIATION` — reads `GL_CONTROL_TOTALS` to verify sub-ledger balance

## Local Development

```bash
# Build the inquiry service
./mvnw spring-boot:run

# Run stored procedure tests (requires DB2 connection)
db2 -tvf db2/stored_procedures/test_sp_gl_validation.sql
```
