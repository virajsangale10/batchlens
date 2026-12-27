-- Synthetic data. All 42 entries of MF-24117 (the same ones the page shows), plus
-- the neighbouring batches needed for impact analysis.

INSERT INTO product VALUES ('MET500', 'Metformin HCl 500 mg film-coated tablets');

INSERT INTO batch VALUES
  ('MF-24112', 'MET500', 'released',   '2026-11-21'),
  ('MF-24115', 'MET500', 'in_review',  '2026-11-23'),
  ('MF-24117', 'MET500', 'in_review',  '2026-11-26'),
  ('MF-24120', 'MET500', 'in_process', '2026-11-27');

INSERT INTO equipment VALUES
  ('BAL-07', 'Dispensing balance',  'Booth D-2'),
  ('FBD-02', 'Fluid bed dryer',     'Granulation suite 2'),
  ('CMP-02', 'Tablet press',        'Compression room 3');

INSERT INTO instrument VALUES
  ('TT-204', 'FBD-02', 'Inlet air temperature',  '2026-11-20', 1),
  ('TT-205', 'FBD-02', 'Outlet air temperature', '2027-02-14', 1),
  ('HT-11',  'CMP-02', 'Tablet hardness',        '2027-01-30', 1);

INSERT INTO material_lot VALUES
  ('L-7781', 'Metformin HCl API', '2026-11-25', 'approved'),
  ('L-6610', 'MCC PH-101',        '2027-06-01', 'approved');

INSERT INTO operator VALUES
  ('OP102', 'A. Kulkarni',  'Dispensing operator'),
  ('OP109', 'R. Shah',      'Dispensing operator'),
  ('OP114', 'S. Patil',     'Granulation operator'),
  ('OP118', 'M. Deshmukh',  'Compression operator'),
  ('OP121', 'K. Iyer',      'Production officer');

INSERT INTO sop VALUES
  ('SOP-DSP-003', 'Dispensing of raw materials',   4, '2026-03-01'),
  ('SOP-CMP-014', 'In-process checks, compression', 6, '2026-11-15');

INSERT INTO training VALUES
  ('OP102', 'SOP-DSP-003', 4, '2026-03-05'),
  ('OP109', 'SOP-DSP-003', 4, '2026-03-05'),
  ('OP118', 'SOP-CMP-014', 5, '2026-01-12'),   -- rev 6 not done
  ('OP121', 'SOP-CMP-014', 6, '2026-11-12');

INSERT INTO equipment_use VALUES
  ('MF-24112', 'FBD-02', '2026-11-21'),
  ('MF-24115', 'FBD-02', '2026-11-23'),
  ('MF-24117', 'FBD-02', '2026-11-26'),
  ('MF-24115', 'CMP-02', '2026-11-23'),
  ('MF-24117', 'CMP-02', '2026-11-27');

INSERT INTO lot_use VALUES
  ('MF-24117', 'L-7781', 250.04, '2026-11-26'),
  ('MF-24120', 'L-7781', 250.02, '2026-11-27'),
  ('MF-24117', 'L-6610', 31.20,  '2026-11-26');

-- batch_id, ref, parameter, value_num, value_text, unit, lo, hi,
-- recorded_by, verified_by, recorded_on, equipment_id, instrument_id, lot_id, sop_id, needs_verification
INSERT INTO entry VALUES
  ('MF-24117','1.1','Line clearance',NULL,'Done',NULL,NULL,NULL,'OP102','OP109','2026-11-26',NULL,NULL,NULL,NULL,1),
  ('MF-24117','1.2','Balance BAL-07 daily check',NULL,'Pass',NULL,NULL,NULL,'OP102','OP109','2026-11-26',NULL,NULL,NULL,NULL,1),
  ('MF-24117','1.3','Metformin HCl API lot',NULL,'L-7781',NULL,NULL,NULL,'OP102','OP109','2026-11-26','BAL-07',NULL,'L-7781','SOP-DSP-003',1),
  ('MF-24117','1.4','API dispensed weight',250.04,NULL,'kg',249.75,250.25,'OP102','OP109','2026-11-26','BAL-07',NULL,NULL,'SOP-DSP-003',1),
  ('MF-24117','1.5','MCC PH-101 dispensed weight',31.2,NULL,'kg',31.15,31.25,'OP102',NULL,'2026-11-26','BAL-07',NULL,'L-6610','SOP-DSP-003',1),
  ('MF-24117','1.6','Povidone K30 dispensed weight',8.51,NULL,'kg',8.47,8.53,'OP102','OP109','2026-11-26','BAL-07',NULL,NULL,'SOP-DSP-003',1),
  ('MF-24117','1.7','Magnesium stearate dispensed weight',2.5,NULL,'kg',2.49,2.51,'OP102','OP109','2026-11-26','BAL-07',NULL,NULL,'SOP-DSP-003',1),
  ('MF-24117','2.1','Dry mix time',5,NULL,'min',4.5,5.5,'OP114','OP121','2026-11-26',NULL,NULL,NULL,NULL,1),
  ('MF-24117','2.2','Binder addition time',4,NULL,'min',3,5,'OP114','OP121','2026-11-26',NULL,NULL,NULL,NULL,1),
  ('MF-24117','2.3','Impeller speed',150,NULL,'rpm',140,160,'OP114','OP121','2026-11-26',NULL,NULL,NULL,NULL,1),
  ('MF-24117','2.4','Chopper speed',1500,NULL,'rpm',1400,1600,'OP114','OP121','2026-11-26',NULL,NULL,NULL,NULL,1),
  ('MF-24117','2.5','Kneading time',2,NULL,'min',1.5,2.5,'OP114','OP121','2026-11-26',NULL,NULL,NULL,NULL,1),
  ('MF-24117','2.6','End-point ammeter reading',18,NULL,'A',16,20,'OP114','OP121','2026-11-26',NULL,NULL,NULL,NULL,1),
  ('MF-24117','2.7','Wet granule appearance',NULL,'Complies',NULL,NULL,NULL,'OP114','OP121','2026-11-26',NULL,NULL,NULL,NULL,1),
  ('MF-24117','3.1','Inlet air temperature (t = 0)',60,NULL,'°C',55,65,'OP114','OP121','2026-11-26','FBD-02','TT-204',NULL,NULL,1),
  ('MF-24117','3.2','Inlet air temperature (t = 20 min)',68,NULL,'°C',55,65,'OP114','OP121','2026-11-26','FBD-02','TT-204',NULL,NULL,1),
  ('MF-24117','3.3','Outlet air temperature',42,NULL,'°C',38,45,'OP114','OP121','2026-11-26','FBD-02','TT-205',NULL,NULL,1),
  ('MF-24117','3.4','Drying time',45,NULL,'min',40,60,'OP114','OP121','2026-11-26','FBD-02',NULL,NULL,NULL,1),
  ('MF-24117','3.5','Loss on drying (LOD)',1.8,NULL,'%',NULL,2,'OP114','OP121','2026-11-26','FBD-02',NULL,NULL,NULL,1),
  ('MF-24117','4.1','Sifting screen',NULL,'#20',NULL,NULL,NULL,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24117','4.2','Pre-lubrication blend time',10,NULL,'min',9,11,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24117','4.3','Lubrication blend time',3,NULL,'min',2.5,3.5,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24117','4.4','Blend uniformity (RSD)',2.1,NULL,'%',NULL,5,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24117','4.5','Bulk density',0.52,NULL,'g/mL',0.45,0.6,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24117','5.1','Machine set-up verified',NULL,'Done',NULL,NULL,NULL,'OP118','OP121','2026-11-27','CMP-02',NULL,NULL,NULL,1),
  ('MF-24117','5.2','Average tablet weight',600.4,NULL,'mg',582,618,'OP118','OP121','2026-11-27','CMP-02',NULL,NULL,'SOP-CMP-014',1),
  ('MF-24117','5.3','Thickness',5.6,NULL,'mm',5.4,5.8,'OP118','OP121','2026-11-27','CMP-02',NULL,NULL,'SOP-CMP-014',1),
  ('MF-24117','5.4','Hardness',14,NULL,'kP',10,18,'OP118','OP121','2026-11-27','CMP-02','HT-11',NULL,'SOP-CMP-014',1),
  ('MF-24117','5.5','Friability',0.3,NULL,'%',NULL,1,'OP118','OP121','2026-11-27','CMP-02',NULL,NULL,'SOP-CMP-014',1),
  ('MF-24117','5.6','Disintegration time',6,NULL,'min',NULL,15,'OP118','OP121','2026-11-27','CMP-02',NULL,NULL,'SOP-CMP-014',1),
  ('MF-24117','5.7','In-process check frequency',NULL,'Every 30 min',NULL,NULL,NULL,'OP118','OP121','2026-11-27','CMP-02',NULL,NULL,'SOP-CMP-014',1),
  ('MF-24117','5.8','Tablets compressed',NULL,'498,200',NULL,NULL,NULL,'OP118','OP121','2026-11-27','CMP-02',NULL,NULL,NULL,1),
  ('MF-24117','6.1','Pan speed',6,NULL,'rpm',4,8,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24117','6.2','Inlet air temperature',58,NULL,'°C',50,65,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24117','6.3','Spray rate',120,NULL,'g/min',100,140,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24117','6.4','Coating suspension solids',12,NULL,'%',11,13,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24117','6.5','Weight gain',3.1,NULL,'%',2.5,3.5,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24117','6.6','Appearance',NULL,'Complies',NULL,NULL,NULL,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24117','7.1','Theoretical yield',NULL,'500,000 tablets',NULL,NULL,NULL,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24117','7.2','Actual yield',98.6,NULL,'%',97,NULL,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24117','7.3','Rejects reconciled',NULL,'Yes',NULL,NULL,NULL,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24117','7.4','Post-batch line clearance',NULL,'Done',NULL,NULL,NULL,'OP121','OP114','2026-11-27',NULL,NULL,NULL,NULL,1),
  ('MF-24115','5.2','Average tablet weight',601,NULL,'mg',582,618,'OP118','OP121','2026-11-23','CMP-02',NULL,NULL,'SOP-CMP-014',1),
  ('MF-24115','5.4','Hardness',13,NULL,'kP',10,18,'OP118','OP121','2026-11-23','CMP-02','HT-11',NULL,'SOP-CMP-014',1),
  ('MF-24115','5.5','Friability',0.4,NULL,'%',NULL,1,'OP118','OP121','2026-11-23','CMP-02',NULL,NULL,'SOP-CMP-014',1);
