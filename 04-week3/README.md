# Week 3: intelligent call centre

Wednesday 16 December 2026. Triage, intent, an AI agent with PL/SQL tools, RAG in SQL, and replies.

> **The AI drafts. SQL rules decide who sends it.**

| File | What it is |
|------|------------|
| `week3-build-guide.md` | The presenter script: steps, clicks, settings tables, expected results, timings. |
| `week3-deck.pptx` | The slides: an overview of the case first, then one slide per build step with its PDF page. Source in `deck-source/`. |
| `week3-build-reference.pdf` | The same build for attendees: one page per step with a screenshot. |
| `week3-embeddings-setup.md` | How the knowledge base search works: chunk, embed, search, and why the cut-off is 0.35. |
| `week3-results.md` | All 30 calls run end to end on 11 Dec 2026: flag, intent, reply status, and what changed between runs. |
| `week3-production-notes.md` | Voice, logging, limits, keys, cost per call in LKR, and what Autonomous Database adds. |
| `sql/01` to `sql/12` | The scripts, in run order. Each header says where to paste it and what you should see. |
| `kb/` | The six synthetic knowledge base documents (products, branches, claim process, FAQ). |

The call transcripts are in `01-shared/calls/`. Week 3 needs the Week 2 app and its claims CLM-26-0011 to 0013.
