// Same checks as agent_tools.py, for machines with Node 22.5+ and no Python.
//   node backend/run.mjs [batch_id]
import { DatabaseSync } from "node:sqlite";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const read = (p) => readFileSync(join(here, p), "utf8");
const batch = process.argv[2] || "MF-24117";

const db = new DatabaseSync(":memory:");
db.exec(read("schema.sql"));
db.exec(read("seed.sql"));

console.log(`\nExceptions in ${batch}`);
console.table(db.prepare(read("queries/exceptions.sql")).all({ batch }));
console.log(`\nOther batches sharing a root cause with ${batch}`);
console.table(db.prepare(read("queries/impact.sql")).all({ batch }));
