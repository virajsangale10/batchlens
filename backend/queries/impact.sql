-- Impact analysis ("blast radius"): other batches that share a root cause
-- with the exceptions found in one batch.
-- Parameter: :batch

WITH
overdue_instruments AS (          -- instruments used past calibration in this batch
  SELECT DISTINCT i.id AS instrument_id, i.equipment_id, i.calibration_due
  FROM entry e
  JOIN instrument i ON i.id = e.instrument_id
  WHERE e.batch_id = :batch AND i.gmp_critical = 1 AND e.recorded_on > i.calibration_due
),
expired_lots AS (                 -- lots used past retest date in this batch
  SELECT DISTINCT l.id AS lot_id, l.retest_date
  FROM entry e
  JOIN material_lot l ON l.id = e.lot_id
  WHERE e.batch_id = :batch AND e.recorded_on > l.retest_date
),
training_gaps AS (                -- signers not trained on the current SOP revision
  SELECT DISTINCT e.recorded_by AS operator_id, s.id AS sop_id, s.current_rev, s.effective_on
  FROM entry e
  JOIN sop s ON s.id = e.sop_id
  WHERE e.batch_id = :batch
    AND e.recorded_on >= s.effective_on
    AND NOT EXISTS (SELECT 1 FROM training t
                    WHERE t.operator_id = e.recorded_by AND t.sop_id = s.id
                      AND t.rev = s.current_rev AND t.completed_on <= e.recorded_on)
)

-- 1. Same equipment used while its instrument was out of calibration
SELECT u.batch_id, b.status,
       'equipment ' || o.equipment_id AS linked_through,
       o.instrument_id || ' overdue since ' || o.calibration_due AS shared_cause
FROM overdue_instruments o
JOIN equipment_use u ON u.equipment_id = o.equipment_id AND u.used_on > o.calibration_due
JOIN batch b ON b.id = u.batch_id
WHERE u.batch_id <> :batch

UNION
-- 2. Same material lot used after its retest date
SELECT lu.batch_id, b.status,
       'lot ' || x.lot_id,
       x.lot_id || ' past retest date ' || x.retest_date
FROM expired_lots x
JOIN lot_use lu ON lu.lot_id = x.lot_id AND lu.used_on > x.retest_date
JOIN batch b ON b.id = lu.batch_id
WHERE lu.batch_id <> :batch

UNION
-- 3. Same untrained signer, same SOP, since the new revision took effect
SELECT e.batch_id, b.status,
       'operator ' || g.operator_id,
       g.operator_id || ' not trained on ' || g.sop_id || ' rev ' || g.current_rev
FROM training_gaps g
JOIN entry e ON e.recorded_by = g.operator_id AND e.sop_id = g.sop_id AND e.recorded_on >= g.effective_on
JOIN batch b ON b.id = e.batch_id
WHERE e.batch_id <> :batch

ORDER BY 1;
