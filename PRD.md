---
title: BatchLens PRD
---

# BatchLens: Review-by-Exception Batch Release

**Author:** Viraj Sangale · **Status:** clickable prototype (v2) + SQL rules and data model · **Data:** synthetic

[Open the prototype](./) · [Code on GitHub](https://github.com/virajsangale10/batchlens)

---

## 1. Why this problem

A tablet batch record has 300+ entries. Before a batch can be released, a QA reviewer reads every one of them, then chases anything odd across four or five other systems: calibration logs, the LIMS for the material's certificate of analysis, the training matrix, the equipment logbook.

On a typical site this means:

- **3 to 4 hours of QA review per batch**, most of it confirming things that were fine.
- **5 to 7 days from batch completion to release**, because review queues behind other batches.
- **Root cause is investigated one deviation at a time.** Nobody asks "what else did this calibration lapse or this material lot touch?" until an auditor does.

The expensive part is not finding the exception. It is connecting the exception to everything around it.

## 2. Insight

Most batch review tools stop at "this value is out of range". The real work starts after that, and it is a graph problem:

> Out-of-range temperature → which equipment → which probe → is it calibrated → which other batches ran on it since the calibration lapsed?

If the plant's operations are modelled as connected objects (batches, steps, equipment, instruments, material lots, operators, SOPs), an agent can walk those links the way an experienced QA lead would, in seconds, and show its working.

## 3. Users

| User | Job to be done | Today's pain |
|---|---|---|
| **QA Reviewer** (primary) | Decide if a batch is releasable | Reads every line; switches between 5 systems to investigate |
| **QA Head** | Release on time without audit risk | Sees impact across batches only after the fact |
| **Production Supervisor** | Get batches released fast | No visibility into why review is stuck |

## 4. Goals and success metrics

| Metric | Baseline (as-is) | Target (to-be) |
|---|---|---|
| QA review time per batch | 3.5 h | under 1 h |
| Batch completion to release | 6 days | 2 to 3 days |
| Entries a reviewer must read | 100% | exceptions only (~5 to 10%) |
| Related batches found per deviation | found later, if at all | found at review time, every time |

Baselines are illustrative; in a deployment they come from timing reviewers during discovery.

**Non-goal:** replacing QA judgement. The agent proposes; the reviewer decides and signs.

## 5. Process: as-is vs to-be

**As-is**
1. Production closes batch record
2. QA reads all entries line by line
3. Reviewer finds an exception, raises a deviation manually
4. Investigator queries calibration, LIMS, training, logbooks one by one
5. Impact on other batches assessed later, often missed
6. Deviation closed, CAPA written from scratch, batch released

**To-be**
1. Production closes batch record
2. Deterministic rules check every entry against the master batch record; only exceptions surface
3. For each exception the agent walks the data model, gathers evidence, proposes root cause and severity
4. Other batches sharing the root cause are listed automatically, with a recommended action
5. Reviewer checks evidence, edits the drafted deviation and CAPA, and e-signs
6. Batch released or held; full audit trail recorded

## 6. Data model

```
Product ──< Batch ──< Entry (value, limits, recorded_by, verified_by, date)
                         ├── Equipment ──< Instrument (calibration_due)
                         ├── MaterialLot (retest_date, ERP status)
                         └── SOP (current_rev, effective_on)
Operator ──< Training (sop, rev, completed_on)
Batch ──< EquipmentUse, LotUse          (what each batch touched, and when)
```

Implemented in [`backend/schema.sql`](https://github.com/virajsangale10/batchlens/blob/main/backend/schema.sql).

### Exception rules (deterministic, run before any AI)

| Rule | Fires when |
|---|---|
| `OUT_OF_RANGE` | A reading is outside master-record limits |
| `MISSING_VERIFIER` | A step needing second-person verification has no verifier |
| `LOT_PAST_RETEST` | A material lot was used after its retest date |
| `INSTRUMENT_OVERDUE` | A reading came from a GMP-critical instrument past calibration |
| `SIGNER_NOT_TRAINED` | The signer wasn't trained on the SOP revision in force that day |

Implemented in [`backend/queries/exceptions.sql`](https://github.com/virajsangale10/batchlens/blob/main/backend/queries/exceptions.sql). Impact analysis in [`backend/queries/impact.sql`](https://github.com/virajsangale10/batchlens/blob/main/backend/queries/impact.sql) walks shared equipment, lots and signers to other batches.

## 7. Features

### Shipped in the prototype (v2)
1. **Guided start:** a welcome card explains the 2-minute flow; one click investigates all exceptions.
2. **Exception queue** sorted by risk, with live progress; the 38 passing entries collapse into one line.
3. **Investigation view:** recorded vs expected with a range bar; a graph of the path the agent followed; click any node to see the source record; an agent log tagged with the source system for each lookup.
4. **Disposition panel:** root cause with confidence and evidence (hover to highlight on the graph), affected batches with Hold / Assess actions, severity with the AI proposal marked, and correction / corrective / preventive actions.
5. **Overrides are visible:** changing the agent's severity shows a warning and is logged.
6. **E-signatures** for each deviation and the batch decision (signer, meaning, time, acknowledgement).
7. **Impact view** combining affected batches across all deviations, strictest action per batch.
8. **Audit trail:** append-only and hash-chained, filterable by people, agent and system.
9. **Business case:** editable ROI baseline for discovery workshops.
10. **Batch record view** with search, step filters and an exceptions-only switch.
11. **Keyboard-first:** J/K, I, Shift+I, S, D, 1 to 6, ?.
12. **Phone fallback** pointing to this PRD and the code.

### Built but not yet wired to the UI
- SQL data model, 5 rule checks and impact query, tested against seed data (`backend/`).
- Agent tool definitions in tool-use format, with Python implementations (`backend/agent_tools.py`).

### Next (v3)
- FastAPI service exposing the tools; React front end reading from it.
- LLM agent loop over the tools, replacing the scripted trace.
- Retrieval over SOP text so root causes cite exact clauses.
- Ingest a batch record from CSV or a scanned PDF.

### Later
- Live integrations: LIMS (CoA), CMMS (calibration), LMS (training), DMS (SOPs).
- Validation pack (URS, risk assessment, test scripts) for CSV/CSA.
- Deviation trending across batches and sites.

## 8. Requirements that matter in a regulated plant
- Agent output is a **proposal**. Only a signed human decision changes batch status.
- Every action is an **audit event**: who, what, when, why. Nothing is deleted.
- Each conclusion links to the **evidence** behind it (ALCOA+).
- **Deterministic rules run before any AI step**, so the exception list is reproducible.
- **Overrides of the agent are recorded**, giving both accountability and feedback to improve it.

## 9. Risks
| Risk | Mitigation |
|---|---|
| Agent proposes a wrong root cause | Show evidence and confidence; reviewer must sign; never auto-close |
| Master data (calibration, training) is stale | Show data freshness per source; treat missing data as its own exception |
| Validation burden slows adoption | Keep rules deterministic and the AI step advisory; start with low-risk products |
| Reviewers over-trust the agent | Require evidence review; track override rates; sample audits of accepted proposals |

## 10. Rollout plan at a customer
- **Weeks 1 to 2:** shadow 3 QA reviewers, time their reviews, map as-is, agree baseline numbers.
- **Weeks 3 to 6:** model one product line, connect calibration, LIMS and training data, run in parallel with manual review.
- **Weeks 7 to 10:** UAT with QA, measure review time and missed-impact rate against baseline, go live on one line.
- **After go-live:** track adoption weekly, add the next product line, feed reusable templates back to product.

---

*All products, batches, people and numbers are synthetic.*
