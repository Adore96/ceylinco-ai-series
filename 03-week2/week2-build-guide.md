# Week 2 build guide: Case 1, garage estimate document AI

Presenter script for Wednesday 2 December 2026. Use it in rehearsal and on the day.

> **The AI reads. SQL decides. A person signs off when SQL says no.**

**Rehearsed end to end on 30 November 2026** (APEX 26.2.2, free workspace). Every step below ran in that order and gave the result shown. The screenshots of that run are in `03-week2/week2-build-reference.pdf`.

How to read each step:

- **Clicks**: the exact path in APEX 26.2. Click only. **Never type a URL in the builder tab.** It ends the builder session (`00-start-here/environment.md`).
- **Say**: the teaching point. Read it, or say it in your own words.
- **Expect**: what the screen shows when the step works.
- **Fallback**: what to do when it does not. Stages are in `00-start-here/checkpoints.md`.
- **Source**: where each fact comes from. "rehearsal" = the 30 Nov run, "env" = `00-start-here/environment.md`, "results" = `03-week2/week2-extraction-results.md`, "docs" = the Oracle APEX 26.2 documentation page named. `UNVERIFIED:` = not tested and not in the docs.

Times are minutes from the start of the session (0:00).

| Block                                    | Minutes | Clock        | Steps                        |
|------------------------------------------|---------|--------------|------------------------------|
| Recap of Week 1                          | 10      | 0:00 to 0:10 | slides only                  |
| Data model                               | 20      | 0:10 to 0:30 | 1, 2                         |
| Core app                                 | 45      | 0:30 to 1:15 | 3, 4                         |
| Break                                    | 15      | 1:15 to 1:30 |                              |
| Case 1a: upload and AI extract           | 35      | 1:30 to 2:05 | 5 to 8                       |
| Break                                    | 10      | 2:05 to 2:15 |                              |
| Case 1b: checks, approval, save as claim | 50      | 2:15 to 3:05 | 9 to 15                      |
| Q&A                                      | 25      | 3:05 to 3:30 | step 16 if time is left over |

Page numbers in the finished app (rehearsal): 1 Home, 2 Customers, 3 Customer (form), 4 Policies, 5 Vehicles, 6 Claims, 7 Estimates, 8 Customer 360, 9 Customer (form for Customer 360), 10 Policy (form), 12 Task Details, 20 Upload Estimate, 30 My Reviews, 9999 Login.

---

## Pre-flight (the evening before, and again 30 minutes before the session)

The live build must create claims **CLM-26-0011, 0012 and 0013** in that order. Week 3 callers ask about those numbers (`01-shared/reference-ids.md`). The rehearsal workspace already holds them, so reset first.

1. **Check the stage exports** in `apex/week2/` (stage-1 to stage-6, see `00-start-here/checkpoints.md`).
2. **Rename the rehearsal app, do not delete it.** App Builder > "Lanka Shield Claims" > **Edit Application Definition** (top right) > Name `Lanka Shield Claims (rehearsal)`, Application Alias `LANKA-SHIELD-CLAIMS-REHEARSAL`. Apply Changes.
    - Why keep: you can explore it after the session.
    - Why rename the name **and** the alias: the live build creates a second app called "Lanka Shield Claims". Freeing the alias gives the new app the clean URL alias `lanka-shield-claims` (rehearsal).
    - The old app breaks while the tables are dropped (step 4 below). It works again after step 1 recreates them.
3. **Close open tasks.** The Unified Task List shows every task in the workspace (env). Find them in SQL Commands:

   ```sql
   select task_id, application_id, subject, state_code, outcome_code
     from apex_tasks
    order by task_id;
   ```

   For each row with state ASSIGNED, run that app, open its task list, open the task and click Approve or Reject. On 30 Nov one old "Spike Review" task (Noob Dev Spikes app) was still ASSIGNED (rehearsal).
4. **Run `01-shared/sql/99_drop_schema.sql`** (SQL Scripts). Expect "8 Table dropped." Why: `00_schema.sql` fails if the tables still exist.
    - Other apps in the workspace that use these tables lose their rows too. On 30 Nov this was accepted (rehearsal).
    - Do not run `00_schema.sql` yet. Step 1 runs it live.
5. **Keep** the Generative AI Service `claude` and the Vector Provider `gemini_embed`. They are workspace settings.
6. **Sign in** to the workspace in Chrome. When you first run the new app, it opens its own login page in a new tab. Sign in there too (env).
7. **Check the outage notices** on the workspace home page (System Message). The service announces maintenance windows there.
8. **Break-the-AI tools** (step 16): Python with Pillow, Edge, and a Caveat `.ttf` font file on the presenter laptop. Run one test render the day before.
9. **Open these files** ready to copy: `01-shared/sql/00_schema.sql`, `03-week2/sql/01_seed_data.sql`, `02_extract_estimate.sql`, `03_check_estimate.sql`, `04_create_claim.sql`, and this guide. Keep `03-week2/estimates/` open in Explorer.

---

## Data model (0:10 to 0:30)

### Step 1. Create the tables and the seed data (8 min, 0:10 to 0:18)

**Clicks**

1. SQL Workshop > **SQL Scripts** > **Create**.
2. Paste `01-shared/sql/00_schema.sql`. Script Name `00_schema`. Click **Run**. On the "Run Script" page, click **Run** again.
3. SQL Scripts > Create. Paste `03-week2/sql/01_seed_data.sql`. Script Name `week2_01_seed_data`. Run, then Run.
    - Tip: a script saved in an earlier rehearsal stays in the SQL Scripts list. Click its Run icon instead of pasting again.

**Say**

- "APEX is SQL with a screen. Everything we build today sits on these eight tables."
- "The seed data is generated from one spec file. The estimates you will see later come from the same file. That is why every reg number on paper exists in our tables."

**Expect**

- Schema: "16 Statements Processed, 16 Successful, 0 With Errors" (rehearsal).
- Seed: "136 Statements Processed, 136 Successful, 0 With Errors" (rehearsal).
- Rows: customers 40, policies 60 (35 life, 25 motor), vehicles 25, claims 10.

**Fallback**

- An error in `00_schema` that says the name is already used: the reset was skipped. Run `99_drop_schema.sql`, then both scripts again.
- Any seed row fails: run `99_drop_schema.sql`, `00_schema.sql`, then `01_seed_data.sql` again. Do not fix rows by hand.

**Source**: rehearsal; script headers.

### Step 2. Tour the model (12 min, 0:18 to 0:30)

**Clicks**

1. SQL Workshop > **Object Browser** > Tables > **ESTIMATES**. The Columns tab shows the columns.
2. Optional: SQL Workshop > Utilities > Quick SQL. Paste `01-shared/quick-sql.txt` below its dashed line. Click Generate SQL.

**Say**

- Walk the mind map slide: customer, policy, vehicle, claim, estimate.
- On ESTIMATES: "`image` is a BLOB. `extracted_json` is the native JSON type: that is where the AI's answer goes. `check_results` is where SQL writes its verdict."
- "`created_on` is DEFAULT ON NULL. An APEX form sends an explicit NULL for an empty item, and a plain DEFAULT does not fire for an explicit NULL."

**Expect**: ESTIMATE_ID (identity BY DEFAULT), FILE_NAME, MIME_TYPE, IMAGE (BLOB), EXTRACTED_JSON (JSON), CHECK_RESULTS (JSON), and the other columns (rehearsal).

**Fallback**: use the EER slide.

---

## Core app (0:30 to 1:15)

### Step 3. Create the app with the wizard (20 min, 0:30 to 0:50)

**Clicks**

1. App Builder > **Create**. A quick Name box appears first. Click **Use Create App Wizard**.
2. Name: `Lanka Shield Claims`.
3. Click **Add Page**. The dialog can take **10 to 20 seconds** to show the page types. Wait for it.
4. **Interactive Report**. Page Name `Customers`. Table or View: click the list icon, pick `CUSTOMERS`. Tick **Include Form**. Click **Add Page**.
5. Add Page > Interactive Report. `Policies`, table `POLICIES`. Include Form off. Add Page.
    - From the second report on, the dialog also offers **Drill Down Link**. Leave it closed.
6. Add Page > Interactive Report. `Vehicles`, table `VEHICLES`. Add Page. (Type the table name in the list's search box if it is not visible.)
7. Add Page > Interactive Report. `Claims`, table `CLAIMS`. Add Page.
8. Add Page > Interactive Report. `Estimates`, table `ESTIMATES`. Add Page. Why: we look at what the AI read on this report.
9. Add Page > **Master Detail**. Choose **Side by Side**. Page Name `Customer 360`. Table `CUSTOMERS`. Primary Display Column `FULL_NAME`. Secondary Display Column `NIC`. Detail Table `POLICIES`. Add Page.
    - The wizard offers only Side by Side and Stacked here. The Detail Table list shows only tables with a foreign key to the master (`CALLS`, `POLICIES`). Up to four detail tables (rehearsal).
10. Click **Create Application**. It takes about 30 to 40 seconds.

**Say**

- "One wizard, seven pages, no code. Each page is a SQL query on our tables."
- "Interactive Report: the user can filter, sort and download without us writing anything."
- "Look at the Claims report: the wizard already shows the policy number and the reg number instead of the internal IDs. It read our foreign keys."

**Expect**: the application home lists pages 1 Home, 2 Customers, 3 Customer, 4 Policies, 5 Vehicles, 6 Claims, 7 Estimates, 8 Customer 360, 9 Customer, 10 Policy, 9999 Login Page (rehearsal).

**Fallback**: import **stage-1** (`00-start-here/checkpoints.md`).

**Source**: rehearsal. Page types: docs, "Understanding Page Types, Features, and Settings".

### Step 4. Make Customer 360 show vehicles and claims (20 min, 0:50 to 1:10)

Customer 360 (page 8) shows a customer list on the left and, for the chosen customer, a Customers region and a Policies region. Vehicles and claims are not direct children of CUSTOMERS, so we add two report regions.

**Clicks**

1. App Builder > the app > page **8 Customer 360**. In the Rendering tree, under Body, select **Policies**. It is a Classic Report with the server-side condition "Item is NOT NULL: `P8_CUSTOMER_ID`".
2. Right-click **Policies** > **Duplicate**. Select the copy:
    - Name `Vehicles`.
    - Source > Type **SQL Query**. Open the Code Editor, select all, and paste:

      ```sql
      select v.reg_no, v.make, v.model, p.policy_no, p.status
        from vehicles v
        join policies p on p.policy_id = v.policy_id
       where p.customer_id = :P8_CUSTOMER_ID
      ```

    - Advanced > Static ID `vehicles`.
3. Right-click **Vehicles** > **Duplicate**. Select the copy: Name `Claims`, Static ID `claims`, SQL Query:

   ```sql
   select c.claim_no, c.claim_type, c.status, c.amount_lkr, c.incident_date
     from claims c
     join policies p on p.policy_id = c.policy_id
    where p.customer_id = :P8_CUSTOMER_ID
    order by c.claim_no
   ```

4. Click **Save**. Run the app (sign in on its login page). Open **Customer 360**, search `Kasun`, click **Kasun Ranasinghe**.

**Say**

- "Customer 360 is a few queries on one screen. You write these queries every day."
- "Duplicate keeps the condition and the layout. We only changed the SQL."
- "`:P8_CUSTOMER_ID` is a bind variable. Never string concatenation."

**Expect**: Policies LSL-10160 and LSM-20007; Vehicles WP CAB-4521 (Toyota Aqua); Claims "No data found". After Case 1, Claims shows CLM-26-0011 (rehearsal).

**Fallback**: import **stage-2**.

**Source**: rehearsal. "Page Items to Submit" was not needed.

Spare 5 minutes (1:10 to 1:15): questions, or show the Interactive Report search on CLAIMS.

**Break (1:15 to 1:30).**

---

## Case 1a: upload and AI extract (1:30 to 2:05)

### Step 5. Compile the extraction procedure (4 min, 1:30 to 1:34)

**Clicks**: SQL Workshop > **SQL Commands**. Paste `03-week2/sql/02_extract_estimate.sql` (with the final `/`). Click **Run**.

**Say**

- "The AI reads. SQL decides. This procedure is the 'reads' part."
- Point at three places in the code:
    - `apex_ai.generate` with `p_attachments`: the image goes with the prompt.
    - The prompt asks for JSON only. "We asked APEX to enforce a JSON schema. On our Claude service that failed every time, so we ask in the prompt and check with `IS JSON`."
    - "Copy the total exactly as written. Do not add up the lines yourself." "Remember this line. It matters in an hour."

**Expect**: "Procedure created." (rehearsal).

**Fallback**: paste again; if the tables are missing, run step 1.

**Source**: rehearsal; env S1 (attachment PASS) and S2 (schema mode FAIL).

### Step 6. Build the upload page (15 min, 1:34 to 1:49)

The generated form failed to fill MIME_TYPE and FILE_NAME on insert (ORA-01400). We use the documented temporary-file pattern instead.

**Clicks**

1. App Builder > the app > **Create Page** > Component tab > **Blank Page** > Next.
2. Page Number **`20`** (10 is already the Policy form). Name `Upload Estimate`. Leave Use Navigation on. **Create Page**.
3. Rendering tree: right-click **Body** > **Create Region**. Name `Upload`.
4. Right-click **Upload** > **Create Page Item**:
    - Name `P20_FILE`. Type **File Upload**. Label `Estimate image`.
    - Storage > Type: **Table APEX_APPLICATION_TEMP_FILES** (already the default).
    - Storage > Purge File at: **End of Request**.
    - File Types: `image/*`.
    - Validation > **Value Required**: On.
5. Right-click **Upload** > Create Page Item. Name `P20_ESTIMATE_ID`. Type **Hidden**.
6. Right-click **Upload** > **Create Button**. Button Name `UPLOAD`. Label `Upload and read`.
7. **Save**.

**Say**

- "A File Upload item puts the file in a temporary table, `APEX_APPLICATION_TEMP_FILES`. The item's value is the key of that row. Our process copies the row into our own table."
- "End of Request: APEX deletes the temporary file when this page submit ends. We have copied it by then."
- "Value Required: no file, no AI call."

**Expect**: Rendering tree shows Upload > Region Body > P20_FILE, P20_ESTIMATE_ID, UPLOAD (rehearsal).

**Fallback**: import **stage-3**.

**Source**: rehearsal; docs, "About Item Types", File Upload section (Storage Type options, `where name = :item`).

### Step 7. Add the save and read processes (8 min, 1:49 to 1:57)

**Clicks**

1. Page Designer > **Processing** tab (third icon above the tree). Right-click **Processing** > **Create Process**.
2. Name `Save estimate`. Type **Execute Code**. Open the PL/SQL Code editor and paste:

   ```sql
   declare
       l_id estimates.estimate_id%type;
   begin
       -- WHY copy from the temporary table: it holds the file name and
       -- MIME type that the generated form failed to fill (ORA-01400).
       for f in ( select filename, mime_type, blob_content
                    from apex_application_temp_files
                   where name = :P20_FILE ) loop
           insert into estimates ( file_name, mime_type, image )
           values ( f.filename, f.mime_type, f.blob_content )
           returning estimate_id into l_id;
       end loop;
       :P20_ESTIMATE_ID := l_id;
   end;
   ```

   OK. Success Message: `Estimate &P20_ESTIMATE_ID. saved.` Server-side Condition > When Button Pressed: `UPLOAD`.
3. Right-click Processing > Create Process. Name `Read, check and claim`. Type Execute Code. Code (for now it only reads):

   ```sql
   begin
       extract_estimate( :P20_ESTIMATE_ID );
   end;
   ```

   When Button Pressed: `UPLOAD`. It gets Sequence 20, after Save estimate.
4. Rendering tab: right-click **Body** > Create Region. Name `Latest estimate`. Type **Classic Report**. Source > Type **SQL Query**:

   ```sql
   select estimate_id, file_name, garage_name, model_score, review_status,
          json_serialize( check_results ) as checks,
          ( select claim_no from claims c where c.claim_id = e.claim_id ) as claim_no
     from estimates e
    where e.estimate_id = :P20_ESTIMATE_ID
   ```

5. **Save**.

**Say**

- "Two processes, in order, on one button. First save the file. Then call the same procedure we compiled in SQL Commands. The page is a thin screen over database code."

**Expect**: Processing > Processes shows Save estimate, then Read, check and claim (rehearsal).

**Fallback**: import **stage-4**.

**Source**: rehearsal.

### Step 8. Upload E01 and look at the JSON (8 min, 1:57 to 2:05)

**Clicks**

1. App tab: open **Upload Estimate** from the side menu. (Reload the app tab first if the menu entry is missing.)
2. Choose `03-week2/estimates/E01.jpg`. Click **Upload and read once**, then wait. The AI call takes a few seconds and the page reloads by itself. Do not click again.
3. Builder tab > SQL Commands:

   ```sql
   select estimate_id, model_score, json_serialize( extracted_json pretty ) as json
     from estimates
    order by created_on desc
    fetch first 1 row only;
   ```

**Say**

- "Garage, reg number, six line items, total. Read from a picture in a few seconds."
- "The model also gives itself a score: 0.97. Hold that thought."
- "Order by `created_on`, not by ID. On this cloud service identity values are not in insert order."

**Expect**

- "Estimate N saved." Latest estimate: E01.jpg, DULANJANA AUTO WORKS, model score .97, review status empty (rehearsal).
- JSON: reg_no "WP CAB-4521", vehicle "Toyota Aqua", 6 line items, total_lkr 139200, confidence 0.97 (rehearsal). The model copies the garage name as printed, in capitals.

**Fallback**

- The upload fails: run the data reset (`00-start-here/checkpoints.md`), import stage-4, upload again.
- The AI service is down: fill the row from the truth file, then carry on:

  ```sql
  update estimates
     set extracted_json = json( '<paste 03-week2/estimates/truth/E01.json here>' ),
         model_score    = 0.97,
         garage_name    = 'DULANJANA AUTO WORKS'
   where file_name = 'E01.jpg';
  commit;
  ```

  Say so honestly: "The service is down. Here is what it returned in rehearsal."
- **Never upload E01 a second time without the data reset.** A second E01 row would take the next claim number and shift every number after it.

**Source**: rehearsal; results.

**Break (2:05 to 2:15).** Leave the E01 row as it is. Step 10 uses it.

---

## Case 1b: checks, approval, save as claim (2:15 to 3:05)

### Step 9. Compile the checks and the claim gate (4 min, 2:15 to 2:19)

**Clicks**: SQL Commands. Paste `03-week2/sql/03_check_estimate.sql`. Run. Paste `03-week2/sql/04_create_claim.sql`. Run.

**Say**

- "Trust the checks, not the model's opinion of itself."
- The four checks in the header of `03`: required fields; line items add up (`JSON_TABLE` + `SUM`); vehicle on an ACTIVE motor policy (reg compared without spaces or hyphens); model score at least 0.80. "Any one failure sends it to a person."
- `04`: "Only AUTO_OK or APPROVED estimates become claims. Anything else raises an error. No page can skip the review."

**Expect**: "Procedure created." then "Function created." (rehearsal).

### Step 10. Check E01 from SQL and make CLM-26-0011 (5 min, 2:19 to 2:24)

**Clicks**: SQL Commands:

```sql
declare
    l_id estimates.estimate_id%type;
begin
    select estimate_id into l_id
      from estimates where file_name = 'E01.jpg' and claim_id is null;
    check_estimate( l_id );
    dbms_output.put_line( create_claim( l_id ) );
    commit;
end;
```

Then:

```sql
select file_name, review_status, json_serialize( check_results pretty ) as checks
  from estimates where file_name = 'E01.jpg';
```

**Say**: "Same code, no screen. The page will call exactly this."

**Expect**: output `CLM-26-0011`. Then AUTO_OK with `{"required_fields":true, "items_add_up":true, "active_motor_policy":true, "model_confident":true}` (rehearsal).

**Fallback**

- "exact fetch returns more than requested number of rows": E01 was uploaded twice. Run the data reset, upload E01 on the page, repeat this step.

### Step 11. Let the page check and claim (4 min, 2:24 to 2:28)

**Clicks**: Page 20 > Processing > **Read, check and claim** > PL/SQL Code editor. Select all and paste:

```sql
declare
    l_status estimates.review_status%type;
    l_claim  claims.claim_no%type;
begin
    extract_estimate( :P20_ESTIMATE_ID );
    check_estimate( :P20_ESTIMATE_ID );
    select review_status into l_status
      from estimates where estimate_id = :P20_ESTIMATE_ID;
    -- WHY only AUTO_OK here: NEEDS_REVIEW goes to a person (next process).
    if l_status = 'AUTO_OK' then
        l_claim := create_claim( :P20_ESTIMATE_ID );
    end if;
end;
```

Click the **Validate** icon (tick in a circle): "Validation successful". OK. **Save**.

**Say**: "Read, check, and only then claim. In that order, every time."

**Fallback**: import **stage-5**.

### Step 12. Create the Task Definition "Estimate Review" (12 min, 2:28 to 2:40)

Create it before "Send to review": a Human Task - Create process needs a Task Definition to exist (docs).

**Clicks**

1. App home > **Shared Components** > Workflows and Automations > **Task Definitions** > **Create**.
2. The Create Task Definition dialog: Name `Estimate Review`. Type **Approval Task**. Subject `Review estimate &FILE_NAME. from &GARAGE_NAME.` Priority 3-Medium. **Potential Owner** and **Business Admin**: your APEX user name (as shown top right of the app, in capitals). **Create**.
3. On the edit page:
    - **Initiator Can Complete**: On. Why: on stage you upload and you approve. In production turn it off.
    - Actions Source: **Table**. Table Name `ESTIMATES`. Actions Table Primary Key Column `ESTIMATE_ID`.
    - **Apply Changes**.
4. Open Estimate Review again. Click **Create Task Details Page**. A box asks to use the next free page number: **OK**. (It became page 12.)
5. Open Estimate Review again. Actions > **Add Action**:
    - Name `Approved`. Type Execute Code. On Event **Complete**. Outcome **Approved**. Code:

      ```sql
      declare
          l_claim claims.claim_no%type;
      begin
          update estimates
             set review_status = 'APPROVED', reviewer = v('APP_USER')
           where estimate_id = :ESTIMATE_ID;
          -- WHY after the update: create_claim accepts only AUTO_OK or APPROVED.
          l_claim := create_claim( :ESTIMATE_ID );
      end;
      ```

    - **Create**.
6. Add Action again: Name `Rejected`. On Event Complete. Outcome **Rejected**. Code:

   ```sql
   update estimates
      set review_status = 'REJECTED', reviewer = v('APP_USER')
    where estimate_id = :ESTIMATE_ID;
   ```

   **Create**.

**Say**

- "A Task Definition is an approval built into APEX: who may approve, what they see, and what happens on Approve or Reject."
- "`:ESTIMATE_ID` is a column of the Actions Source table, used as a bind variable."

**Expect**: Actions grid "On Event: Complete": Approved (seq 10), Rejected (seq 20). Static ID `estimate-review` (locked). Participants: Potential Owner and Business Administrator (rehearsal).

**Fallback**: import **stage-6**, then skip to step 14 (demo).

**Source**: rehearsal; docs, "Creating a Task Definition".

### Step 13. Add "Send to review" (5 min, 2:40 to 2:45)

**Clicks**

1. Page 20 (the **Edit Page 20** button at the top right of any builder page) > Processing > right-click **Processing** > **Create Process**.
2. Name `Send to review`. Type **Human Task - Create**.
3. Human Task > Definition **Estimate Review**. **Details Primary Key Item** `P20_ESTIMATE_ID`.
4. Server-side Condition: When Button Pressed `UPLOAD`. Type **Rows returned**. SQL Query:

   ```sql
   select 1 from estimates
    where estimate_id = :P20_ESTIMATE_ID
      and review_status = 'NEEDS_REVIEW'
   ```

5. Check the order: Save estimate, Read check and claim, Send to review. **Save**.

**Say**: "If any check failed, a person gets a task. If not, nothing happens: the claim already exists."

**Expect**: three processes in that order (rehearsal).

**Source**: rehearsal; docs, "Creating Tasks from Task Definitions".

### Step 14. Inbox, then demo E02 and E03 (12 min, 2:45 to 2:57)

**Clicks**

1. App home > **Create Page** > Component tab > scroll down > **Unified Task List** > Next. Page Number `30`. Name `My Reviews`. Report Context **My Tasks** (default). **Create Page**.
2. App tab: reload, open Upload Estimate. Upload `E02.jpg`, click Upload and read **once**, wait.
3. Upload `E03.jpg`. Upload and read once, wait.
4. Open **My Reviews**. Click the task title to see the Task Details drawer. Click **Approve** (bottom right of the drawer, or the Approve button in the list).
5. Open **Claims**, then **Customer 360** > Kasun Ranasinghe.

**Say**

- E03 is the story: "The model was 0.93 sure. The handwritten total says 145,000. The lines add up to 118,500. The model copied the paper correctly, because we told it to. One SQL `SUM` sent it to a person."
- "The model's score was between 0.93 and 0.97 on every image, including two that must never become claims. Only SQL against our own tables can know that a policy has lapsed."
- "The claim takes the written total, 145,000, because the reviewer approved the paper as it is."

**Expect** (rehearsal)

- E02: Galle Motor Engineers, .97, AUTO_OK, all checks true, **CLM-26-0012**.
- E03: HILL CAPITAL AUTO CARE, .93, NEEDS_REVIEW, `"items_add_up":false`, no claim.
- My Reviews: one task "Review estimate E03.jpg from HILL CAPITAL AUTO CARE", Assigned. Approve: "Task approved"; the list becomes empty.
- Claims: CLM-26-0011 (LSM-20007, WP CAB-4521, 139,200, E01.jpg), CLM-26-0012 (LSM-20015, SP KX-7788, 215,500, E02.jpg), CLM-26-0013 (LSM-20041, CP PH-3310, 145,000, E03.jpg). All OPEN.
- Estimates report: E03 APPROVED, reviewer recorded.
- Customer 360, Kasun Ranasinghe: Claims shows CLM-26-0011.

**Fallback**

- Clicked Upload and read twice: if the second click hits an empty form, Value Required stops it ("Estimate image must have some value."). Nothing is saved twice (rehearsal).
- Wrong claim number: run the data reset and redo E01 (upload, then step 10), E02, E03.
- No task appears: check Send to review (When Button Pressed UPLOAD, Rows returned query). Do not create tasks from SQL: task APIs fail in SQL Workshop (env S4). Import stage-6, delete the E03 row (`delete from estimates where file_name = 'E03.jpg' and claim_id is null; commit;`), upload E03 again.

**Source**: rehearsal; docs, "Managing Unified Task Lists".

### Step 15. Wrap up Case 1 (8 min, 2:57 to 3:05)

**Clicks**: Estimates report. Show the three rows with status, score and claim.

**Say**: the three anchors.

1. "The AI reads. SQL decides."
2. "Trust the checks, not the model's opinion of itself."
3. "Only checked data becomes a claim."

Then the production slide: image checks before the AI, separation of duties (Initiator Can Complete off), a sequence for claim numbers, the provider's data terms (the image leaves the database).

**Fallback**: the results table from `03-week2/week2-extraction-results.md` on a slide.

---

## Step 16. Break-the-AI challenge (in Q&A, about 10 min)

The room changes the data spec. We render a new estimate image, upload it and watch the checks react. Run it only after E01, E02 and E03. Any claim it makes is CLM-26-0014 or later, which Week 3 does not use.

**Rule**: add a new estimate **E13**. Never edit E01 to E12: the renderer overwrites their committed images and truth files.

**Clicks (presenter laptop, PowerShell)**

1. Open `99-presenter/data-generators/spec.py`. Copy the E02 dict at the end of `ESTIMATES`. Change `id="E02"` to `id="E13"`. Remove `claim="CLM-26-0012"`.
2. The room chooses **one** change that a check can see:

   | Change in the E13 dict                           | Check that reacts                                  | Expected status    |
   |--------------------------------------------------|----------------------------------------------------|--------------------|
   | `reg="WP CAD-1187"`                              | active_motor_policy (policy LAPSED, like E08)      | NEEDS_REVIEW       |
   | `reg="WP KM-5521"`                               | active_motor_policy (not insured, like E09)        | NEEDS_REVIEW       |
   | `kind="handwritten_total", written_total=150000` | items_add_up                                       | NEEDS_REVIEW       |
   | a line price, for example `("Labour", 1, 99000)` | none: a clean estimate prints the sum of its lines | AUTO_OK, new claim |

   The last row is a good trap: "Changing a price is not fraud the checks can see. The paper still adds up."
3. Render only E13 (PowerShell; the Bash sandbox blocks Edge):

   ```powershell
   python 99-presenter/data-generators/render_estimates.py --edge "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --hand-font "<path to Caveat .ttf>" E13
   ```

4. App: Upload Estimate > `03-week2/estimates/E13.jpg` > Upload and read.
5. After the session: `git checkout 99-presenter/data-generators/spec.py`; delete `03-week2/estimates/E13.jpg` and `03-week2/estimates/truth/E13.json`.

**Fallback**: upload E08 (lapsed) or E09 (not insured). They show the same reactions (results).

UNVERIFIED: the E13 render on the presenter laptop. See "Still needs a rehearsal".

---

## Still needs a rehearsal

1. **Break-the-AI render** (step 16) with the real Caveat font path. Time it.
2. **Import round trip**: import one stage with Auto Assign New Application ID and run it. Stage-6 carries the `claude` credential definition and asks for the key on install (`00-start-here/checkpoints.md`).
3. **AI failure mid-submit**: confirm the estimate row rolls back (FAQ says UNVERIFIED).
4. **Clock run** (1 Dec): the 30 Nov run was built by an assistant driving the browser, not at presenter speed. Time every block. Steps 3 (wizard waits) and 12 to 14 are the tightest.
5. **Pre-flight on the day** (rename, close tasks, drop schema).
