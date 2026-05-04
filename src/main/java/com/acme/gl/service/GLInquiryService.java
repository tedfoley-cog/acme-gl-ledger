package com.acme.gl.service;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/**
 * GL Inquiry Service — read-only access to General Ledger data.
 *
 * Used by the reporting dashboard and GL_REPORT_DAILY batch job
 * to query posted balances, control totals, and transaction history.
 *
 * This service does NOT modify GL data. All writes go through
 * the COBOL batch programs (GLPOSTING) scheduled by Tidal.
 */
@Service
public class GLInquiryService {

    @Autowired
    private JdbcTemplate jdbcTemplate;

    /**
     * Get GL balances for a given period and optional cost center filter.
     */
    public List<Map<String, Object>> getBalancesByPeriod(String period, String costCenter) {
        String sql = "SELECT GL_ACCOUNT_NO, COST_CENTER, "
                   + "SUM(DEBIT_AMOUNT) AS TOTAL_DEBITS, "
                   + "SUM(CREDIT_AMOUNT) AS TOTAL_CREDITS, "
                   + "SUM(DEBIT_AMOUNT) - SUM(CREDIT_AMOUNT) AS NET_BALANCE "
                   + "FROM ACME.GL_MASTER "
                   + "WHERE GL_PERIOD = ? "
                   + (costCenter != null ? "AND COST_CENTER = ? " : "")
                   + "GROUP BY GL_ACCOUNT_NO, COST_CENTER "
                   + "ORDER BY GL_ACCOUNT_NO";

        if (costCenter != null) {
            return jdbcTemplate.queryForList(sql, period, costCenter);
        }
        return jdbcTemplate.queryForList(sql, period);
    }

    /**
     * Get daily control totals for reconciliation status display.
     * Used by operations dashboard to monitor EOD_RECONCILIATION results.
     */
    public List<Map<String, Object>> getControlTotals(LocalDate fromDate, LocalDate toDate) {
        String sql = "SELECT CONTROL_DATE, SUB_LEDGER, TOTAL_DEBITS, TOTAL_CREDITS, "
                   + "NET_AMOUNT, RECORD_COUNT, RECONCILED_FLAG, EXCEPTION_CODE "
                   + "FROM ACME.GL_CONTROL_TOTALS "
                   + "WHERE CONTROL_DATE BETWEEN ? AND ? "
                   + "ORDER BY CONTROL_DATE DESC, SUB_LEDGER";

        return jdbcTemplate.queryForList(sql, fromDate, toDate);
    }

    /**
     * Get transaction detail for a specific posting batch.
     * Used for drill-down from the daily summary report.
     */
    public List<Map<String, Object>> getTransactionsByBatch(String batchId) {
        String sql = "SELECT TRANS_ID, TRANS_DATE, GL_ACCOUNT_NO, COST_CENTER, "
                   + "TRANS_TYPE, AMOUNT, DESCRIPTION, SOURCE_DOC_NO, STATUS "
                   + "FROM ACME.GL_TRANSACTIONS "
                   + "WHERE POSTING_BATCH_ID = ? "
                   + "ORDER BY BATCH_SEQ_NO";

        return jdbcTemplate.queryForList(sql, batchId);
    }

    /**
     * Get count of rejected transactions for a date range.
     * Used by the exception monitoring dashboard.
     */
    public int getRejectedCount(LocalDate fromDate, LocalDate toDate) {
        String sql = "SELECT COUNT(*) FROM ACME.GL_TRANSACTIONS "
                   + "WHERE EXTRACT_DATE BETWEEN ? AND ? AND STATUS = 'R'";

        Integer count = jdbcTemplate.queryForObject(sql, Integer.class, fromDate, toDate);
        return count != null ? count : 0;
    }
}
