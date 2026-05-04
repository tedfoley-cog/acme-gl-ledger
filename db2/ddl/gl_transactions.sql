-- =============================================================
-- GL_TRANSACTIONS — Daily Transaction Staging Table
-- Populated by ACCT_DAILY_EXTRACT (COBOL program ACCTEXTRACT).
-- Read by ACCT_VALIDATION and GL_POSTING_BATCH.
-- =============================================================

CREATE TABLE ACME.GL_TRANSACTIONS (
    TRANS_ID            BIGINT          NOT NULL GENERATED ALWAYS AS IDENTITY,
    TRANS_DATE          DATE            NOT NULL,
    EXTRACT_DATE        DATE            NOT NULL,
    GL_ACCOUNT_NO       CHAR(10)        NOT NULL,
    COST_CENTER         CHAR(8)         NOT NULL,
    TRANS_TYPE          CHAR(2)         NOT NULL,   -- DR=Debit, CR=Credit
    AMOUNT              DECIMAL(15,2)   NOT NULL,
    CURRENCY_CODE       CHAR(3)         NOT NULL DEFAULT 'USD',
    DESCRIPTION         VARCHAR(80),
    SOURCE_DOC_NO       CHAR(15),                   -- Invoice/PO/Journal number
    SOURCE_SYSTEM       CHAR(4)         NOT NULL,   -- ACCT, PAY, INV, AP, AR
    BATCH_SEQ_NO        INTEGER         NOT NULL,   -- Sequence within extract batch
    STATUS              CHAR(1)         NOT NULL DEFAULT 'E',
                                                     -- E=Extracted, V=Validated,
                                                     -- P=Posted, R=Rejected
    VALIDATION_RC       SMALLINT,                    -- Return code from validation
    POSTING_BATCH_ID    CHAR(12),                    -- Assigned during posting
    CREATED_TS          TIMESTAMP       NOT NULL DEFAULT CURRENT TIMESTAMP,
    UPDATED_TS          TIMESTAMP       NOT NULL DEFAULT CURRENT TIMESTAMP,
    PRIMARY KEY (TRANS_ID)
) IN ACCTDB.ACCTTS01
  ORGANIZE BY ROW;

CREATE INDEX ACME.IX_GLTRANS_DATE
    ON ACME.GL_TRANSACTIONS (TRANS_DATE, STATUS);

CREATE INDEX ACME.IX_GLTRANS_ACCT
    ON ACME.GL_TRANSACTIONS (GL_ACCOUNT_NO, TRANS_DATE);

CREATE INDEX ACME.IX_GLTRANS_BATCH
    ON ACME.GL_TRANSACTIONS (POSTING_BATCH_ID)
    WHERE POSTING_BATCH_ID IS NOT NULL;

COMMENT ON TABLE ACME.GL_TRANSACTIONS IS
    'Daily transaction staging. Populated by ACCT_DAILY_EXTRACT (Tidal job 1001), '
    'validated by ACCT_VALIDATION (job 1002), posted to GL_MASTER by '
    'GL_POSTING_BATCH (job 1003). Records transition: E -> V -> P (or R).';
