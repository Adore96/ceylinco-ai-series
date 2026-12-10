# Week 2: core app and garage estimate AI

Wednesday 9 December 2026. We build the Customer 360 app, then read garage estimates with AI.

> **The AI reads. SQL decides. A person signs off when SQL says no.**

| File or folder                | What it is                                                                                  |
|-------------------------------|---------------------------------------------------------------------------------------------|
| `week2-deck.pptx`             | The slides.                                                                                 |
| `week2-build-reference.pdf`   | One page per build step: clicks, code and a screenshot. Build at your own pace.             |
| `week2-build-guide.md`        | The full build script, step by step.                                                        |
| `week2-extraction-results.md` | How the AI did on the 12 test estimates.                                                    |
| `sql/01_seed_data.sql`        | Customers, policies, vehicles and claims. Run after `01-shared/sql/00_schema.sql`.          |
| `sql/02_extract_estimate.sql` | The AI reads an estimate image into JSON.                                                   |
| `sql/03_check_estimate.sql`   | SQL checks decide if the JSON can be trusted.                                               |
| `sql/04_create_claim.sql`     | Turn a checked estimate into a claim.                                                       |
| `estimates/`                  | 12 synthetic garage estimates (`E01.jpg` to `E12.jpg`) and the correct answers in `truth/`. |
| `deck-source/`                | HTML source the deck is built from. You do not need it to follow the session.               |
