-- =============================================================
-- CHART_OF_ACCOUNTS — Account Master
-- Reference table used by ACCTEXTRACT and GLPOSTING COBOL
-- programs for account validation and classification.
-- =============================================================

CREATE TABLE ACME.CHART_OF_ACCOUNTS (
    ACCOUNT_NO          CHAR(10)        NOT NULL,
    ACCOUNT_NAME        VARCHAR(60)     NOT NULL,
    ACCOUNT_TYPE        CHAR(1)         NOT NULL,   -- A=Asset, L=Liability,
                                                     -- E=Equity, R=Revenue, X=Expense
    ACCOUNT_CLASS       CHAR(3)         NOT NULL,   -- BSA=Balance Sheet Asset,
                                                     -- BSL=Balance Sheet Liability,
                                                     -- ISR=Income Stmt Revenue,
                                                     -- ISX=Income Stmt Expense
    PARENT_ACCOUNT      CHAR(10),                    -- Rollup hierarchy
    COST_CENTER_REQD    CHAR(1)         NOT NULL DEFAULT 'Y',
    ACTIVE_FLAG         CHAR(1)         NOT NULL DEFAULT 'Y',
    EFFECTIVE_DATE      DATE            NOT NULL,
    EXPIRY_DATE         DATE,
    CREATED_TS          TIMESTAMP       NOT NULL DEFAULT CURRENT TIMESTAMP,
    PRIMARY KEY (ACCOUNT_NO)
) IN GLDB.REFTS01;

CREATE INDEX ACME.IX_COA_TYPE
    ON ACME.CHART_OF_ACCOUNTS (ACCOUNT_TYPE, ACTIVE_FLAG);

COMMENT ON TABLE ACME.CHART_OF_ACCOUNTS IS
    'Account master reference table. Validated against during '
    'ACCT_DAILY_EXTRACT and ACCT_VALIDATION batch runs.';
