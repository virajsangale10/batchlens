---
title: BatchLens product doc
---

# BatchLens: product doc

**By** Viraj Sangale · **Status:** working demo with made-up data, not tested with users

[Open the demo](./) · [Code](https://github.com/virajsangale10/batchlens)

## 1. The problem

Before a medicine batch ships, a quality reviewer checks its record. US rules (21 CFR 211.192) require the quality unit to review production records and to investigate any unexplained discrepancy. The investigation must **extend to other batches** that may be linked to the same failure.

That last part is what this project is about. Finding a bad value is the easy half. The harder question is: *what else did the same cause touch?*

**What I know:** the rule above, and that products for reviewing only exceptions already exist.
**What I am assuming:** that reviewers lose most time on cross-checking, and that links to other batches are found late. I have not spoken to a QA reviewer yet, so treat both as guesses.

## 2. Who it is for

One person: the **QA reviewer** who signs off a batch at a mid-size tablet plant. The QA head and production supervisor care about the result but are not the user.

## 3. The main choice

| Option | Good | Bad | Decision |
|---|---|---|---|
| Highlight every line that breaks a rule | Simple | 10 flags hide 4 real problems | No |
| **Group flagged lines by shared cause, then list other batches** | Fewer things to judge, and it answers the "what else" question | Needs linked data on calibration, lots and training | **Chosen** |
| Let an AI model read the record and decide | Handles free text | Answers can change between runs, which is hard to defend in an inspection | No |

**What I gave up:** the rules only see structured data. A handwritten note that explains a reading would be missed.

## 4. Rules

| Rule | Fires when |
|---|---|
| `OUT_OF_RANGE` | A reading is outside its limit |
| `MISSING_VALUE` | Nothing was recorded. Missing is never a pass |
| `NOT_AS_SPECIFIED` | A setting or check is not what the recipe says (browser rules only) |
| `MISSING_VERIFIER` | No second person, or the same person verified their own work |
| `LOT_PAST_RETEST` | A material was used after its retest date |
| `INSTRUMENT_OVERDUE` | A reading came from an instrument past its calibration date |
| `SIGNER_NOT_TRAINED` | The signer was not trained on the procedure version in force that day |

A retest date is not an expiry date. A lot past its retest date may be fine, but it must be tested again before use.

Out-of-range readings from an overdue probe are grouped under the probe, because the reading cannot be trusted either way.

## 5. What already exists

MasterControl, Körber (PAS-X) and Leucine all sell batch-record software, and review by exception is an established idea. I have only read about these products and have not used them. The part I wanted to explore is grouping by cause and showing the other batches at the moment of review.

## 6. Not building

- **AI that decides or signs.** A named person must own the decision.
- **An electronic batch record.** Plants already have one.
- **Links to real plant systems.** Pointless before a reviewer says the screen is useful.
- **Reading scanned paper.** A different and bigger problem.

## 7. What a self-review changed

In December 2026 I checked this project against a strict list of rules. It did badly, so I fixed these:

| Before | What was wrong | After |
|---|---|---|
| "4 exceptions" typed into the page | The untrained signer had signed six lines and only one was flagged | Rules run on all 42 lines: 10 flags, 4 causes |
| "Agent" and "confidence 92%" labels | Nothing calculated them and there was no AI | Removed. The trace is labelled as prepared |
| "Chain intact ✓" always shown | Nothing checked it | Real check, with a button to break it |
| Release screen filled in a reason that said "Hold" | It could be signed by accident | Release needs its own written reason |
| Phone showed a tiny desktop page | Unreadable | Proper phone layout |

## 8. How I would know it works

Not measured yet. The first test is 5 QA reviewers, each reviewing one paper-style record and one BatchLens record with the same planted problems.

| Measure | I would continue if |
|---|---|
| Problems found | BatchLens finds at least as many |
| Time taken | At least a third faster |
| Other batches named | 4 of 5 reviewers find the shipped one |
| Trust | They can say why the hidden lines are safe to skip |

These limits are my own choice. **I would stop** if reviewers read all 42 lines anyway.

## 9. Risks

| Risk | What I would do |
|---|---|
| A rule misses something and the reviewer never looks | Keep every passed line one click away, and sample some for manual review |
| Calibration or training data is out of date | Show when each source was last updated, and treat missing data as a flag |
| Grouping hides a second problem on the same line | The line list still shows each line. In testing, plant a line with two causes |

*All products, batches, people and numbers are made up.*
