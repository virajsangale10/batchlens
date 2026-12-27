-- Review by exception: deterministic rules over one batch.
-- These run before any AI step, so the exception list is reproducible and auditable.
-- Parameter: :batch

-- Rule 1: numeric reading outside master-record limits
SELECT ref, parameter, 'OUT_OF_RANGE' AS rule,
       value_num || ' ' || unit || ', limit ' || COALESCE(lo, '-') || ' to ' || COALESCE(hi, '-') AS detail
FROM entry
WHERE batch_id = :batch
  AND value_num IS NOT NULL
  AND ((lo IS NOT NULL AND value_num < lo) OR (hi IS NOT NULL AND value_num > hi))

UNION ALL
-- Rule 2: second-person verification missing
SELECT ref, parameter, 'MISSING_VERIFIER',
       'recorded by ' || recorded_by || CASE WHEN verified_by = recorded_by THEN ', verified by the same person' ELSE ', no verifier' END
FROM entry
WHERE batch_id = :batch
  AND needs_verification = 1
  AND (verified_by IS NULL OR verified_by = '' OR verified_by = recorded_by)

UNION ALL
-- Rule 3: material lot used after its retest date
SELECT e.ref, e.parameter, 'LOT_PAST_RETEST',
       l.id || ' used ' || e.recorded_on || ', retest date ' || l.retest_date
FROM entry e
JOIN material_lot l ON l.id = e.lot_id
WHERE e.batch_id = :batch
  AND e.recorded_on > l.retest_date

UNION ALL
-- Rule 4: reading taken with an instrument past its calibration due date
SELECT e.ref, e.parameter, 'INSTRUMENT_OVERDUE',
       i.id || ' calibration due ' || i.calibration_due
FROM entry e
JOIN instrument i ON i.id = e.instrument_id
WHERE e.batch_id = :batch
  AND i.gmp_critical = 1
  AND e.recorded_on > i.calibration_due

UNION ALL
-- Rule 5: signer not trained on the SOP revision in force on that day
SELECT e.ref, e.parameter, 'SIGNER_NOT_TRAINED',
       e.recorded_by || ' not trained on ' || s.id || ' rev ' || s.current_rev
FROM entry e
JOIN sop s ON s.id = e.sop_id
WHERE e.batch_id = :batch
  AND e.recorded_on >= s.effective_on
  AND NOT EXISTS (
        SELECT 1 FROM training t
        WHERE t.operator_id = e.recorded_by
          AND t.sop_id = s.id
          AND t.rev = s.current_rev
          AND t.completed_on <= e.recorded_on)

UNION ALL
-- Rule 6: nothing recorded. Missing data is its own exception, never a pass.
SELECT ref, parameter, 'MISSING_VALUE', 'nothing recorded'
FROM entry
WHERE batch_id = :batch AND value_num IS NULL AND (value_text IS NULL OR value_text = '')

ORDER BY ref, rule;
