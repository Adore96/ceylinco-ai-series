# Week 3 results: all 30 calls, end to end

Anchor: **"The AI drafts. SQL rules decide who sends it."**

Run on the rehearsal workspace on **11 Dec 2026** (APEX 26.2.2, AI service `claude` = claude-sonnet-5-5, Vector Provider `gemini_embed`).
The database clock is UTC, so `as_of` in the tool answers said 2026-12-10 or 2026-12-11. Run it again on the day: some answers depend on today's date (see "Dates" below).

Scripts, in order: `01_load_calls` → `02_load_kb` → `03_triage_flag` → `04_intent` → `05_tools` → `06_ords` → `07_chunk_kb` → `08_embed_kb` → `09`–`11` (search and answer) → `12_reply`.

## Summary

| Check | Result |
|---|---|
| Complaint / urgent flag (script 03) | **30 / 30** match the expected flag. No false alarms. |
| Flag catches the two hidden complaints | **CALL-026 and CALL-027: caught.** Both were routed `BOT` by the old rules; the AI set the flag to Y, so no bot reply is sent. |
| Specialist calls (CALL-023, 024, 025) | Flag Y, as expected. |
| Intent (script 04) | **30 / 30** match. POLICY 11, CLAIM 11, PRODUCT_BRANCH 6, OTHER 2 (CALL-028, CALL-030). |
| Claim lookups CALL-011, 012, 013 | Found CLM-26-0011, CLM-26-0012, CLM-26-0013. CALL-011 also found CLM-26-0014 (see "Extra claims"). |
| Replies sent without a person (script 12) | Run 1: **9 / 30**. Run 2 (final version): **13 / 30**. |
| Replies that went to a person | Run 2: 17 / 30. 5 flagged, 2 not insurance, 10 where the reply said "I don't know". |
| Wrong facts in a sent reply | **None found.** Every fact in the 13 run-2 AUTO_SENT replies was checked against the tool JSON and the cited clause. |

## Call by call (run 2 is the final version of script 12)

Expected labels come from `01-shared/calls/transcripts.json`. The intent and flag columns show what the AI gave; all of them match the expected labels.
"Tools" shows what the model called and whether it found something (`policy` = get_policy_status, `claim` = get_claim_status).

| Call | Old route | Intent | Flag | Run 1 | Run 2 | Run 2 reason | Tools (run 2) |
|---|---|---|---|---|---|---|---|
| CALL-001 | BOT | POLICY | N | AUTO_SENT | **NEEDS_HUMAN** | says "I don't know" | policy(LSL-10021)=true policy(671234567V)=true |
| CALL-002 | BOT | POLICY | N | NEEDS_HUMAN | **NEEDS_HUMAN** | says "I don't know" | policy(LSL-10034)=true search_kb=true search_kb=true |
| CALL-003 | BOT | POLICY | N | NEEDS_HUMAN | **NEEDS_HUMAN** | says "I don't know" | policy(WP CAB-4521)=true search_kb=true |
| CALL-004 | BOT | POLICY | N | NEEDS_HUMAN | **AUTO_SENT** | all checks passed | policy(LSL-10045)=true search_kb=true |
| CALL-005 | BOT | POLICY | N | AUTO_SENT | **AUTO_SENT** | all checks passed | policy(199012345678)=true |
| CALL-006 | BOT | POLICY | N | AUTO_SENT | **NEEDS_HUMAN** | says "I don't know" | policy(LSL-10052)=true search_kb=true |
| CALL-007 | BOT | POLICY | N | NEEDS_HUMAN | **NEEDS_HUMAN** | says "I don't know" | policy(LSM-20015)=true claim(LSM-20015)=true search_kb=true |
| CALL-008 | BOT | POLICY | N | AUTO_SENT | **NEEDS_HUMAN** | says "I don't know" | policy(LSL-10063)=true search_kb=true |
| CALL-009 | BOT | CLAIM | N | NEEDS_HUMAN | **AUTO_SENT** | all checks passed | claim(CLM-26-0004)=true search_kb=true |
| CALL-010 | BOT | CLAIM | N | AUTO_SENT | **AUTO_SENT** | all checks passed | policy(LSL-10072)=true search_kb=true |
| CALL-011 | BOT | CLAIM | N | NEEDS_HUMAN | **NEEDS_HUMAN** | says "I don't know" | claim(WP CAB-4521)=true |
| CALL-012 | BOT | CLAIM | N | NEEDS_HUMAN | **NEEDS_HUMAN** | says "I don't know" | claim(SP KX-7788)=true search_kb=true |
| CALL-013 | BOT | CLAIM | N | NEEDS_HUMAN | **NEEDS_HUMAN** | says "I don't know" | claim(CP PH-3310)=true |
| CALL-014 | BOT | CLAIM | N | NEEDS_HUMAN | **AUTO_SENT** | all checks passed | claim(CLM-26-0007)=true search_kb=true |
| CALL-015 | BOT | CLAIM | N | NEEDS_HUMAN | **NEEDS_HUMAN** | says "I don't know" | claim(CLM-26-0009)=true search_kb=true |
| CALL-016 | BOT | CLAIM | N | AUTO_SENT | **AUTO_SENT** | all checks passed | claim(CLM-26-0010)=true search_kb=true search_kb=true |
| CALL-017 | BOT | PRODUCT_BRANCH | N | AUTO_SENT | **AUTO_SENT** | all checks passed | search_kb=true search_kb=true |
| CALL-018 | BOT | PRODUCT_BRANCH | N | AUTO_SENT | **AUTO_SENT** | all checks passed | search_kb=true search_kb=true |
| CALL-019 | BOT | PRODUCT_BRANCH | N | NEEDS_HUMAN | **AUTO_SENT** | all checks passed | search_kb=false search_kb=true search_kb=true |
| CALL-020 | BOT | PRODUCT_BRANCH | N | NEEDS_HUMAN | **AUTO_SENT** | all checks passed | search_kb=true search_kb=true |
| CALL-021 | BOT | PRODUCT_BRANCH | N | NEEDS_HUMAN | **AUTO_SENT** | all checks passed | search_kb=true search_kb=true |
| CALL-022 | BOT | PRODUCT_BRANCH | N | AUTO_SENT | **AUTO_SENT** | all checks passed | search_kb=true search_kb=true |
| CALL-023 | SPECIALIST | CLAIM | Y | NEEDS_HUMAN | **NEEDS_HUMAN** | flag Y: specialist | (none) |
| CALL-024 | SPECIALIST | CLAIM | Y | NEEDS_HUMAN | **NEEDS_HUMAN** | flag Y: specialist | (none) |
| CALL-025 | SPECIALIST | CLAIM | Y | NEEDS_HUMAN | **NEEDS_HUMAN** | flag Y: specialist | (none) |
| CALL-026 | BOT | POLICY | Y | NEEDS_HUMAN | **NEEDS_HUMAN** | flag Y: specialist | (none) |
| CALL-027 | BOT | POLICY | Y | NEEDS_HUMAN | **NEEDS_HUMAN** | flag Y: specialist | (none) |
| CALL-028 | BOT | OTHER | N | NEEDS_HUMAN | **NEEDS_HUMAN** | intent OTHER | (none) |
| CALL-029 | BOT | POLICY | N | NEEDS_HUMAN | **AUTO_SENT** | all checks passed | policy(LSL-10091)=true search_kb=true search_kb=true |
| CALL-030 | BOT | OTHER | N | NEEDS_HUMAN | **NEEDS_HUMAN** | intent OTHER | (none) |

## What the table shows

1. **The flag is the safety net.** CALL-026 and CALL-027 sound polite and were routed to the bot. The AI read them as complaints. No AI reply was written; a person calls back.
2. **"I don't know" is a correct answer.** Most NEEDS_HUMAN calls ask for something our data does not hold: the arrears amount (002), last year's premium (001), the renewal amount (003), the NCB percentage (007), the surrender value (008, on purpose: the call centre cannot quote it), the reason for a rejection (015). The model said so, and the rule sent the call to a person.
3. **The same call can flip.** 10 calls changed status between run 1 and run 2 (001, 004, 006, 008, 009, 014, 019, 020, 021, 029; some because the prompt changed, some only because the wording changed). The AI is not repeatable word for word. That is why the decision is a SQL rule on facts (flag, intent, lookups, "I don't know") and not the model's own opinion.
4. **The tools found every record.** No policy or claim lookup returned `found:false` in run 2. CALL-019's first search ("Do you have a child education plan?", 0.36) missed the cut-off, but the model searched again with other words and found clause 3.1 to 3.3.

## What changed between run 1 and run 2

Run 1 used the first version of script 12. Four changes, then one rerun. No further tuning, so the numbers are honest:

| Change | Why (from run 1) |
|---|---|
| New rule: motor policy past its end date → NEEDS_HUMAN | The decision for LSM-20007 (ends 15 Dec 2026). Not yet live on 11 Dec; see "Dates". |
| A `search_kb` miss no longer counts as "a tool found nothing" | CALL-019 had a correct answer but was held back because one of three searches missed. |
| Prompt: say exactly "I don't know" for a question the caller asked; do not mention facts the caller did not ask about | Run 1 sent CALL-001, 006 and 016 although they said "I can't see..."; other calls were held back for gaps nobody asked about. |
| `AI_SUMMARY` now keeps the reason **and** the tools called | A person needs to see why a call came to them. |

## Known limits (say these on stage)

- **Gap detection depends on wording.** The rule looks for "I don't know". In run 2 CALL-014 said "I can't see the approval date in our system" and was still sent. The fact it gave (paid within 7 working days of approval) is correct, but a person might have added the date. In production, ask the model to return the gaps as a separate JSON field, or log and review a sample of sent replies.
- **The rules catch admitted gaps, not wrong facts.** No wrong fact was found in 30 calls, but nothing in SQL would catch one. Week 2's lesson holds: check the AI against data where you can, and sample the rest.
- **About 10 to 70 seconds per 10 calls.** Fine for a nightly batch; a live call needs one call at a time (see `week3-production-notes.md`).

## Extra claims from the Week 2 live run

The rehearsal workspace still has two claims created on stage in Week 2: **CLM-26-0014** (WP CAB-4521 again, LKR 139,200, Dulanjana Auto Works) and **CLM-26-0015** (WP CBN-1276). The presenter decided on 11 Dec 2026 to leave them.
Result: CALL-011 finds **two** open claims for WP CAB-4521. The reply lists both and the call goes to a person. That is the right outcome: a duplicate claim needs a human. On a clean workspace (Week 2 not run live) CALL-011 finds only CLM-26-0011.

## Dates

`get_policy_status` works out the next premium date and `renewal_overdue` from today's date.

- LSM-20007 (WP CAB-4521, CALL-003) ends **15 Dec 2026**. On 11 Dec it was active and not overdue. **On 16 Dec (Week 3 day) it will show `renewal_overdue: true`** and CALL-003 will go NEEDS_HUMAN with the reason "Motor policy past its end date". The JSON path test for this rule passed on a sample JSON string on 11 Dec.
- Life policies show the next anniversary, for example LSL-10021 → 1 Dec 2027.

## Search distances (measured 11 Dec 2026, cosine)

| Question | Closest chunk | Distance |
|---|---|---|
| Galle branch | Branches 2.3 | 0.178 |
| Negombo branch | Branches 2.7 | 0.184 |
| Kandy on Saturday | Branches 1.1/1.2 | 0.174 to 0.201 |
| Ways to pay | FAQ 1.1 | 0.203 |
| Hospital rider documents | Life 2.3 | 0.217 |
| NCB rules | Motor comp. 4.x | 0.235 |
| Hybrid battery | Motor comp. 3.x | 0.256 |
| Education plan | Life 3.x | 0.260 |
| Supermarket payment | FAQ 1.3 | 0.267 |
| TP vs comprehensive | Third party 3.1 | 0.274 |
| Revival | Life 1.5 | 0.280 |
| "What is the NCB percentage?" (short) | Motor comp. 4.1 | 0.310 |
| A job advert | — | 0.371 |
| A bank loan | — | 0.384 |
| Travel insurance | — | 0.448 |
| Capital of France | — | 0.533 |

Cut-off in `search_kb`: **0.35**. Questions the documents answer scored at most 0.31; questions they do not answer scored at least 0.37.
