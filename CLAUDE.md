# Working rules for this repo

Three-session series (brand: Noob Dev) on AI in Oracle APEX for senior technical leads at an insurer. Audience is strong in Oracle and SQL, new to APEX and AI. The presenter is also new to APEX, so **accuracy matters more than anything**.

## Read first

- `00-start-here/plan.html`: the client plan (sessions, timings, the application).
- `00-start-here/environment.md`: what the free APEX workspace supports, including spike test results.
- `99-presenter/spikes.md`: the spike tests and their fallbacks.
- `01-shared/reference-ids.md`: IDs that seed data, transcripts and estimates must share.

## Hard rules

- **Synthetic data only.** Fictional insurer: Lanka Shield Assurance.
- **Never commit** API keys, credentials, workspace names, schema names, App IDs, usernames, or the client's original workflow images.
  - One exception, decided by the presenter on 30 Nov 2026: the screenshots in `99-presenter/build-reference/` (and the PDF built from them) may show the rehearsal workspace name, schema, user and App ID. That workspace is deleted after the series. Everything else, including APEX exports, stays out of git.
- **No database connection from here.** Every SQL script is pasted by hand into SQL Workshop. So:
    - one idea per script, short;
    - the header says where to paste it (SQL Commands or SQL Scripts), and the expected output;
    - comments explain **why**, not what.
- **Verify every** package, function, parameter and click path against the official Oracle docs for **APEX 26.2** and **Oracle AI Database 26ai**. If only an older docs version confirms it, say which. Mark anything not confirmed with `UNVERIFIED:`.
- **Not available** on the workspace: `DBMS_CLOUD`, Select AI (`DBMS_CLOUD_AI`), ONNX models. Do not use them.
- **APEX 26.2 removed the RESTful Services pages** in SQL Workshop. Define ORDS endpoints with the ORDS PL/SQL API.
- **Commit after each file**, with a message that says why.

## Conventions

- Folders follow the teaching order so attendees find files without opening them: `00-start-here/`, `01-shared/` (used by more than one week), `02-week1/`, `03-week2/`, `04-week3/`, and `99-presenter/` for anything attendees do not need. Put new files in the folder of the week that uses them.
- AI service static ID: `claude`. Vector Provider static ID: `gemini_embed`.
- Shared schema: `01-shared/sql/00_schema.sql` (source of truth); reset with `01-shared/sql/99_drop_schema.sql`.
- Per-week SQL: `02-week1/sql/`, `03-week2/sql/`, `04-week3/sql/`, numbered in run order.
- Spike objects start with `SPIKE_` and are removed by `99-presenter/spikes-sql/S9_cleanup.sql`.
- Writing style for docs: simple English, short sentences, active voice. Each teaching point gets a one-line anchor (for example "APEX is SQL with a screen").
