# Week 3 build guide: Case 2, the intelligent call centre

Presenter script for Wednesday 16 December 2026. Use it in rehearsal and on the day.

> **The AI drafts. SQL rules decide who sends it.**

**Built and tested on 11 December 2026** (APEX 26.2.2, free workspace). Every SQL script ran live and gave the result shown. The pages and the AI Agent were built in the builder and saved, but **not run**: running the app needs a sign-in on its login page. Those steps say `NOT RUN YET` and are on the rehearsal list at the end. The screenshots are in `99-presenter/build-reference/shots-week3/`.

How to read each step:

- **Clicks**: the path in APEX 26.2. Click only. **Never type a URL in the builder tab.** It ends the builder session (`00-start-here/environment.md`).
- **Set**: a table with three columns. **Where** is the section or page you are on. **Property** is the label on the screen. **Value** is what you type or pick. Code goes in its own block under the table.
- **Say**: the teaching point.
- **Expect**: what the screen shows when the step works.
- **Fallback**: what to do when it does not.
- **Shot**: the screenshot file in `shots-week3/`.

Times are minutes from the start (0:00). They follow `00-start-here/plan.html`.

| Block                        | Minutes | Clock        | Steps    |
|------------------------------|---------|--------------|----------|
| Recap of Week 2              | 10      | 0:00 to 0:10 | slides   |
| Triage                       | 15      | 0:10 to 0:25 | 1, 2     |
| Intent                       | 25      | 0:25 to 0:50 | 3, 4     |
| Break                        | 15      | 0:50 to 1:05 |          |
| Tools and AI agent           | 40      | 1:05 to 1:45 | 5, 6, 7  |
| RAG knowledge base           | 45      | 1:45 to 2:30 | 8 to 12  |
| Break                        | 10      | 2:30 to 2:40 |          |
| Reply and end-to-end run     | 20      | 2:40 to 3:00 | 13, 14   |
| Production on their Oracle   | 15      | 3:00 to 3:15 | slides (`week3-production-notes.md`) |
| Q&A and series wrap          | 15      | 3:15 to 3:30 |          |

New pages in the Week 2 app: **40 Calls** (Interactive Report), **41 Call** (form), **42 Ask the Knowledge Base**. Shared component: AI Agent **Call Centre Assistant**.

---

## Pre-flight (the evening before, and again 30 minutes before)

1. **The Week 2 app is there** with claims CLM-26-0011, 0012 and 0013 (callers ask about them):

   ```sql
   select claim_no, status from claims order by claim_no;
   ```

   Expect CLM-26-0001 to CLM-26-0013 at least. The 11 Dec workspace also has 0014 and 0015 from rehearsals. They do no harm. Leave them.
2. **Clear the rehearsal build out of the app.** On 11 Dec, pages 40, 41 and 42 and the AI Agent "Call Centre Assistant" were built in the Week 2 app. The live build creates them again, so they must not exist:
    1. First **export the app** (Export / Import > Export, Format SQL) and save it as `apex/week3/w3-stage-4.sql`. It is the finished Week 3 app, your fallback.
    2. Then delete pages 40, 41 and 42 (Page Designer > Utilities > Delete Page) and the agent (Shared Components > AI Agents > Call Centre Assistant > Delete). Or build live in a fresh import of Week 2 stage-6.
3. **Call results**: step 1 reloads CALLS (`01_load_calls.sql` deletes the CALL-% rows first), so the AI columns start empty. Nothing to reset by hand.
4. **Keep** the Generative AI Service `claude` and the Vector Provider `gemini_embed`. They are workspace settings.
5. **Dates.** The reply prompt uses today's date. On 16 Dec, policy LSM-20007 is past its end date, so CALL-003 goes NEEDS_HUMAN with "Motor policy past its end date". That is expected (`week3-results.md`).
6. **Sign in** to the app once in Chrome (its own login page opens in a new tab).
7. **Check the outage notices** on the workspace home page.
8. **Open these files** ready to copy: `04-week3/sql/01` to `12`, and this guide.

---

## Triage (0:10 to 0:25)

### Step 1. Load the calls and the knowledge base (5 min)

> **A transcript is just a CLOB.**

**Clicks**

1. SQL Workshop > **SQL Scripts** > **Create**. Paste `04-week3/sql/01_load_calls.sql`. Name `w3_01_load_calls`. **Run**, then **Run** again.
2. Same again for `02_load_kb.sql`. Name `w3_02_load_kb`.

**Expect**: 01 says "Statements processed: 32, successful: 32". 02 says "Statements processed: 8, successful: 8". Then `select count(*) from calls;` gives 30, and KB_DOCUMENTS has 6 rows.

**Say**: "The calls came from a phone system as text. For the database they are rows with a CLOB. Everything today is SQL on those rows."

**Shot**: `t01a-load-calls-script.jpg`, `t01b-load-calls-result.jpg`, `t02a-load-kb-result.jpg`.

### Step 2. The AI safety flag (10 min)

> **The AI is a second pair of ears, not the first.**

**Clicks**: SQL Workshop > **SQL Commands**. Paste `03_triage_flag.sql`. **Run**.

**Expect**: "Procedure created."

Test one call:

```sql
begin triage_call( 'CALL-026' ); end;
```

Expect DBMS Output `CALL-026 flag=Y reason=...` (an accident in a car park).

Run all 30 (about 45 seconds):

```sql
begin
  for c in ( select call_id from calls order by call_id ) loop
    triage_call( c.call_id );
  end loop;
end;
```

Compare with the human:

```sql
select call_id, triage_route, ai_complaint_flag
  from calls
 where ai_complaint_flag = 'Y' and triage_route = 'BOT';
```

**Expect**: CALL-026 and CALL-027. The two calls the human sent to the bot by mistake (30/30 correct on 11 Dec).

**Say**: "A person routes the call. The AI listens again and raises a hand. When it is not sure, it says Y: a false alarm costs a callback, a missed complaint costs a customer."

**Fallback**: if the model errors (HTTP 400 about temperature), you pasted an old copy. Our scripts never send `p_temperature`.

---

## Intent (0:25 to 0:50)

### Step 3. Classify the intent (10 min)

> **The model proposes a label. A CHECK constraint decides if it is one.**

**Clicks**: SQL Commands. Paste `04_intent.sql`. **Run**. Expect "Procedure created."

```sql
begin classify_call( 'CALL-029' ); end;
```

Expect `CALL-029 intent=POLICY`. Then run all 30 (about 30 seconds):

```sql
begin
  for c in ( select call_id from calls order by call_id ) loop
    classify_call( c.call_id );
  end loop;
end;
```

```sql
select ai_intent, count(*) from calls group by ai_intent;
```

**Expect**: POLICY 11, CLAIM 11, PRODUCT_BRANCH 6, OTHER 2 (30/30 on 11 Dec).

### Step 4. The Calls pages (15 min)

> **APEX is SQL with a screen.**

**Clicks**: App Builder > the Week 2 app > **Create Page** > **Interactive Report**.

**Set**

| Where                  | Property                   | Value              |
|------------------------|----------------------------|--------------------|
| Create Interactive Report | Page Number              | `40`               |
| Create Interactive Report | Name                     | `Calls`            |
| Create Interactive Report | Include Form Page        | On                 |
| Create Interactive Report | Form Page Number         | `41`               |
| Create Interactive Report | Form Page Name           | `Call`             |
| Data Source            | Table / View Name          | `CALLS`            |
| Navigation             | Use Breadcrumb / Navigation | leave the defaults |
| Primary Key (next screen) | Primary Key Column 1    | `CALL_ID`          |

Click **Create Page**.

**Expect**: page 40 Calls (report) and page 41 Call (form). Run page 40 to see AI_COMPLAINT_FLAG and AI_INTENT filled by steps 2 and 3. `NOT RUN YET`.

**Say**: "Two scripts, thirty rows, and the wizard turns them into a working screen."

**Shot**: `t13a-create-ir-page.jpg`, `t13b-create-ir-table.jpg`, `t13c-create-ir-pk.jpg`.

Optional: in page 40, Actions > Columns, hide TRANSCRIPT and AI_REPLY. They are long.

---

## Tools and AI agent (1:05 to 1:45)

### Step 5. Two tools as PL/SQL functions (10 min)

> **The AI never touches a table. It calls a function we wrote.**

**Clicks**: SQL Scripts > Create. Paste `05_tools.sql`. **Run**, **Run**.

**Expect**: "Statements processed: 2, successful: 2". The file holds two functions, and SQL Commands runs only the first statement it is given.

Test:

```sql
select get_policy_status( '199012345678' ) from dual;
select get_claim_status( 'WP CAB-4521' ) from dual;
```

**Expect**: two policies for the NIC; CLM-26-0011 for the vehicle (the claim made live in Week 2).

### Step 6. The same tools as REST (10 min)

> **The API and the tool are the same code.**

**Clicks**: SQL Commands. Paste `06_ords.sql`. **Run**. Expect "Statement processed."

Find your alias (never commit it):

```sql
select pattern from user_ords_schemas;
```

Open a **new browser tab** (never the builder tab) on:

```text
https://oracleapex.com/ords/<alias>/callcentre/policies/LSL-10021
```

**Expect**: the same JSON as `select get_policy_status( 'LSL-10021' ) from dual;`.

**Say**: "A mobile app, a partner portal or another AI platform calls this URL. Change the function and both the AI and the API change."

**Shot**: `t06a-ords-policy-json.jpg`.

### Step 7. The AI Agent "Call Centre Assistant" (20 min)

> **An agent is a system prompt plus tools you approve.**

**Clicks**: App Builder > the app > **Shared Components** > Generative AI > **AI Agents** > **Create**.

**Set**

| Where           | Property         | Value                          |
|-----------------|------------------|--------------------------------|
| Identification  | Name             | `Call Centre Assistant`        |
| Generative AI   | Service          | Application Default (`claude`) |
| Response Format | Type             | Text                           |
| Advanced        | Reasoning Effort | Default                        |
| Advanced        | Temperature      | leave empty (our model rejects it) |
| Advanced        | Static ID        | `call_centre_assistant` (APEX pre-fills `call-centre-assistant`; clear the field first, then type) |

System Prompt:

```text
You help Lanka Shield Assurance call centre staff answer callers.
Use the tools for every fact: get_policy_status for a caller's policy, get_claim_status for a caller's claims, search_kb for products, branches, opening hours, payments and claim or policy rules.
Never guess a date, amount, status or rule. If the tools cannot answer, say exactly "I don't know".
After each fact from search_kb, name its source in brackets as (document title, clause n.n).
Plain text only, no Markdown. Keep answers short.
```

Welcome Message:

```text
Hello. Ask me about a policy (number, NIC or vehicle), a claim, or our products and branches.
```

Click **Create**. Then open the **Tools** tab > **Add Tool**, once per tool.

**Tool 1: get_policy_status**

| Where          | Property         | Value                                     |
|----------------|------------------|-------------------------------------------|
| Identification | Name             | `get_policy_status`                       |
| Identification | Type             | Retrieve Data                             |
| Identification | Execution Point  | On Demand                                 |
| Identification | Description      | `Returns the caller's policies as JSON: status, product, sum assured, yearly premium, next premium due date, renewal_overdue, vehicles. found is false if no match.` |
| Parameters     | Add Parameter: Parameter Name | `REF`                        |
| Parameters     | Description      | `A policy number (LSL-10021), an NIC (671234567V) or a vehicle number (WP CAB-4521)` |
| Parameters     | Data Type        | VARCHAR2                                  |
| Parameters     | Required         | Yes                                       |
| Settings       | Data Description | `JSON from the get_policy_status function in the database.` |
| Settings       | Type             | Function Body                             |
| Settings       | Language         | PL/SQL                                    |

Function Body:

```plsql
return get_policy_status( :REF );
```

**Tool 2: get_claim_status**: the same, with:

| Where          | Property         | Value                                     |
|----------------|------------------|-------------------------------------------|
| Identification | Name             | `get_claim_status`                        |
| Identification | Description      | `Returns the caller's claims as JSON, newest first: status, amount, incident date, garage, estimate review. found is false if no match.` |
| Parameters     | Parameter Name   | `REF`                                     |
| Parameters     | Description      | `A claim number (CLM-26-0004), a vehicle number (WP CAB-4521) or a policy number` |
| Settings       | Data Description | `JSON from the get_claim_status function in the database.` |

```plsql
return get_claim_status( :REF );
```

**Tool 3: search_kb** is added in step 12, after the search exists.

**Expect**: the Tools tab lists the tools under **On Demand**, Type Retrieve Data, Execution Location Server-side.

**Say**: "The model sees a name, a description and one parameter. It decides when to call. APEX runs our function and hands back the JSON. The model never sees a table."

How the grid works: click **Add Parameter**, then double-click a cell to type in it. Press Tab to move to the next cell.

**Shot**: `t16a-shared-ai-agents.jpg`, `t16b-agent-prompt.jpg`, `t16c-agent-advanced.jpg`, `t16d-tool-policy-params.jpg`, `t16e-tool-policy-function.jpg`.

Sources: AI Agents and tools, tested in the 26.2.2 builder on 11 Dec 2026. UNVERIFIED: the AI Agents pages are not described in the APEX 26.2 App Builder User's Guide pages we checked; the field names above are as the builder shows them.

---

## RAG knowledge base (1:45 to 2:30)

The full story with the measured numbers is in `04-week3/week3-embeddings-setup.md`.

### Step 8. Chunk (5 min)

> **Cut the document before you search it.**

**Clicks**: SQL Scripts > Create. Paste `07_chunk_kb.sql`. **Run**, **Run**.

**Expect**: "Statements processed: 3, successful: 3". Then 6 documents, 44 chunks.

**Shot**: `t07a-chunk-result.jpg`.

### Step 9. Embed (5 min)

> **An embedding is a column. Meaning becomes numbers you can sort by.**

**Clicks**: SQL Commands. Paste `08_embed_kb.sql`. **Run**.

**Expect**: "Embedded 44 chunks." in about 10 seconds. Ignore "1 row(s) updated."

**Fallback**: if it stops halfway, run it again. It only picks empty rows.

**Shot**: `t08a-embed-result.jpg`.

### Step 10. Search by meaning in plain SQL (10 min)

> **Similarity search is ORDER BY distance.**

**Clicks**: SQL Commands. Paste `09_search_kb.sql`. **Run**.

**Expect**: 4 rows in under a second. Top row: "Branches and opening hours", clauses 1.1 and 1.2, distance about 0.17.

**Say**: "Change the question to 'Do you sell travel insurance?'. The best distance jumps to 0.45. Nothing in our documents is close. Remember that number."

**Shot**: `t09a-search-result.jpg`.

### Step 11. The search function and the answer (10 min)

> **If nothing is close enough, say so. Do not let the AI fill the gap.**

**Clicks**: SQL Commands. Paste `10_search_kb_function.sql`. **Run**. Then `11_answer_from_kb.sql`. **Run**. Each says "Function created."

```sql
select answer_from_kb( 'Is the Kandy branch open on Saturday? Can I pay in cash there?' ) from dual;
select answer_from_kb( 'Do you sell travel insurance?' ) from dual;
```

**Expect**: the first answer says yes, Saturday 9.00 a.m. to 1.00 p.m., and cites Branches clauses 1.2 and 1.4 (about 1.5 seconds). The second says "I don't know." with no AI call at all.

**Say**: "Retrieve the right rows first, then let the AI write the answer from them. No rows, no answer."

**Shot**: `t11a-answer-kandy.jpg`.

### Step 12. Page 42 and the assistant chat (15 min)

**Clicks**: Create Page > **Blank Page**.

| Where       | Property    | Value                      |
|-------------|-------------|----------------------------|
| Create Page | Page Number | `42`                       |
| Create Page | Name        | `Ask the Knowledge Base`   |
| Create Page | Page Mode   | Normal                     |

In Page Designer, build these (right-click in the Rendering tree to create each):

| Where (Rendering tree)    | Property                 | Value                         |
|---------------------------|--------------------------|-------------------------------|
| Body > new region         | Title                    | `Question`                    |
| Body > new region         | Type                     | Static Content                |
| Question > new page item  | Name                     | `P42_QUESTION`                |
| P42_QUESTION              | Type                     | Text Field                    |
| P42_QUESTION              | Label                    | `Your question`               |
| Question > new button     | Button Name              | `ASK`                         |
| ASK                       | Hot                      | On                            |
| ASK                       | Action                   | Submit Page                   |
| Question > new page item  | Name                     | `P42_ANSWER`                  |
| P42_ANSWER                | Type                     | Display Only                  |
| P42_ANSWER                | Label                    | `Answer`                      |

Processing tab > right-click Processes > Create Process:

| Where              | Property              | Value                          |
|--------------------|-----------------------|--------------------------------|
| Process            | Name                  | `Answer from the documents`    |
| Process            | Type                  | Execute Code                   |
| Server-side Condition | When Button Pressed | `ASK`                          |

PL/SQL Code:

```plsql
:P42_ANSWER := answer_from_kb( :P42_QUESTION );
```

Now add the third agent tool. Shared Components > AI Agents > Call Centre Assistant > Tools > **Add Tool**:

| Where          | Property         | Value                                       |
|----------------|------------------|---------------------------------------------|
| Identification | Name             | `search_kb`                                 |
| Identification | Type             | Retrieve Data                               |
| Identification | Execution Point  | On Demand                                   |
| Identification | Description      | `Searches the Lanka Shield documents (products, branches and opening hours, claim process, FAQ). Returns the closest clauses as JSON. found is false if no clause is close enough.` |
| Parameters     | Parameter Name   | `QUESTION`                                  |
| Parameters     | Description      | `One question in plain words, for example: Is the Kandy branch open on Saturday?` |
| Settings       | Data Description | `JSON from the search_kb function: the closest clauses of the knowledge base.` |
| Settings       | Type / Language  | Function Body / PL/SQL                      |

```plsql
return search_kb( :QUESTION );
```

Back on page 42, add the chat button and its dynamic action:

| Where (Rendering tree)          | Property     | Value                        |
|---------------------------------|--------------|------------------------------|
| Question > new button           | Button Name  | `CHAT`                       |
| CHAT                            | Label        | `Chat with the assistant`    |
| CHAT                            | Action       | Defined by Dynamic Action    |
| CHAT > Create Dynamic Action    | Name         | `Open the assistant`         |
| Dynamic Action                  | Event        | Click (Button CHAT)          |
| True action                     | Action       | Show AI Assistant            |
| True action > Generative AI     | Agent        | Call Centre Assistant        |
| True action > Appearance        | Display As   | Dialog                       |

**Save**. Run page 42. Ask "Is the Kandy branch open on Saturday?" with **Ask**, then open **Chat with the assistant** and ask "What is the status of the claim for WP CAB-4521?". `NOT RUN YET`.

**Expect** (to confirm in rehearsal): Ask shows the cited answer. The chat calls get_claim_status and answers about CLM-26-0011.

**Shot**: `t15a-create-blank-page.jpg`, `t15b-ask-process.jpg`, `t16f-tool-kb-params.jpg`, `t16g-agent-three-tools.jpg`, `t17a-show-ai-assistant.jpg`.

---

## Reply and end-to-end run (2:40 to 3:00)

### Step 13. The reply with SQL rules (10 min)

> **The AI drafts. SQL rules decide who sends it.**

**Clicks**: SQL Scripts > Create. Paste `12_reply.sql`. **Run**, **Run**.

**Expect**: "Statements processed: 2, successful: 2".

```sql
begin call_reply.reply_call( 'CALL-013' ); end;
```

**Expect** (3 to 10 seconds): the tools it called, for example `get_claim_status(CP PH-3310)=true`, a reply about CLM-26-0013, and the status. On 11 Dec it went NEEDS_HUMAN: the garage says the total does not match, and the model said "I don't know" about it. That is the rule working.

The seven rules, in order (NEEDS_HUMAN when any is true):

| # | Rule                                         | Reason saved                                               |
|---|----------------------------------------------|------------------------------------------------------------|
| 1 | AI complaint flag is Y                       | Accident or complaint: a specialist calls back.            |
| 2 | Intent is OTHER                              | Not an insurance question: a person replies.               |
| 3 | A motor policy is past its end date          | Motor policy past its end date: a person calls about renewal. |
| 4 | A policy or claim lookup found nothing       | A policy or claim lookup found nothing.                    |
| 5 | POLICY or CLAIM, but no lookup was called    | (the reply is not grounded)                                |
| 6 | The reply says "I don't know"                | (a question is still open)                                 |
| 7 | The reply is empty                           | (the AI call failed)                                       |

Otherwise AUTO_SENT, "All checks passed."

Run the rest in batches of 10 (SQL Commands has a time limit):

```sql
begin
  for c in ( select call_id from calls
              where call_id between 'CALL-001' and 'CALL-010'
              order by call_id ) loop
    call_reply.reply_call( c.call_id );
  end loop;
end;
```

Then `'CALL-011'` to `'CALL-020'`, then `'CALL-021'` to `'CALL-030'`.

**Expect**: about 13 AUTO_SENT and 17 NEEDS_HUMAN. Not exactly: the same calls get different wording on each run, so a few calls flip (`week3-results.md`). Zero wrong facts in the AUTO_SENT replies on 11 Dec.

**Say**: "Look at what decided. Not the model's opinion of itself. Counters in PL/SQL: which tools ran, what they found."

**Shot**: `t12a-reply-results.jpg`.

### Step 14. One button on page 41 (10 min)

**Clicks**: Page Designer, page 41 Call.

| Where (Rendering tree)   | Property              | Value                    |
|--------------------------|-----------------------|--------------------------|
| Call region > new button | Button Name           | `RUN_AI`                 |
| RUN_AI                   | Label                 | `Run AI on this call`    |
| RUN_AI                   | Hot                   | On                       |
| RUN_AI                   | Slot                  | Region Body              |
| RUN_AI                   | Action                | Submit Page              |

Processing tab > Create Process, after "Process form Call":

| Where                 | Property            | Value                  |
|-----------------------|---------------------|------------------------|
| Process               | Name                | `Run AI on this call`  |
| Process               | Type                | Execute Code           |
| Process               | Sequence            | `20`                   |
| Server-side Condition | When Button Pressed | `RUN_AI`               |

PL/SQL Code:

```plsql
triage_call( :P41_CALL_ID );
classify_call( :P41_CALL_ID );
call_reply.reply_call( :P41_CALL_ID );
```

**Save**. Run page 40, open CALL-011, click **Run AI on this call**. The report shows the new flag, intent, status and reply. `NOT RUN YET`.

Rehearsal risk: the form's own process (sequence 10) also runs when RUN_AI submits. It saves the form values first; the AI process runs after it and writes the AI columns. Check in rehearsal that the AI values stay.

**Shot**: `t14a-run-ai-button.jpg`, `t14b-run-ai-process.jpg`.

**Say** (close of the build): "Transcript in. Flag, intent, tools, clauses, reply, and a rule that decides who sends it. All in the database, all in SQL you can read."

---

## Stage exports

Same method as Week 2 (`00-start-here/checkpoints.md`), into `apex/week3/` on the presenter laptop, **not in git**.

| Stage     | After step | Holds                                           |
|-----------|------------|-------------------------------------------------|
| w3-stage-1 | 4         | Week 2 app + pages 40 and 41                     |
| w3-stage-2 | 7         | + AI Agent with two tools                        |
| w3-stage-3 | 12        | + page 42, the search_kb tool, the chat button   |
| w3-stage-4 | 14        | + RUN_AI on page 41 (the finished app)           |

The SQL objects are not in an app export. If a script fails on stage, run it again from the file; every script is re-runnable.

Not done yet: the Week 3 stages are not exported (an export is a file download, which needs the presenter).

---

## Still needs a rehearsal

- Run pages 40, 41 and 42 in the app (needs the app sign-in).
- The chat dialog: does the agent call the tools, and how long does it take?
- RUN_AI on page 41: do the AI columns stay after the form process?
- Export the four stages, and one import round trip.
- Time the batch loop on the day: 13 to 70 seconds per 10 calls on 11 Dec.
- The pre-flight app clean-up: export, delete pages 40 to 42 and the agent, then build step 4 again.
