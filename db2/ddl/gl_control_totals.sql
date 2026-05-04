-- =============================================================
-- GL_CONTROL_TOTALS — Daily Control Totals for Reconciliation
-- Written by GL_POSTING_BATCH, read by EOD_RECONCILIATION.
-- Each row represents one sub-ledger's daily control totals.
-- =============================================================

CREATE TABLE ACME.GL_CONTROL_TOTALS (
    CONTROL_DATE        DATE            NOT NULL,
    SUB_LEDGER          CHAR(4)         NOT NULL,   -- ACCT, PAY, INV, AP, AR
    TOTAL_DEBITS        DECIMAL(17,2)   NOT NULL,
    TOTAL_CREDITS       DECIMAL(17,2)   NOT NULL,
    NET_AMOUNT          DECIMAL(17,2)   GENERATED ALWAYS AS (TOTAL_DEBITS - TOTAL_CREDITS),
    RECORD_COUNT        INTEGER         NOT NULL,
    POSTING_BATCH_ID    CHAR(12)        NOT NULL,
    HASH_TOTAL          DECIMAL(20,0),               -- Hash of account numbers
    RECONCILED_FLAG     CHAR(1)         NOT NULL DEFAULT 'N',
                                                      -- N=Not reconciled, Y=Reconciled,
                                                      -- X=Exception
    RECONCILED_TS       TIMESTAMP,
    EXCEPTION_CODE      CHAR(4),                      -- Set by EOD_RECONCILIATION
    CREATED_TS          TIMESTAMP       NOT NULL DEFAULT CURRENT TIMESTAMP,
    PRIMARY KEY (CONTROL_DATE, SUB_LEDGER)
) IN GLDB.CTLTS01;

COMMENT ON TABLE ACME.GL_CONTROL_TOTALS IS
    'Daily control totals per sub-ledger. Written by GL_POSTING_BATCH '
    '(Tidal job 1003). Read and reconciled by EOD_RECONCILIATION (job 3001). '
    'An exception (RECONCILED_FLAG=X) blocks the regulatory feed.';
