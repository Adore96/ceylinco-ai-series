# Environment

Environment (verified 17 Nov 2026 on the free workspace at oracleapex.com)

- APEX 26.2.1, Oracle AI Database 26ai (23.26.2)
- VECTOR type and VECTOR_DISTANCE work in SQL Workshop
- DBMS_VECTOR and DBMS_VECTOR_CHAIN are available
- NOT available: DBMS_CLOUD, DBMS_CLOUD_AI (no Select AI); no privilege to load ONNX models
- Generative AI Service "claude" (Anthropic Claude) is configured and used by App Builder
- Verified: select apex_ai.generate(p_prompt => '...', p_service_static_id => 'claude') from dual
  returns a classification in ~1.3s
- Present in Shared Components: AI Attributes, AI Agents, AI Services, Task Definitions, Workflows
- Create App Using Generative AI is available
- Vector Provider types: Database ONNX Model, Generative AI Service, Custom PL/SQL
- Vector Provider "gemini_embed" (Google Gemini, gemini-embedding-001, 3072 dimensions) is configured (S6, 21 Nov)
- No direct database connection from outside (no SQLcl); all SQL runs in SQL Workshop
- Natural-language Interactive Report and a full AI Agent run both work (S7, 21 Nov)

## Spike tests (19 Nov)

Results recorded here as S1 to S7 are run.

### S1: Image attachment through APEX_AI ("claude"): PASS (20 Nov)

- `99-presenter/spikes-sql/S1.sql` in SQL Commands: image 779 bytes; answer "Garage: Spike Test Motors, Total: LKR 12,500.00"; 1.4 s.
- Decision: Week 2 extraction uses `APEX_AI.GENERATE` with `p_attachments`. The `APEX_WEB_SERVICE` fallback is not needed.

### S2: JSON schema output from "claude": FAIL, fallback chosen (20 Nov)

- `p_response_json_schema` raised ORA-20959 "The incoming JSON Object does not match the specified JSON Schema" on every run, even with a one-field schema (`intent` enum only). APEX validates the reply against the schema (Oracle AI Database 26ai), and the reply did not match.
- The same call with no schema and the prompt "Reply with only a JSON object like {"intent":"POLICY"}" returned exactly `{"intent":"POLICY"}`.
- Decision: use the planned fallback everywhere (Week 1 classify, Week 2 extraction, Week 3 intent): ask for JSON in the prompt, check it with `IS JSON` and `JSON_VALUE`, retry once.
- UNVERIFIED: why schema mode fails with the Anthropic provider (APEX may not pass the schema to Anthropic). Re-test if APEX is patched.

### S3: PL/SQL tool through APEX_AI.GENERATE: PASS (20 Nov)

- DBMS Output showed `TOOL CALLED with policy_no = LSL-10034`, then "Policy LSL-10034 is **lapsed**. It lapsed on 15 August 2026." (1.4 s). No `apex_session` call was needed in SQL Workshop.
- Decision: Week 3 tools can be tested from SQL with inline `p_tools`. The AI Agents shared component stays the on-stage UI path.
- Note: the reply used Markdown bold. Week 3 prompts should ask for plain text.

### S5: ORDS GET endpoint via ORDS.DEFINE_SERVICE: PASS (20 Nov)

- The schema was already REST-enabled (`USER_ORDS_SCHEMAS` returned one row, status ENABLED), so STEP 1B was not needed.
- `ORDS.DEFINE_SERVICE` with `source_type_collection_item` worked from SQL Commands. In a browser, `https://oracleapex.com/ords/<alias>/spike/policies/LSM-20015` returned one JSON object (policy_no, holder_name, policy_type, status, premium_lkr, next_due_date, links).
- Dates come back as ISO timestamps in UTC (`2026-12-20T00:00:00Z`).
- The endpoint has no authentication. That is fine for synthetic show-only data; the Week 3 production block must mention ORDS privileges/OAuth.

### S4: Task Definition approval: PASS (20 Nov)

- A "Human Task - Create" page process plus a Unified Task List page created a Spike Review task (state Assigned); Approve set it to COMPLETED / APPROVED (checked in `APEX_TASKS`).
- Decision: Week 2 Case 1 review uses a Task Definition (approval). The status-column fallback is not needed.
- APEX 26.2 fills in a locked kebab-case Static ID from the name (`spike-review`).
- The create wizard can finish with no participants: add Potential Owner and Business Administrator explicitly.
- Task APIs do not work from SQL Workshop: `APEX_HUMAN_TASK.CREATE_TASK` raises ORA-20987 "Task definition not found".
- Never call `apex_session.create_session` / `delete_session` in SQL Workshop: it replaces the builder session and signs you out. Test anything that needs an app session from an app page.

### S6: Gemini Vector Provider embeds a sentence: PASS (21 Nov)

- Click path in 26.2: App Builder > Workspace Utilities > Vector Providers > Create. Provider Type **Generative AI Service**, AI Provider **Google Gemini**.
- The 26.2 form fills in Base URL `https://generativelanguage.googleapis.com/v1` and AI Model `gemini-embedding-001` by default. The AI Model field is under **Advanced**.
- Credential "Create New" with the API key creates the Web Credential inline. Test Connection passed.
- `99-presenter/spikes-sql/S6.sql` in SQL Commands: one row, DIMENSIONS 3072, first values `[2.45889695E-003,2.05405001E-002,...`; 0.72 s.
- Decision: Week 3 RAG embeds live through `APEX_AI.GET_VECTOR_EMBEDDINGS` with `gemini_embed`. The "embeddings computed outside" fallback is not needed. Model `gemini-embedding-001`, 3072 dimensions; the schema keeps `VECTOR(*, FLOAT32)`.

### S7a: Natural-language Interactive Report: PASS (21 Nov)

- Region Attributes > Generative AI: Natural Language Support on, Default Search Mode **Search with AI**, Report Context set. The app's AI Attributes use the `claude` service.
- The search bar placeholder is "Search or ask a question...". The question "Show only ACTIVE MOTOR policies and highlight rows where premium is more than 60000" added three report settings: filters `Status = 'ACTIVE'` and `Policy Type = 'MOTOR'`, and a highlight `Premium Lkr > 60000`. The report
  showed LSM-20007 (highlighted) and LSM-20015 only. Answer in a few seconds.
- The AI result is ordinary report settings: the room can see each filter as a chip and remove it. This is a good Week 1 point: the AI writes the filter, the database runs it.
- Decision: show it live in Week 1 (Block 4, c2-ai slide).

### S7b: AI Agent with a Retrieve Data tool: PASS (21 Nov)

- Shared Components > Generative AI > AI Agents (the list page title is "Generative AI Agents"): `Spike Agent`, service Claude, 1 tool (`get_policies`, Retrieve Data, SQL query on `SPIKE_POLICIES`), Response Format Text.
- Button `Ask agent` with a Dynamic Action **Show AI Assistant** opens a chat dialog titled "Assistant".
- Question 1, "Which ACTIVE motor policies have a premium due before 31 January 2027?": answer was only LSM-20015, Nuwan Bandara, due 20 December 2026. It also explained why LSM-20007 (due 10 March 2027) and LSM-20022 (cancelled) were left out.
- Question 2, about LSL-10034: answer "life policy held by Chamari Fernando, LAPSED, LKR 12,000, no next due date". That row was hidden by the report filter at the time, so the answer came from the tool, not from the page.
- Running the app from Page Designer opens a new tab with the app's own login page. Sign in there before the demo.
- Decision: Week 3 uses the AI Agents shared component with Show AI Assistant as the on-stage path. Week 1 can show it live (Block 4, c6-ai slide).

## Lessons from building the demos

- Week 2 Create App wizard (22 Nov): App Builder > Create shows a quick Name box first; "Use Create App Wizard" opens the full wizard. Add Page > Interactive Report > Table ESTIMATES > Include Form gives a report (page 2) and a modal form (page 3).
- The generated form's File Upload item (P3_IMAGE) does not fill MIME_TYPE or FILE_NAME on insert, so the NOT NULL columns raise ORA-01400. Setting "MIME Type Column" and "Filename Column" on the item did not help on insert. For the test we filled P3_FILE_NAME and P3_MIME_TYPE before submit
  (P3_MIME_TYPE: Value Protected off). For the live build, use the documented pattern instead: File Upload storage "Table APEX_APPLICATION_TEMP_FILES", then a process that does INSERT INTO estimates ... SELECT blob_content, mime_type, filename FROM apex_application_temp_files WHERE name = :P3_IMAGE.
  That pattern was then tested (22 Nov, see next point).
- Upload through APEX_APPLICATION_TEMP_FILES (22 Nov), PASS. Test page (deleted after): Create Page > Component > Blank Page; region; File Upload item P6_FILE; Hidden item P6_ESTIMATE_ID; button UPLOAD; one Execute Code process, When Button Pressed UPLOAD.
    - A new File Upload item that is not part of a form defaults to Storage Type "Table APEX_APPLICATION_TEMP_FILES", Purge File at "End of Session". We set "End of Request" and File Types `image/*`.
    - Version 1, `insert into estimates ( file_name, mime_type, image ) select filename, mime_type, blob_content from apex_application_temp_files where name = :P6_FILE;` saved E01.jpg, image/jpeg, 72,565 bytes. No ORA-01400.
    - Version 2, a `for f in ( select ... ) loop insert ... values ( ... ) returning estimate_id into l_id; end loop; :P6_ESTIMATE_ID := l_id;` block (Validate in the code editor: successful) saved E02.jpg, image/jpeg, 70,389 bytes, and the success message `Estimate &P6_ESTIMATE_ID. saved.` showed
      "Estimate 8 saved."
    - Identity values are not in insert order on this service: the first test row got ID 31, the next one ID 8 (most likely each database instance caches its own block of identity values). Sort by `created_on`, never by ID, to find the latest estimate.
    - Clicking Run in Page Designer a second time, with the app tab already open, showed a "Focus Page" dialog ("Failed to focus application window") and did not reload the app tab. Switch to the app tab by hand.
    - The first Run opened the app's own login page ("Your session has ended", then Sign In). Sign in to the app before the session.
    - Page Designer > Utilities menu (wrench) lists Delete Page, APEXlang View and Export.
- An APEX form sends an explicit NULL for an empty item, which bypasses a plain column DEFAULT (ORA-01400 on created_on). Fixed in `00_schema.sql` with DEFAULT ON NULL.
- Week 2 review flow, end to end (22 Nov), PASS:
    - Task Definition `Estimate Review` (static ID `estimate-review`): Approval Task, Subject `Review estimate &FILE_NAME. from &GARAGE_NAME.` (column substitutions work), Initiator Can Complete on, Actions Source = Table ESTIMATES, primary key ESTIMATE_ID, two participants (Potential Owner,
      Business Administrator = your APEX user), Task Details Page created by the "Create Task Details Page" link (it asks to use the next free page number).
    - Two actions On Event = Complete: Outcome Approved runs `update estimates set review_status = 'APPROVED', reviewer = v('APP_USER') where estimate_id = :ESTIMATE_ID;` then `create_claim( :ESTIMATE_ID )`; Outcome Rejected sets REJECTED. `:ESTIMATE_ID` (a column of the Actions Source table) works
      as a bind variable in the action code.
    - Page 3 processes after the form's own DML: `Read, check and claim` (Execute Code, When Button Pressed CREATE: extract_estimate, check_estimate, create_claim if AUTO_OK) and `Send to review` (Human Task - Create, Definition Estimate Review, Details Primary Key Item P3_ESTIMATE_ID, condition
      Rows returned: the estimate is NEEDS_REVIEW).
    - Inbox: Create Page > Component > Unified Task List, name `My Reviews`. It lists every task in the workspace, so the old S4 "Spike Review" task shows too; run `99-presenter/spikes-sql/S9_cleanup.sql` or approve it before the session.
    - Result: E01 and E02 became CLM-26-0011 and 0012 on upload; E03 created a task "Review estimate E03.jpg from HILL CAPITAL AUTO CARE"; Approve made CLM-26-0013 (LKR 145,000, reviewer recorded). Upload to claim or task: 4.6 s.
- Chrome asks "allow access to local network" when a page on oracleapex.com fetches from 127.0.0.1. Only needed for our automated uploads, not for the session.

- `APEX_AI.GENERATE` in a WITH clause (21 Nov): if the outer query uses the reply column in several places, Oracle merges the view and calls the model once per use. Three rows took 18 s instead of 3.4 s. `/*+ materialize */` did not help; `rownum` in the inner select did. In app code, call the model
  once, store the reply, then check it. See `02-week1/sql/03_classify_calls.sql`.

## Week 2 full rehearsal (30 Nov 2026), PASS

APEX is now **26.2.2**. The whole of `03-week2/week2-build-guide.md` (steps 1 to 15) ran in order on a reset schema. Screenshots: `03-week2/week2-build-reference.pdf`.

- Reset: renamed the old app (name and alias), approved the last open task ("Spike Review", ASSIGNED in `APEX_TASKS`), ran `99_drop_schema.sql` (8 tables dropped), then `00_schema.sql` (16 of 16) and `01_seed_data.sql` (136 of 136).
- SQL Scripts: after Run, a "Run Script" confirm page has a second **Run** button (not "Run Now").
- Create App wizard: the Add Page dialog takes 10 to 20 s to show the page types. Master Detail offers only **Side by Side** and **Stacked**; Detail Table lists only tables with a foreign key to the master (CALLS, POLICIES), up to four. Side by Side made page 8 (Report with a search list) plus forms
  9 (Customer) and 10 (Policy). Create Application took about 40 s.
- The wizard's Interactive Reports show foreign keys as lookups (Claims shows policy number, reg number and estimate file name).
- Customer 360: the Policies region is a Classic Report with condition "Item is NOT NULL P8_CUSTOMER_ID". Duplicate + SQL Query made Vehicles and Claims regions; "Page Items to Submit" was not needed.
- Upload page 20: File Upload Value Required works ("Estimate image must have some value."). A second click while the AI call ran hit the empty form and was stopped by it, so nothing was saved twice.
- E01 (extract only, then check + claim from SQL): .97, total 139200, AUTO_OK, CLM-26-0011. E02 on the page: .97, AUTO_OK, CLM-26-0012. E03: .93, items_add_up false, NEEDS_REVIEW, task created; Approve gave CLM-26-0013 (145,000). Estimate IDs came out 1, 21, 22.
- Create Task Definition dialog now has Potential Owner and Business Admin fields, so both participants exist after Create. On Event **Complete** with Outcome **Approved** / **Rejected** are the values in the 26.2 action form. Create Task Details Page used page 12.
- Human Task - Create settings: Definition, Task ID Item, Details Primary Key Item, Due Date Item, Overrides (Subject, Priority, Initiator Can Complete). The process type list also has "Generate Text With AI".
- Exports: Standard SQL exports name the workspace ID, app ID, schema and developer user. The final export also holds the `claude` credential definition without the secret (`p_prompt_on_install=>true`).
- Not done: E13 render (no Caveat font on this laptop), import round trip, clock timing.

## Week 3 build (11 Dec 2026), SQL PASS, pages built but not run

All twelve scripts in `04-week3/sql/` ran live. Results: `04-week3/week3-results.md`. The pages (40 Calls, 41 Call, 42 Ask the Knowledge Base) and the AI Agent "Call Centre Assistant" were built and saved, but not run: the app needs its own sign-in.

- **No temperature**: the model behind the `claude` service rejects `p_temperature` (HTTP 400 "`temperature` is deprecated for this model"). Leave it out of `APEX_AI.GENERATE` and leave the agent's Temperature field empty. UNVERIFIED: which model the `claude` service uses. The builder footer shows `claude-sonnet-5-5`, but that may be the APEX Assistant's model. Check Workspace Utilities > Generative AI Services > claude.
- **The AI does not repeat itself**: the same 30 calls, run twice, changed status on 10 calls. Never let a test pass on one run. The SQL rules carry the safety.
- **SQL Commands runs only the first statement** of what you paste. Files with two or more statements (a package spec and body, two functions) go into SQL Scripts.
- **SQL Scripts stores an empty line as one space.** Harmless in PL/SQL. Do not rely on blank lines inside string literals.
- **JSON_SERIALIZE is SQL only**: in a PL/SQL expression it raises PLS-00306. Pass the CLOB as it is, or use it inside a SELECT.
- **COUNT does not take a VECTOR** (ORA-22849). Count with `count( case when embedding is not null then 1 end )`.
- **UTL_TO_CHUNKS**: `by words` counts "8.30" and "a.m." as several words and cut clauses in two. `by characters`, `max 400`, `split blankline` keeps every clause whole. `split` says where a cut may happen, `max` says how much goes in one chunk.
- **Embedding 44 chunks** with `gemini_embed` took 9.4 s (one web call per chunk). The search itself takes about 0.3 s.
- **Cosine distances** on our knowledge base: in-scope questions 0.17 to 0.31, off-topic 0.37 to 0.53. The search cut-off is 0.35.
- **ORDS media source** (`ords.source_type_media`): the first column is the MIME type, the second the body. Our functions already return JSON, so the JSON arrives as it is.
- **Tool callbacks in a package** (`callback_procedure => 'call_reply.tool_policy'`) work. Not stated in the docs (UNVERIFIED there).
- **SQL Commands time limit**: a loop over 10 reply calls took 13 to 70 s and finished. Run the 30 calls in batches of 10. The exact limit is UNVERIFIED.
- **AI Agent builder** (Shared Components > Generative AI > AI Agents): the Static ID is pre-filled from the name with hyphens (`call-centre-assistant`). Typing adds to it; clear the field first. Tool parameters are an editable grid: Add Parameter, then double-click a cell.
- **Show AI Assistant** dynamic action: the true action has Agent, Items to Submit, Display As (Dialog), Title, Initial Prompt and Use Response. Picking an Agent hides the System Prompt and Welcome Message fields (the agent holds them).
- Not done: run pages 40 to 42 and the chat; export the Week 3 stages.
