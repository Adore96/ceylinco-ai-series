# AI in Oracle APEX: three-session series

Material for a three-session series by **Noob Dev** on building AI features with Oracle APEX 26.2 on Oracle AI Database 26ai. The audience knows Oracle and SQL well and is new to APEX.

> **APEX is SQL with a screen.** Every component starts from a query you could already write; every AI feature is shown after the normal version, never instead of it.

All data is synthetic. The insurer, **Lanka Shield Assurance**, is fictional.

## Get the material

Clone this repository before the first session. It holds the documents, SQL scripts and data used in all three weeks.

```
git clone https://github.com/Adore96/ceylinco-ai-series.git
```

The Week 1 deck opens with a QR code that links here.

## The sessions

| Week | Topic                                      | Builds                                                                        |
|------|--------------------------------------------|-------------------------------------------------------------------------------|
| 1    | APEX and Oracle AI, component by component | Demos only: vector search and chunking in SQL, classifying call transcripts   |
| 2    | Core app and garage estimate AI            | Customer 360 app; image to JSON extraction, SQL checks, human approval, claim |
| 3    | Intelligent call centre                    | Triage, intent, an AI agent with PL/SQL tools, RAG in SQL, replies            |

Full plan: `00-start-here/plan.html`.

## Repository map

> **One folder per session, in teaching order.** Open the week you are in; everything for it is there.

```
00-start-here/   plan, workspace notes, FAQ, recovery checkpoints
01-shared/       8-table schema SQL, reference IDs, call transcripts (used by several weeks)
02-week1/        Week 1 deck, demo SQL, component map
03-week2/        Week 2 deck, build reference PDF, build guide, SQL, garage estimates
04-week3/        Week 3 (added before 16 December)
99-presenter/    presenter notes and build tools; attendees can skip it
```

Each folder has a `README.md` that lists its files.

### Cloned before 2 December?

Run `git pull`. Files moved from folders by type to folders by session:

| Old place | New place |
|-----------|-----------|
| `docs/plan.html`, `environment.md`, `apex-faq.md`, `checkpoints.md` | `00-start-here/` |
| `sql/00_schema.sql`, `sql/99_drop_schema.sql` | `01-shared/sql/` |
| `data/calls/`, `data/reference-ids.md`, `docs/quick-sql.txt` | `01-shared/` |
| `sql/week1/` | `02-week1/sql/` |
| `presentation/week1/week1-deck.pptx`, `docs/week1-component-map.md` | `02-week1/` |
| `sql/week2/` | `03-week2/sql/` |
| `data/estimates/` | `03-week2/estimates/` |
| `docs/week2-*.md`, `build-reference/week2-build-reference.pdf` | `03-week2/` |
| `sql/spikes/`, `docs/spikes.md`, deck notes, tools | `99-presenter/` |

## How to run the SQL

There is no installer. Each script is pasted into **SQL Workshop** in APEX:

- **SQL Commands** for a single statement or PL/SQL block.
- **SQL Scripts** for files with many statements.

Each file's header says which one to use and what output to expect.

## What you need

- An Oracle APEX workspace (the free one at oracleapex.com is enough).
- A **Generative AI Service** with static ID `claude` (Anthropic). Weeks 1 to 3.
- A **Vector Provider** with static ID `gemini_embed` (Google Gemini). Week 3.

API keys are entered only in APEX Web Credentials. They are never stored in this repository.

## Further reading

Plain-language articles on the main AI concepts: [medium.com/@adorekasun](https://medium.com/@adorekasun).
