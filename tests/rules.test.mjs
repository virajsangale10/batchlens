import test from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { R, entries, writeUps, cause, withValue } from "./load.mjs";
const rulesFor = (rows, ref) => R.checkBatch(rows).filter((f) => f.ref === ref).map((f) => f.rule);
const V = 2, BY = 4, VERIFIER = 5;

test("the page's batch: 42 lines, 10 flagged, 4 causes", () => {
  const flags = R.checkBatch(entries());
  assert.equal(entries().length, 42);
  assert.deepEqual([...new Set(flags.map((f) => f.ref))], ["1.3", "1.5", "3.1", "3.2", "5.2", "5.3", "5.4", "5.5", "5.6", "5.7"]);
  assert.deepEqual(R.groupByCause(flags).map((g) => g.cause).sort(), Object.values(cause).sort());
});
test("every cause has a write-up, and its batch list matches the data", () => {
  for (const [k, c] of Object.entries(cause)) {
    const shown = writeUps[k].blast.map((b) => b[0]).filter((b) => b !== "MF-24117").sort();
    assert.deepEqual(shown, R.relatedBatches(c, "MF-24117"), k);
  }
});
// Faults planted by hand, each with the answer a reviewer would expect.
const faults = [
  ["weight far below limit", "1.4", V, "1.00 kg", "OUT_OF_RANGE"], ["weight just over limit", "1.4", V, "250.26 kg", "OUT_OF_RANGE"],
  ["dry mix too long", "2.1", V, "5.6 min", "OUT_OF_RANGE"], ["impeller too fast", "2.3", V, "161 rpm", "OUT_OF_RANGE"],
  ["LOD over a one-sided limit", "3.5", V, "2.1 %", "OUT_OF_RANGE"], ["blend not uniform", "4.4", V, "99 %", "OUT_OF_RANGE"],
  ["yield below limit, in brackets", "7.2", V, "480,000 (96.0 %)", "OUT_OF_RANGE"], ["blank reading", "3.5", V, "", "MISSING_VALUE"],
  ["text where a number belongs", "3.3", V, "ok", "MISSING_VALUE"], ["wrong screen fitted", "4.1", V, "#30", "NOT_AS_SPECIFIED"],
  ["clearance not done", "1.1", V, "No", "NOT_AS_SPECIFIED"], ["no verifier", "4.2", VERIFIER, "", "MISSING_VERIFIER"],
  ["person verifies their own work", "1.4", VERIFIER, "OP102", "MISSING_VERIFIER"], ["untrained signer on dispensing", "1.6", BY, "OP114", "SIGNER_NOT_TRAINED"],
];
for (const [name, ref, col, value, rule] of faults) test("catches: " + name, () => assert.ok(rulesFor(withValue(ref, col, value), ref).includes(rule)));

test("values exactly on a limit pass", () => {
  for (const [ref, v] of [["1.4", "250.25 kg"], ["1.4", "249.75 kg"], ["3.5", "2.0 %"], ["7.2", "485,000 (97.0 %)"]]) assert.deepEqual(rulesFor(withValue(ref, V, v), ref), []);
});
test("a normal temperature removes the range flag but not the overdue probe", () => assert.deepEqual(rulesFor(withValue("3.2", V, "60 °C"), "3.2"), ["INSTRUMENT_OVERDUE"]));
test("a trained signer clears the training flag", () => assert.deepEqual(rulesFor(withValue("5.4", BY, "OP121").map((r) => (r[0] === "5.4" ? r.map((x, i) => (i === VERIFIER ? "OP118" : x)) : r)), "5.4"), []));

test("release is refused when the reason says hold", () => {
  assert.ok(R.decisionError("release", 2, "Hold pending L-7781 retest result."));
  assert.ok(R.decisionError("release", 2, "ok"));
  assert.equal(R.decisionError("hold", 2, "Hold pending L-7781 retest result."), null);
  assert.equal(R.decisionError("release", 2, "Retest passed and probe confirmed in tolerance."), null);
});
test("sha256 matches Node's own", () => { for (const s of ["", "abc", "µ °C ± 5", "x".repeat(200)]) assert.equal(R.sha256(s), createHash("sha256").update(s).digest("hex")); });
test("editing or deleting an old event breaks the chain", () => {
  const ev = []; let prev = "genesis";
  for (let i = 0; i < 4; i++) { const e = { t: "t" + i, kind: "human", actor: "a", action: "b", detail: "d" + i }; e.h = R.eventHash(prev, e); prev = e.h; ev.push(e); }
  assert.equal(R.firstBroken(ev), -1);
  assert.equal(R.firstBroken(ev.map((e, i) => (i === 1 ? { ...e, detail: "x" } : e))), 1);
  assert.equal(R.firstBroken(ev.filter((_, i) => i !== 1)), 1);
});
