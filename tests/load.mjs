// Reads the 42 entries and the write-ups straight out of index.html, so the tests check what the page shows.
import { readFileSync } from "node:fs";
import "../rules.js";
export const R = globalThis.BatchRules;
export const html = readFileSync(new URL("../index.html", import.meta.url), "utf8");
const pick = (from, to, name) => {
  const a = html.indexOf(from), b = html.indexOf(to, a);
  if (a < 0 || b < 0) throw new Error("not found: " + from);
  return new Function(html.slice(a, b) + ";return " + name)();
};
export const entries = () => pick("const E=[", "/* The rules decide", "E");
export const writeUps = pick("const EX={", "const ORDER=", "EX");
export const cause = pick("const CAUSE={", "const refsOf", "CAUSE");
export const withValue = (ref, col, v) => entries().map((r) => (r[0] === ref ? r.map((x, i) => (i === col ? v : x)) : r));
