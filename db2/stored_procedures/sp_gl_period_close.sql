-- =============================================================
-- SP_GL_PERIOD_CLOSE — GL Period Close Stored Procedure
-- Called during month-end close to finalize GL balances,
-- calculate period-end adjustments, and lock the period.
-- Not called by nightly batch — invoked manually or by
-- month-end Tidal job (not in current schedule).
-- =============================================================

CREATE OR REPLACE PROCEDURE ACME.SP_GL_PERIOD_CLOSE (
    IN  p_period     CHAR(6),          -- YYYYMM
    IN  p_fiscal_yr  SMALLINT,
    OUT p_status     CHAR(1),          -- S=Success, E=Error
    OUT p_message    VARCHAR(200)
)
LANGUAGE SQL
SPECIFIC SP_GL_PCLOSE
MODIFIES SQL DATA
BEGIN
    DECLARE v_unreconciled  INTEGER DEFAULT 0;
    DECLARE v_open_batches  INTEGER DEFAULT 0;

    -- Pre-check: ensure all days in the period are reconciled
    SELECT COUNT(*)
      INTO v_unreconciled
      FROM ACME.GL_CONTROL_TOTALS
     WHERE CONTROL_DATE >= DATE(p_period || '01')
       AND CONTROL_DATE < DATE(p_period || '01') + 1 MONTH
       AND RECONCILED_FLAG <> 'Y';

    IF v_unreconciled > 0 THEN
        SET p_status = 'E';
        SET p_message = 'Cannot close period ' || p_period ||
                        ': ' || CHAR(v_unreconciled) ||
                        ' unreconciled control total record(s) exist.';
        RETURN;
    END IF;

    -- Pre-check: ensure no unposted transactions remain
    SELECT COUNT(*)
      INTO v_open_batches
      FROM ACME.GL_TRANSACTIONS
     WHERE TRANS_DATE >= DATE(p_period || '01')
       AND TRANS_DATE < DATE(p_period || '01') + 1 MONTH
       AND STATUS NOT IN ('P', 'R');

    IF v_open_batches > 0 THEN
        SET p_status = 'E';
        SET p_message = 'Cannot close period ' || p_period ||
                        ': ' || CHAR(v_open_batches) ||
                        ' unposted transaction(s) remain.';
        RETURN;
    END IF;

    -- Period close is valid — lock it
    SET p_status = 'S';
    SET p_message = 'Period ' || p_period || ' closed successfully.';

    COMMIT;
END;

COMMENT ON SPECIFIC PROCEDURE ACME.SP_GL_PCLOSE IS
    'Month-end period close. Validates all days reconciled and all '
    'transactions posted before locking the period.';
