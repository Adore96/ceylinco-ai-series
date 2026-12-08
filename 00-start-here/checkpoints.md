# Week 2 checkpoints: recover a failed live step

> **If a step breaks on stage, import the stage before it and keep going.**

During rehearsal, export the app after each block of `03-week2/week2-build-guide.md`. On the day, a failed step costs one import, not ten minutes of debugging in front of the room.

## What an import does and does not restore

| Restores                                                      | Does not restore                                                         |
|---------------------------------------------------------------|--------------------------------------------------------------------------|
| Pages, items, processes, regions                              | Table rows (estimates, claims)                                           |
| The Task Definition `Estimate Review` (it belongs to the app) | Procedures `extract_estimate`, `check_estimate`, function `create_claim` |
|                                                               | The AI service `claude` (a workspace setting; it stays as it is)         |
|                                                               | Tasks already created in the workspace                                   |

So recovery is always **SQL scripts for the database + an import for the app**.

## The stages

Folder: `apex/week2/`. File names: `stage-N.sql`.

| Stage   | Export after | Contains                                                                                                            | Use it when this step fails | Database needs                                                 |
|---------|--------------|---------------------------------------------------------------------------------------------------------------------|-----------------------------|----------------------------------------------------------------|
| (none)  | step 1       | no app                                                                                                              | step 1                      | `01-shared/sql/00_schema.sql`, `03-week2/sql/01_seed_data.sql` |
| stage-1 | step 3       | wizard pages: Customers (report + form), Policies, Vehicles, Claims, Estimates, Customer 360 (Side by Side, page 8) | step 3                      | step 1                                                         |
| stage-2 | step 4       | + Vehicles and Claims regions on Customer 360                                                                       | step 4                      | step 1                                                         |
| stage-3 | step 6       | + page 20 Upload Estimate (P20_FILE, P20_ESTIMATE_ID, UPLOAD)                                                       | step 6                      | step 1                                                         |
| stage-4 | step 7       | + Save estimate, Read check and claim (extract only), Latest estimate region                                        | step 7 or 8                 | step 1, `02_extract_estimate.sql`                              |
| stage-5 | step 11      | + Read check and claim with check and claim                                                                         | step 10 or 11               | + `03_check_estimate.sql`, `04_create_claim.sql`               |
| stage-6 | step 14      | + Task Definition Estimate Review (Task Details page 12), Send to review, page 30 My Reviews                        | step 12, 13 or 14           | same as stage-5                                                |

stage-6 is the finished Week 2 app. Week 3 can start from it.

All six stages were exported on 30 Nov 2026 during the end-to-end rehearsal (about 290 to 500 KB each). They are on the presenter laptop in `apex/week2/`, not in git.

## Export a stage (rehearsal)

**Clicks**: App Builder > the app > **Export / Import** tile > **Export** > Next. On "Export Application": Format **SQL**, Type **Standard Export**. Click **Export** (top right). The browser downloads `f<app id>.sql`; rename it to `stage-N.sql` (rehearsal).

- Export type: **Standard** ("Full Export" adds workflow and task activity and saved reports; we do not need them).
- Format: **SQL**. Why not APEXlang: importing an APEXlang file needs ORDS 26.3.0 or later and a REST-enabled schema (docs). UNVERIFIED: the ORDS version on oracleapex.com.
- Save the file as `apex/week2/stage-N.sql`.

**Source**: docs, "Exporting an Application" (formats SQL and APEXlang; types Standard, Runtime, Full, Custom; Tip: application > Export / Import > Export). Page Designer > Utilities also lists Export (env).

## Import a stage (on stage)

**Clicks**

1. App Builder > **Import**. Choose `apex/week2/stage-N.sql`. Next.
2. Parsing Schema: the workspace schema. Build Status: Run and Build Application.
3. Import As Application: **Auto Assign New Application ID**. Install.
4. Run the new app and sign in on its login page.
5. After the session: delete the broken app. Keep "Lanka Shield Claims (rehearsal)" for later exploring.

**Say**: "This is how you move an APEX app between environments: export, version control, import. Your DBAs already do this with schema scripts."

**Source**: docs, "Importing Export Files" (App Builder > Import; Parsing Schema; Build Status; Import As Application with Auto Assign New Application ID, Reuse Application ID, Change Application ID).

UNVERIFIED: the full round trip on the free workspace. Export one stage, import it with a new ID, and run it once in rehearsal.

## Data reset (before any re-upload)

The claim numbers must come out as CLM-26-0011, 0012, 0013 (`01-shared/reference-ids.md`). `create_claim` returns the old claim only for the **same estimate row**. A second upload of the same file is a new row and takes the next number. So reset the Case 1 data before you upload again.

**SQL Commands**:

```sql
-- WHY this order: ESTIMATES.claim_id and CLAIMS.estimate_id point at each
-- other. Break the link, remove the live claims, then the estimates.
-- The 10 seeded claims (CLM-26-0001 to 0010) stay.
update estimates set claim_id = null;
delete from claims where claim_no > 'CLM-26-0010';
delete from estimates;
commit;
```

Then upload again from E01, in order: E01 (and step 10), E02, E03.

Tasks created for deleted estimates stay in My Reviews. Approve or reject them only if they block the demo. Their approve action would fail on a missing row.

UNVERIFIED: what a Task Details page shows when the estimate row is gone.

## Full reset (worst case)

1. `01-shared/sql/99_drop_schema.sql` (SQL Scripts).
2. `01-shared/sql/00_schema.sql`, then `03-week2/sql/01_seed_data.sql` (SQL Scripts).
3. `02_extract_estimate.sql`, `03_check_estimate.sql`, `04_create_claim.sql` (SQL Commands). Why: dropping the tables invalidates the procedures, so compile them again.
4. Import the stage you need.

## Never commit the exports

An APEX SQL export holds the application ID and workspace details. CLAUDE.md forbids committing those. `.gitignore` excludes `apex/**/*.sql` and `apex/**/*.zip`. Keep the files on the presenter laptop and on a USB stick.

Checked in the 30 Nov exports (rehearsal):

- The header sets `p_default_workspace_id` and `p_default_application_id`.
- The files name the schema and the developer user in `p_created_by` / `p_updated_by`.
- stage-6 also carries the workspace credential "Credentials for claude" and the remote server for the AI service. The credential has **no secret** in the file and is marked `p_prompt_on_install=>true`: an import asks for the API key. UNVERIFIED: what that import prompt looks like when the
  credential already exists in the same workspace.

## Rehearsal checklist

- [x] Export stage-1 to stage-6 while following the guide (30 Nov).
- [ ] Round trip: import one stage with Auto Assign New Application ID, run it, upload E01.
- [ ] Run the data reset once and confirm E01 becomes CLM-26-0011 again.
- [ ] Copy `apex/week2/` to a USB stick.
