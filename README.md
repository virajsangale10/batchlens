# BatchLens

**Batch review for pharma QA that shows only what broke a rule, grouped by cause.**

**[Live demo](https://virajsangale10.github.io/batchlens/)** · **[Product doc (PRD)](https://virajsangale10.github.io/batchlens/PRD.html)** · about 2 minutes, works on a phone

Product and design by Viraj Sangale. Code written with Claude Code. All plant data is made up, and no QA reviewer has tested it yet.

## The idea

A quality reviewer reads a batch record line by line before a batch can ship, then opens other systems to work out why something is wrong. BatchLens:

1. **Checks every line with fixed rules.** In the demo, 10 of 42 lines break a rule.
2. **Groups them by cause.** Those 10 lines come down to 4 problems. One untrained signer explains six of them.
3. **Finds other batches with the same cause.** An overdue temperature probe leads to a batch that has already shipped.
4. **Leaves the decision to a person.** Release needs a written reason, and every action goes into a log that shows if it was edited.

## What is real and what is not

| Real | Made up or prepared |
|---|---|
| The rules, which check all 42 lines in your browser ([`rules.js`](rules.js)) | All batches, people and numbers |
| Grouping by cause, and finding other batches | The step-by-step trace, cause text and suggested actions for each problem |
| The same rules written separately in SQL ([`backend/`](backend)) | Sign-in and signatures |
| The SHA-256 log check (try "Try editing an old event") | The time and cost calculator's starting numbers |

There is **no AI in the demo** and no link to real plant systems. `backend/agent_tools.py` defines tools that an AI model could call later. Nothing calls them today.

## Run the checks

Needs Node 22.5 or newer. Nothing to install.

```bash
node --test tests/*.test.mjs      # 25 tests
node backend/run.mjs MF-24117     # the SQL version of the rules
```

The tests:
- plant faults by hand (a wrong weight, a blank reading, someone verifying their own work) and check each is caught
- check that values exactly on a limit pass
- check that the browser rules and the SQL rules flag the same lines and the same batches

They show that the rules do what I meant. They do not show that these are the right rules for a real plant. Only a QA reviewer can say that.

## Files

```
index.html              the demo
rules.js                the rules, grouping, and log check
tests/                  25 tests
PRD.md                  problem, choices, risks, what I would test
backend/                the same rules in SQLite, with all 42 lines
```

Shortcuts: `J`/`K` next or previous problem, `I` show the trace, `S` sign, `D` batch decision, `?` help.
