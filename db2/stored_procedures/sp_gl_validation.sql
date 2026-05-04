-- =============================================================
-- SP_GL_VALIDATION — GL Transaction Validation Stored Procedure
-- Called by Tidal job SP_GL_VALIDATION (job 2003) before
-- GL_POSTING_BATCH can run. Validates referential integrity
-- of staged transactions against chart of accounts.
-- =============================================================

CREATE OR REPLACE PROCEDURE ACME.SP_GL_VALIDATION (
    IN  p_extract_date  DATE,
    OUT p_valid_count   INTEGER,
    OUT p_reject_count  INTEGER,
    OUT p_return_code   INTEGER
)
LANGUAGE SQL
SPECIFIC SP_GL_VAL
MODIFIES SQL DATA
BEGIN
    DECLARE v_total_records  INTEGER DEFAULT 0;
    DECLARE v_invalid_acct   INTEGER DEFAULT 0;
    DECLARE v_invalid_cc     INTEGER DEFAULT 0;
    DECLARE v_dup_records    INTEGER DEFAULT 0;

    -- Count total records to validate
    SELECT COUNT(*)
      INTO v_total_records
      FROM ACME.GL_TRANSACTIONS
     WHERE EXTRACT_DATE = p_extract_date
       AND STATUS = 'E';

    -- Check for invalid account numbers (not in chart of accounts)
    UPDATE ACME.GL_TRANSACTIONS t
       SET STATUS = 'R',
           VALIDATION_RC = 10,
           UPDATED_TS = CURRENT TIMESTAMP
     WHERE t.EXTRACT_DATE = p_extract_date
       AND t.STATUS = 'E'
       AND NOT EXISTS (
           SELECT 1 FROM ACME.CHART_OF_ACCOUNTS c
            WHERE c.ACCOUNT_NO = t.GL_ACCOUNT_NO
              AND c.ACTIVE_FLAG = 'Y'
              AND c.EFFECTIVE_DATE <= t.TRANS_DATE
              AND (c.EXPIRY_DATE IS NULL OR c.EXPIRY_DATE > t.TRANS_DATE)
       );

    GET DIAGNOSTICS v_invalid_acct = ROW_COUNT;

    -- Check for missing cost centers on accounts that require them
    UPDATE ACME.GL_TRANSACTIONS t
       SET STATUS = 'R',
           VALIDATION_RC = 20,
           UPDATED_TS = CURRENT TIMESTAMP
     WHERE t.EXTRACT_DATE = p_extract_date
       AND t.STATUS = 'E'
       AND t.COST_CENTER = '        '
       AND EXISTS (
           SELECT 1 FROM ACME.CHART_OF_ACCOUNTS c
            WHERE c.ACCOUNT_NO = t.GL_ACCOUNT_NO
              AND c.COST_CENTER_REQD = 'Y'
       );

    GET DIAGNOSTICS v_invalid_cc = ROW_COUNT;

    -- Check for duplicate source document numbers within the same date
    UPDATE ACME.GL_TRANSACTIONS t
       SET STATUS = 'R',
           VALIDATION_RC = 30,
           UPDATED_TS = CURRENT TIMESTAMP
     WHERE t.EXTRACT_DATE = p_extract_date
       AND t.STATUS = 'E'
       AND t.SOURCE_DOC_NO IN (
           SELECT SOURCE_DOC_NO
             FROM ACME.GL_TRANSACTIONS
            WHERE EXTRACT_DATE = p_extract_date
              AND STATUS = 'E'
            GROUP BY SOURCE_DOC_NO, TRANS_DATE
           HAVING COUNT(*) > 1
       );

    GET DIAGNOSTICS v_dup_records = ROW_COUNT;

    -- Mark remaining records as validated
    UPDATE ACME.GL_TRANSACTIONS
       SET STATUS = 'V',
           VALIDATION_RC = 0,
           UPDATED_TS = CURRENT TIMESTAMP
     WHERE EXTRACT_DATE = p_extract_date
       AND STATUS = 'E';

    GET DIAGNOSTICS p_valid_count = ROW_COUNT;

    SET p_reject_count = v_invalid_acct + v_invalid_cc + v_dup_records;

    -- Return code: 0 = all valid, 4 = some rejected, 8 = all rejected
    IF p_reject_count = 0 THEN
        SET p_return_code = 0;
    ELSEIF p_valid_count > 0 THEN
        SET p_return_code = 4;
    ELSE
        SET p_return_code = 8;
    END IF;

    COMMIT;
END;

COMMENT ON SPECIFIC PROCEDURE ACME.SP_GL_VAL IS
    'Validates staged GL transactions before posting. Called by Tidal '
    'job SP_GL_VALIDATION (2003). RC=0 all valid, RC=4 partial, RC=8 all rejected.';
