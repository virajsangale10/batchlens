// The browser rules and the SQL rules are written separately. They must give the same answer.
import test from "node:test";
import assert from "node:assert/strict";
import { DatabaseSync } from "node:sqlite";
import { readFileSync } from "node:fs";
import { R, entries } from "./load.mjs";
const read = (p) => readFileSync(new URL("../backend/" + p, import.meta.url), "utf8");
const db = new DatabaseSync(":memory:");
db.exec(read("schema.sql")); db.exec(read("seed.sql"));
const batch = "MF-24117";
test("SQL holds the same 42 lines", () => assert.equal(db.prepare("SELECT count(*) n FROM entry WHERE batch_id=?").get(batch).n, entries().length));
test("SQL and browser flag the same lines for the same rules", () => {
  const sql = db.prepare(read("queries/exceptions.sql")).all({ batch }).map((r) => r.ref + " " + r.rule).sort();
  assert.deepEqual(sql, R.checkBatch(entries()).map((f) => f.ref + " " + f.rule).sort());
});
test("SQL and browser find the same other batches", () => {
  const sql = [...new Set(db.prepare(read("queries/impact.sql")).all({ batch }).map((r) => r.batch_id))].sort();
  const js = [...new Set(R.groupByCause(R.checkBatch(entries())).flatMap((g) => R.relatedBatches(g.cause, batch)))].sort();
  assert.deepEqual(sql, js);
});
