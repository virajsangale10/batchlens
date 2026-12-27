/* BatchLens rule engine. Plain JavaScript, no dependencies.
   The page (index.html) and the tests (tests/) both load this file, and
   tests/sql-parity.test.mjs checks that backend/queries/*.sql gives the same answers.
   There is no AI here: every flag comes from a rule you can read below. */
(function (root) {
  "use strict";

  /* ---------- Synthetic plant data ---------- */
  const INSTRUMENTS = {
    "TT-204": { equipment: "FBD-02", due: "2026-11-20" },
    "TT-205": { equipment: "FBD-02", due: "2027-02-14" },
    "HT-11": { equipment: "CMP-02", due: "2027-01-30" },
  };
  const LOTS = { "L-7781": { retest: "2026-11-25" }, "L-6610": { retest: "2027-06-01" } };
  const SOPS = { "SOP-DSP-003": { rev: 4, from: "2026-03-01" }, "SOP-CMP-014": { rev: 6, from: "2026-11-15" } };
  const TRAINING = [
    ["OP102", "SOP-DSP-003", 4, "2026-03-05"], ["OP109", "SOP-DSP-003", 4, "2026-03-05"],
    ["OP118", "SOP-CMP-014", 5, "2026-01-12"], ["OP121", "SOP-CMP-014", 6, "2026-11-12"],
  ];
  const EQUIPMENT_USE = [
    ["MF-24112", "FBD-02", "2026-11-21"], ["MF-24115", "FBD-02", "2026-11-23"], ["MF-24117", "FBD-02", "2026-11-26"],
    ["MF-24115", "CMP-02", "2026-11-23"], ["MF-24117", "CMP-02", "2026-11-27"],
  ];
  const LOT_USE = [["MF-24117", "L-7781", "2026-11-26"], ["MF-24120", "L-7781", "2026-11-27"], ["MF-24117", "L-6610", "2026-11-26"]];
  /* Compression checks signed in the neighbouring batch: [batch, ref, signer, sop, date] */
  const OTHER_ENTRIES = [
    ["MF-24115", "5.2", "OP118", "SOP-CMP-014", "2026-11-23"],
    ["MF-24115", "5.4", "OP118", "SOP-CMP-014", "2026-11-23"],
    ["MF-24115", "5.5", "OP118", "SOP-CMP-014", "2026-11-23"],
  ];
  /* Which instrument, lot and SOP each entry of MF-24117 depends on. */
  const LINKS = {
    "1.3": { lot: "L-7781", sop: "SOP-DSP-003" }, "1.4": { sop: "SOP-DSP-003" }, "1.5": { sop: "SOP-DSP-003" },
    "1.6": { sop: "SOP-DSP-003" }, "1.7": { sop: "SOP-DSP-003" },
    "3.1": { instrument: "TT-204" }, "3.2": { instrument: "TT-204" }, "3.3": { instrument: "TT-205" },
    "5.2": { sop: "SOP-CMP-014" }, "5.3": { sop: "SOP-CMP-014" }, "5.4": { sop: "SOP-CMP-014", instrument: "HT-11" },
    "5.5": { sop: "SOP-CMP-014" }, "5.6": { sop: "SOP-CMP-014" }, "5.7": { sop: "SOP-CMP-014" },
  };
  const STEP_DATE = { 1: "2026-11-26", 2: "2026-11-26", 3: "2026-11-26", 4: "2026-11-27", 5: "2026-11-27", 6: "2026-11-27", 7: "2026-11-27" };

  /* ---------- Reading limits ---------- */
  const num = (s) => { const m = String(s).replace(/,/g, "").match(/-?\d+(\.\d+)?/); return m ? parseFloat(m[0]) : null; };
  function limits(text) {
    const t = String(text).replace(/,/g, "");
    let m = t.match(/(-?[\d.]+)\s*±\s*([\d.]+)/); if (m) return { lo: +m[1] - +m[2], hi: +m[1] + +m[2] };
    m = t.match(/(-?[\d.]+)\s+to\s+(-?[\d.]+)/); if (m) return { lo: +m[1], hi: +m[2] };
    m = t.match(/≤\s*([\d.]+)/); if (m) return { lo: null, hi: +m[1] };
    m = t.match(/≥\s*([\d.]+)/); if (m) return { lo: +m[1], hi: null };
    return null;
  }
  function reading(value, limitText) {
    // "492,800 (98.6 %)" against a % limit: use the figure in brackets.
    const pct = /%/.test(limitText) && String(value).match(/\(([\d.]+)\s*%\)/);
    return pct ? +pct[1] : num(value);
  }

  /* ---------- Rules: one entry in, list of broken rules out ---------- */
  const trained = (op, sop, on) => TRAINING.some(([o, s, r, d]) => o === op && s === sop && r === SOPS[sop].rev && d <= on);
  function checkEntry(row) {
    const [ref, , value, limitText, by, verifier] = row;
    const link = LINKS[ref] || {}, on = STEP_DATE[ref.split(".")[0]], out = [];
    const flag = (rule, cause, detail) => out.push({ ref, rule, cause, detail });
    if (value === "" || value == null) flag("MISSING_VALUE", "missing:" + ref, "nothing recorded");
    else {
      const lim = limits(limitText);
      if (lim) {
        const v = reading(value, limitText), e = 1e-9;
        if (v === null) flag("MISSING_VALUE", "missing:" + ref, "not a number");
        else if ((lim.lo !== null && v < lim.lo - e) || (lim.hi !== null && v > lim.hi + e))
          // An out-of-range reading from an overdue probe belongs to the probe's problem.
          flag("OUT_OF_RANGE", link.instrument && on > INSTRUMENTS[link.instrument].due ? "instrument:" + link.instrument : "range:" + ref, `${value}, limit ${limitText}`);
      } else if (!link.lot && limitText !== "Record" && value !== limitText && value !== "Complies")
        flag("NOT_AS_SPECIFIED", "spec:" + ref, `${value}, expected ${limitText}`);
    }
    if (!verifier || verifier === by) flag("MISSING_VERIFIER", "verifier:" + ref, verifier ? "verified by the same person" : "no second person");
    if (link.lot && on > LOTS[link.lot].retest) flag("LOT_PAST_RETEST", "lot:" + link.lot, `retest was due ${LOTS[link.lot].retest}`);
    if (link.instrument && on > INSTRUMENTS[link.instrument].due) flag("INSTRUMENT_OVERDUE", "instrument:" + link.instrument, `calibration was due ${INSTRUMENTS[link.instrument].due}`);
    if (link.sop && on >= SOPS[link.sop].from && !trained(by, link.sop, on)) flag("SIGNER_NOT_TRAINED", `training:${by}:${link.sop}`, `not trained on rev ${SOPS[link.sop].rev}`);
    return out;
  }
  const checkBatch = (rows) => rows.flatMap(checkEntry);

  /* Group flags by shared cause: ten flagged lines can be four problems. */
  function groupByCause(flags) {
    const m = new Map();
    for (const f of flags) {
      if (!m.has(f.cause)) m.set(f.cause, { cause: f.cause, refs: [], rules: [] });
      const g = m.get(f.cause);
      if (!g.refs.includes(f.ref)) g.refs.push(f.ref);
      if (!g.rules.includes(f.rule)) g.rules.push(f.rule);
    }
    return [...m.values()];
  }

  /* Other batches touched by the same cause. */
  function relatedBatches(cause, batch) {
    const [kind, a, b] = cause.split(":"); let hit = [];
    if (kind === "instrument") hit = EQUIPMENT_USE.filter(([, eq, d]) => eq === INSTRUMENTS[a].equipment && d > INSTRUMENTS[a].due).map((x) => x[0]);
    if (kind === "lot") hit = LOT_USE.filter(([, lot, d]) => lot === a && d > LOTS[a].retest).map((x) => x[0]);
    if (kind === "training") hit = OTHER_ENTRIES.filter(([, , op, sop, d]) => op === a && sop === b && d >= SOPS[b].from && !trained(op, sop, d)).map((x) => x[0]);
    return [...new Set(hit)].filter((x) => x !== batch).sort();
  }

  /* A batch with open major problems can only be released with a written reason. */
  function decisionError(decision, majors, reason) {
    const r = String(reason || "").trim();
    if (r.length < 20) return "Write a reason of at least 20 characters.";
    if (decision === "release" && majors > 0 && /\bhold\b/i.test(r)) return "The reason says hold, but you chose release.";
    return null;
  }

  /* ---------- SHA-256 and the audit chain ---------- */
  function sha256(text) {
    const K = [], H = []; let p = 2;
    const frac = (x) => ((x - Math.floor(x)) * 4294967296) | 0;
    while (K.length < 64) { let ok = true; for (let i = 2; i * i <= p; i++) if (p % i === 0) { ok = false; break; } if (ok) { if (H.length < 8) H.push(frac(Math.sqrt(p))); K.push(frac(Math.cbrt(p))); } p++; }
    const b = Array.from(new TextEncoder().encode(text)), bits = b.length * 8; b.push(128);
    while (b.length % 64 !== 56) b.push(0);
    for (let i = 7; i >= 0; i--) b.push(Math.floor(bits / 2 ** (8 * i)) & 255);
    const rot = (x, n) => (x >>> n) | (x << (32 - n));
    for (let o = 0; o < b.length; o += 64) {
      const w = [];
      for (let i = 0; i < 64; i++) {
        if (i < 16) w[i] = (b[o + 4 * i] << 24) | (b[o + 4 * i + 1] << 16) | (b[o + 4 * i + 2] << 8) | b[o + 4 * i + 3];
        else { const x = w[i - 15], y = w[i - 2]; w[i] = (w[i - 16] + (rot(x, 7) ^ rot(x, 18) ^ (x >>> 3)) + w[i - 7] + (rot(y, 17) ^ rot(y, 19) ^ (y >>> 10))) | 0; }
      }
      let [a, B, c, d, e, f, g, h] = H;
      for (let i = 0; i < 64; i++) {
        const t1 = (h + (rot(e, 6) ^ rot(e, 11) ^ rot(e, 25)) + ((e & f) ^ (~e & g)) + K[i] + w[i]) | 0;
        const t2 = ((rot(a, 2) ^ rot(a, 13) ^ rot(a, 22)) + ((a & B) ^ (a & c) ^ (B & c))) | 0;
        h = g; g = f; f = e; e = (d + t1) | 0; d = c; c = B; B = a; a = (t1 + t2) | 0;
      }
      [a, B, c, d, e, f, g, h].forEach((v, i) => (H[i] = (H[i] + v) | 0));
    }
    return H.map((x) => (x >>> 0).toString(16).padStart(8, "0")).join("");
  }
  const eventHash = (prev, e) => sha256(JSON.stringify([prev, e.t, e.kind, e.actor, e.action, e.detail]));
  /* events: oldest first. Returns the index of the first broken event, or -1. */
  function firstBroken(events) {
    let prev = "genesis";
    for (let i = 0; i < events.length; i++) { if (events[i].h !== eventHash(prev, events[i])) return i; prev = events[i].h; }
    return -1;
  }

  root.BatchRules = { limits, reading, checkEntry, checkBatch, groupByCause, relatedBatches, decisionError, sha256, eventHash, firstBroken };
})(globalThis);
