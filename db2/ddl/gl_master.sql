-- =============================================================
-- GL_MASTER — General Ledger Master Table
-- Primary ledger table for all posted transactions.
-- Updated by COBOL program GLPOSTING via GL_POSTING_BATCH job.
-- =============================================================

CREATE TABLE ACME.GL_MASTER (
    GL_ACCOUNT_NO       CHAR(10)        NOT NULL,
    GL_PERIOD           CHAR(6)         NOT NULL,   -- YYYYMM
    GL_FISCAL_YEAR      SMALLINT        NOT NULL,
    COST_CENTER         CHAR(8)         NOT NULL,
    DEBIT_AMOUNT        DECIMAL(15,2)   DEFAULT 0,
    CREDIT_AMOUNT       DECIMAL(15,2)   DEFAULT 0,
    NET_BALANCE         DECIMAL(15,2)   GENERATED ALWAYS AS (DEBIT_AMOUNT - CREDIT_AMOUNT),
    POSTING_DATE        DATE            NOT NULL,
    POSTING_BATCH_ID    CHAR(12)        NOT NULL,   -- Links to batch run ID
    SOURCE_SYSTEM       CHAR(4)         NOT NULL,   -- ACCT, PAY, INV, AP, AR
    LAST_UPDATED        TIMESTAMP       NOT NULL DEFAULT CURRENT TIMESTAMP,
    UPDATED_BY          CHAR(8)         NOT NULL DEFAULT 'BATCH',
    PRIMARY KEY (GL_ACCOUNT_NO, GL_PERIOD, COST_CENTER, POSTING_BATCH_ID)
) IN GLDB.GLTS01
  ORGANIZE BY ROW;

CREATE INDEX ACME.IX_GL_MASTER_PERIOD
    ON ACME.GL_MASTER (GL_PERIOD, GL_FISCAL_YEAR);

CREATE INDEX ACME.IX_GL_MASTER_POSTDATE
    ON ACME.GL_MASTER (POSTING_DATE, SOURCE_SYSTEM);

CREATE INDEX ACME.IX_GL_MASTER_COSTCTR
    ON ACME.GL_MASTER (COST_CENTER, GL_ACCOUNT_NO);

COMMENT ON TABLE ACME.GL_MASTER IS
    'General Ledger master — all posted financial transactions. '
    'Updated nightly by GL_POSTING_BATCH (Tidal job 1003). '
    'Retention: 7 years per SOX compliance. '
    'Partitioned by GL_PERIOD for efficient period-end queries.';
