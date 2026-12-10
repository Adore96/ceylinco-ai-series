# Week 2 flow: one page for the presenter

Keep this open during Case 1. Full clicks are in `03-week2/week2-build-guide.md`.

> **The AI reads. SQL decides. A person signs off when SQL says no.**

## What one click on "Upload and read" does (page 20)

Three processes run in order on the `UPLOAD` button.

1. **Save estimate**: copies the file from `APEX_APPLICATION_TEMP_FILES` into a new `ESTIMATES` row.
2. **Read, check and claim**:
    - `extract_estimate`: the AI reads the image. It writes `extracted_json` (garage, reg no, line items, total) and `model_score`.
    - `check_estimate`: four SQL checks write `check_results` and set `review_status`.
    - If `AUTO_OK`, `create_claim` makes the claim at once.
3. **Send to review**: runs only if `review_status = 'NEEDS_REVIEW'`. It creates an "Estimate Review" task for a person.

Anchor: "Read, check, and only then claim. In that order, every time."

## The four checks (any one false means NEEDS_REVIEW)

| Check                 | Question SQL asks                                            |
|-----------------------|--------------------------------------------------------------|
| `required_fields`     | Is it a garage estimate with reg no, garage, total, lines?   |
| `items_add_up`        | Does the SUM of line amounts equal the written total?        |
| `active_motor_policy` | Is the reg no on an ACTIVE motor policy in our tables?       |
| `model_confident`     | Is the model's own score at least 0.80?                      |

Anchor: "Trust the checks, not the model's opinion of itself."

## After a check fails: the review path

1. The person opens **My Reviews** (page 30) and clicks the task title.
2. **Approve**: status becomes `APPROVED`, the reviewer is recorded, and `create_claim` makes the claim with the **written** total.
3. **Reject**: status becomes `REJECTED`. No claim.

Anchor: "Only checked data becomes a claim." `create_claim` refuses anything that is not `AUTO_OK` or `APPROVED`.

## Which estimate shows what

Source: `03-week2/week2-extraction-results.md` (12 of 12 as expected).

| Image | Status       | Check that fails      | Why                                   | On review   |
|-------|--------------|-----------------------|---------------------------------------|-------------|
| E01   | AUTO_OK      | none                  | clean                                 | CLM-26-0011 |
| E02   | AUTO_OK      | none                  | clean                                 | CLM-26-0012 |
| E03   | NEEDS_REVIEW | `items_add_up`        | written 145,000; lines add to 118,500 | **Approve** gives CLM-26-0013 |
| E08   | NEEDS_REVIEW | `active_motor_policy` | policy is LAPSED                      | **Reject**  |
| E09   | NEEDS_REVIEW | `active_motor_policy` | vehicle not insured with us           | **Reject**  |
| E12   | NEEDS_REVIEW | `required_fields`, `active_motor_policy` | a fuel bill, no reg no | **Reject**  |

The model scored 0.93 to 0.97 on all of them, including E08 and E09. Only SQL against our own tables can see a lapsed policy.

## Order on the day (do not change it)

1. E01, then E02, then E03 (approve). Week 3 callers ask about CLM-26-0011 to 0013 (`01-shared/reference-ids.md`).
2. Only after that, if you want more review demos: E08, E09 or E12. **Reject them.**
    - Why reject E08: approving it makes CLM-26-0014 on a lapsed policy. That is the wrong lesson.
    - Why reject E09 and E12: `create_claim` looks up the vehicle by reg no. E09's vehicle is not in our tables, and E12 has no usable reg no, so the lookup finds no row and the Approved action fails. UNVERIFIED: how the task drawer shows that error. Not rehearsed.
3. Never upload E01 twice without the data reset. A second row takes the next claim number.
