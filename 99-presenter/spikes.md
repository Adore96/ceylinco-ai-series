# Spike tests S1 to S7

Seven short tests on the free APEX 26.2 workspace. Each one answers one question before the build depends on it. Each has a planned fallback, so a FAIL is useful, not a problem.

Results go into `00-start-here/environment.md` once all seven are run.

| #  | Question                                                          | File                                                             | If it fails                                                     |
|----|-------------------------------------------------------------------|------------------------------------------------------------------|-----------------------------------------------------------------|
| S1 | Can `APEX_AI.GENERATE` send an image to "claude"?                 | `99-presenter/spikes-sql/S1.sql`                                 | Call the Anthropic API with `APEX_WEB_SERVICE` + base64 image   |
| S2 | Does "claude" follow a JSON schema every time?                    | `99-presenter/spikes-sql/S2.sql`                                 | JSON asked for in the prompt, checked with `IS JSON`, one retry |
| S3 | Can the model call a PL/SQL tool?                                 | `99-presenter/spikes-sql/S3.sql`                                 | AI Agents shared component only; else route by intent in PL/SQL |
| S4 | Can we create and approve a Task Definition task?                 | clicks below; `99-presenter/spikes-sql/S4.sql` checks the result | Status column + review page                                     |
| S5 | Can we publish a GET endpoint and open it in a browser?           | `99-presenter/spikes-sql/S5.sql`                                 | Slide only                                                      |
| S6 | Can a Gemini Vector Provider embed a sentence?                    | clicks below + `99-presenter/spikes-sql/S6.sql`                  | Embeddings computed outside, loaded as data                     |
| S7 | Do natural-language Interactive Reports and an AI Agent run work? | clicks below + `99-presenter/spikes-sql/S7.sql`                  | Leave them out of live demos                                    |

Every spike object is named `SPIKE_...` and is removed by `99-presenter/spikes-sql/S9_cleanup.sql`.

## Where to paste SQL

- **SQL Commands** (SQL Workshop > SQL Commands): one statement or one PL/SQL block at a time. Output appears under Results; `DBMS_OUTPUT` lines appear there too.
- **SQL Scripts** (SQL Workshop > SQL Scripts > Create): many statements in one run. Used only for S7 STEP 1 and S9.

Files with several steps say "STEP 1", "STEP 2". Paste one step, run it, then the next.

## Time needed

About 60 to 75 minutes in total. S6 needs a Gemini key first (5 minutes).

---

## Setup (do this first, about 10 minutes)

**A. Create the spike table.** SQL Workshop > SQL Scripts > Create. Paste **STEP 1 of `99-presenter/spikes-sql/S7.sql`** only. Run. Expect 8 statements, 0 errors.

**B. Create the spike app.**

1. App Builder > Create.
2. Choose the plain **Create App** wizard (not "Create App Using Generative AI").
3. Name: `Noob Dev Spikes`.
4. Add Page > **Interactive Report** > Table: `SPIKE_POLICIES`. Page name: `Policies`.
5. Create Application.
6. Write down the **App ID** (on the app home page, top left). Do not commit it.

UNVERIFIED: the exact wizard labels in 26.2. If they differ, any wizard path that ends with an Interactive Report page on `SPIKE_POLICIES` is fine.

**C. Point the app at the "claude" service.** App > Shared Components > Generative AI > **AI Attributes**. Generative AI Service: `claude`. Apply Changes. (Docs: "Adding Natural Language Support to Interactive Reports", APEX 26.1 App Builder Guide: the service must be selected in AI Attributes.)

**D. Never open an APEX session from SQL Workshop.** `apex_session.create_session` / `delete_session` there replace your builder session and sign you out. Anything that needs the app's session (tasks, agents) is tested by running an app page.

---

## S1, S2, S3

Run the files in order. Each file's header lists the expected output and the PASS rule. S3 has STEP 1 and STEP 2.

---

## S4: Task Definition (clicks only, then a check query)

**Do not test task APIs from SQL Workshop.** `APEX_HUMAN_TASK.CREATE_TASK` fails there with "Task definition not found", and `apex_session.create_session` / `delete_session` in SQL Workshop sign you out of APEX. The test runs inside the app instead, which is also how Week 2 uses approvals.

**Task Definition:**

1. App `Noob Dev Spikes` > Shared Components > Workflows and Automations > **Task Definitions** > Create.
2. Name: `Spike Review`. Type: **Approval Task**. Subject: `Spike review`. Priority: 3. APEX 26.2 fills in the Static ID from the name as `spike-review` (Advanced section, locked).
3. Create. Then, under **Participants**, click **Add Participant** twice: one row with Participant Type **Potential Owner**, one with **Business Administrator**. Both: Identity Type User, Value Type Static, Static Value = your APEX username. (Seen on 26.2: the create wizard can finish with no
   participants, so check the list shows 2 rows.)
4. **Initiator Can Complete** = On. If it asks for a Task Details Page, click **Create Task Details Page**. Apply Changes.

Why "Initiator Can Complete": by default the person who starts an approval cannot approve it. In this solo test you are both.

**Inbox page and a button that creates a task:**

5. App > Create Page > Component > **Unified Task List**. Name: `My Tasks`. Report Context: My Tasks. Create Page.
6. In Page Designer (page My Tasks), right-click the **Breadcrumb** region > **Create Button**. Button Name: `CREATE_SPIKE_TASK`. Label: `Create spike task`. Action: Submit Page (default).
7. Processing tab > right-click **Processing** > **Create Process**. Name: `Create spike task`. Type: **Human Task - Create**. Definition: **Spike Review**. Server-side Condition > When Button Pressed: `CREATE_SPIKE_TASK`. Save.

**Run it:**

8. Run the page (log in to the app with your APEX login). Click **Create spike task**. A "Spike Review" row appears, state **Assigned**.
9. Click **Approve** on that row. Expect the message "Task approved".
10. Check in SQL Commands with `99-presenter/spikes-sql/S4.sql`. PASS: `COMPLETED` / `APPROVED`.

Docs: "Creating a Task Definition", "Creating Tasks from Task Definitions" (Human Task - Create process) and "Runtime Views for Tasks", APEX App Builder User's Guide.

---

## S5: ORDS endpoint (SQL only)

APEX 26.2 removed the RESTful Services pages from SQL Workshop. Run `99-presenter/spikes-sql/S5.sql` step by step. It uses the ORDS PL/SQL API, which ORDS still provides.

Setup A must be done first (the endpoint reads `SPIKE_POLICIES`).

---

## S6: Gemini key, Vector Provider, then SQL

**Get a key (5 minutes):**

1. Open `https://aistudio.google.com` and sign in with a Google account.
2. Click **Get API key** > **Create API key**. Copy the key.
3. Paste it **only** into the APEX form below. Never into chat, a file, or the repo.

Free-tier note: Google's pricing page says free-tier prompts may be used to improve Google products. Our data is synthetic, so that is acceptable. Never send real customer data on the free tier.

**Create the Vector Provider:**

1. App Builder > **Workspace Utilities** > **Vector Providers** > Create.
2. Provider Type: **Generative AI Service**. AI Provider: **Google Gemini**. Name: `Gemini Embeddings`.
3. Credential: create a new one, paste the API key.
4. AI Model (if the form shows it): `gemini-embedding-001`.
5. Advanced > Static ID: `gemini_embed`.
6. Create.
7. Run `99-presenter/spikes-sql/S6.sql` in SQL Commands.

If the result is an error about the model, edit the Vector Provider, set AI Model to `gemini-embedding-2`, and run S6 again. Record which model worked.

Why `gemini-embedding-001` first: it is Google's text-only embedding model and the RAG data is text. `gemini-embedding-2` is newer and multimodal. Both use Gemini's `embedContent` method, which is the one APEX calls for Gemini embeddings.

Docs: "Managing Vector Providers" and "Creating Generative AI Service Objects", APEX 26.1 App Builder Guide (Vector Providers are workspace-level; Gemini uses `embedContent`; APEX adds the key itself). Google "Embeddings" page, Gemini API docs.
UNVERIFIED: which Gemini model names the APEX 26.2 form accepts, and whether the form asks for a model at all.

---

## S7: Natural-language Interactive Report, then AI Agent

**S7a, Interactive Report (clicks only):**

1. App `Noob Dev Spikes` > page `Policies` > Page Designer.
2. Select the Interactive Report region > Attributes tab.
3. Generative AI > **Natural Language Support**: On. Default Search Mode: **Search with AI**.
4. Report Context: `Synthetic insurance policies for Lanka Shield Assurance: policy number, holder, type (LIFE or MOTOR), status, premium in LKR, next due date.`
5. Save and Run Page.
6. In the search bar ("Search or ask a question"), type:
   `Show only ACTIVE MOTOR policies and highlight rows where premium is more than 60000`
7. PASS: the report shows LSM-20007 and LSM-20015 only, and LSM-20007 is highlighted.

Docs: "Adding Natural Language Support to Interactive Reports", APEX 26.1 App Builder Guide. It applies filters, highlights, sorts, breaks and charts. It does not answer open questions like "why".

**S7b, AI Agent (clicks only):**

1. App > Shared Components > Generative AI > **AI Agents** > Create.
2. Name: `Spike Agent`. Service: `claude`. Response Format: **Text**.
3. System Prompt: `You answer questions about insurance policies. Use the get_policies tool. Only use data the tool returns. If the data does not answer the question, say so.`
4. Advanced > Static ID: `spike_agent` (APEX 26.2 may suggest `spike-agent`; either is fine, just use the same one below). Create.
5. Tools tab > **Add Tool**.
6. Name: `get_policies`. Type: **Retrieve Data**. Execution Point: **On Demand**.
7. Description: `Returns all policies with number, holder, type, status, premium in LKR and next due date.`
8. Settings > Type: **SQL Query**:
   `select policy_no, holder_name, policy_type, status, premium_lkr, next_due_date from spike_policies`
9. Create.
10. Page Designer, page `Policies`: add a button `ASK_AGENT` (label `Ask agent`, Action: Defined by Dynamic Action). Add a Dynamic Action on its Click event with action **Show AI Assistant**, AI Agent: `Spike Agent`.
11. Run the page, click **Ask agent**, and ask:
    `Which ACTIVE motor policies have a premium due before 31 January 2027? Give policy number, holder and due date.`
12. PASS: the answer is only LSM-20015, Nuwan Bandara, due 20 December 2026 (LSM-20007 is due March 2027; LSM-20022 is CANCELLED).

Docs: "Managing AI Agents and AI Tools", APEX 26.1 App Builder Guide. `APEX_AI.GENERATE` Signature 1 (`p_agent_static_id`), APEX 26.1 API Reference.

---

## What to paste back into the chat

Copy this, fill it in, paste it. Include the full output or error text for anything that is not a clean PASS.

```
S1: PASS/FAIL  -
S2: PASS/FAIL  - clean runs: _ of 3
S3: PASS/FAIL  -
S4: PASS/FAIL  -
S5: PASS/FAIL  - ORDS enabled already? yes/no
S6: PASS/FAIL  - model: ____  dimensions: ____
S7a (NL report): PASS/FAIL  -
S7b (agent run): PASS/FAIL  -
Anything odd you noticed:
```

Do not run `S9_cleanup.sql` until the results are recorded.
