# BatchLens

**Review-by-exception batch release for pharma QA.** Show reviewers only what broke, explain why it broke, and find every other batch it touched.

**[Live demo](https://virajsangale10.github.io/batchlens/)** · **[Product doc (PRD)](https://virajsangale10.github.io/batchlens/PRD.html)** · best on a laptop · about 2 minutes

---

## The idea

A QA reviewer reads 300+ batch record entries before releasing a batch, then checks calibration, lab, training and SOP systems one by one to investigate anything odd. BatchLens:

1. **Checks every entry with deterministic rules** and surfaces only the exceptions (4 of 42 in the demo).
2. **Investigates each exception** by following links through a plant data model: entry → equipment → instrument → calibration, or entry → material lot → certificate of analysis.
3. **Finds the blast radius:** other batches sharing the same root cause. In the demo, an overdue temperature probe links to a batch already released to market.
4. **Keeps a human in charge:** the agent proposes, the reviewer e-signs, and everything goes into a hash-chained audit trail.

## What's real and what's simulated

| Real | Simulated |
|---|---|
| Product design, user flow and UI | All batches, people and numbers (synthetic) |
| Data model, rule checks and impact query in SQL ([`backend/`](backend)) | The agent's investigation in the UI is scripted, not a live LLM |
| Agent tool definitions in tool-use format | No connection to real plant systems |
| E-signature and audit-trail patterns | ROI defaults are illustrative |

The UI runs entirely in the browser. The SQL in `backend/` produces the same exceptions and impacted batches the UI shows, from the seed data.

## Repository

```
index.html                  the prototype (single file, no build step)
PRD.md                      product requirements
backend/
  schema.sql                plant data model
  seed.sql                  synthetic data
  queries/exceptions.sql    5 review-by-exception rules
  queries/impact.sql        other batches sharing a root cause
  agent_tools.py            typed tools an LLM agent calls (Python, stdlib only)
  run.mjs                   same checks with Node 22.5+, no Python needed
```

## Run the backend checks

```bash
python backend/agent_tools.py     # Python 3.9+
# or
node backend/run.mjs MF-24117     # Node 22.5+
```

Expected: 4 entries with exceptions in MF-24117, and 3 other batches affected (MF-24112 via the dryer, MF-24115 via the dryer and an untrained signer, MF-24120 via the expired lot).

## Production architecture (next)

React front end → FastAPI → Postgres data model fed from eBMR, LIMS, CMMS, ERP, LMS and DMS. Rules run first; an LLM agent then investigates through the tools in `agent_tools.py` and cites SOP clauses using retrieval. AI only proposes; a named person always signs.

## Keyboard shortcuts

`J` / `K` next / previous exception · `I` investigate · `Shift+I` investigate all · `S` sign · `D` batch decision · `1` to `6` switch views · `?` help

---

Built by Viraj Sangale. All data is synthetic.
