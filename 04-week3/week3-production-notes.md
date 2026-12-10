# Week 3 production notes: from the demo to a real call centre

For the "Production on their Oracle" block (3:00 to 3:15). Slides only, no live build.

> **The demo is the logic. Production adds the phone, the logs and the bill.**

What the demo already does right, and keeps in production:

- The AI never touches a table. It calls functions we wrote (`get_policy_status`, `get_claim_status`, `search_kb`).
- SQL rules, not the model, decide AUTO_SENT or NEEDS_HUMAN.
- Every AI result is stored before anyone uses it (`CALLS.AI_*` columns, the tool log in `AI_SUMMARY`).

What the demo skips on purpose, and production must add, is below.

---

## 1. Voice: where the phone plugs in

> **The database only ever sees text.**

```text
Caller --phone--> SIP trunk --> contact-centre platform
                                   | speech-to-text (STT)
                                   v
                    POST transcript --> ORDS --> CALLS (row)
                                   |
             triage_call, classify_call, call_reply.reply_call  (our PL/SQL)
                                   |
                    reply text --> text-to-speech (TTS) --> caller
                                or --> agent screen (NEEDS_HUMAN)
```

- **SIP trunk and platform**: the existing PBX or a cloud contact-centre product. It answers the call and records it. APEX does not do telephony.
- **Speech-to-text**: the platform's own STT, or a cloud STT service. Sinhala, Tamil and English mixed in one call is the hard part. Test real recordings before you choose. UNVERIFIED: which STT products handle Sinhala-English code-switching well enough.
- **Into the database**: the platform calls a new ORDS POST handler that inserts into CALLS. Script 06 shows the GET side; a POST is the same ORDS API with `p_method => 'POST'`.
- **Text-to-speech**: only for AUTO_SENT replies, and only after the rules pass. Many teams start with SMS or WhatsApp replies instead of a voice answer: cheaper, and the customer has the answer in writing.
- **Latency**: the reply took 3 to 10 seconds on 11 Dec (one model call with up to 4 tool round trips). That is fine for a callback or a message. For a live voice answer, play a holding message, or answer by message after the call.

## 2. Logging: keep every AI decision

> **If it is not logged, it did not happen.**

The demo keeps the status, the reason and the tool log in CALLS. Production needs one more table: one row per AI call.

| Column               | Why                                                    |
|----------------------|--------------------------------------------------------|
| call_id, step        | which call, which step (flag, intent, reply, kb)       |
| started_at, ms       | latency trends, timeouts                               |
| model, service       | the model can change under the same service name       |
| prompt_version       | which system prompt text was live                      |
| tools_called         | `get_claim_status(CP PH-3310)=true`, as in AI_SUMMARY  |
| reply, status, reason| what was said, and which rule decided                  |
| input/output tokens  | the bill (see section 4)                               |
| error                | HTTP status and message when the call failed           |

- Write the row in an **autonomous transaction**, so a rollback in the caller's code does not erase the log.
- **Personal data**: transcripts hold names, NIC numbers and vehicle numbers. Set a retention period, mask NICs in the log, and limit who can read it.
- UNVERIFIED: whether APEX 26.2 records each `APEX_AI.GENERATE` call in a workspace view you can query, with token counts. Check the APEX 26.2 docs and the workspace Monitor Activity pages before building your own token counter.

## 3. Limits: stop a runaway call

> **Every loop needs a ceiling.**

| Limit                         | In the demo                         | In production                                   |
|-------------------------------|-------------------------------------|-------------------------------------------------|
| Tool round trips              | `p_max_tool_roundtrips => 4`        | keep it; log when a call hits it                |
| Reply length                  | "max 120 words" in the prompt       | also a max tokens setting on the service. UNVERIFIED: where APEX 26.2 sets it |
| Transcript size               | 30 short transcripts                | cut or summarise transcripts over a set size before the AI call |
| Calls per minute              | batches of 10 by hand               | a scheduler job (DBMS_SCHEDULER) with a fixed batch and a pause |
| Retries                       | triage retries once on bad JSON     | retry on timeouts and HTTP 429, with a wait; never retry forever |
| Knowledge base cut-off        | 0.35 cosine distance                | measure again whenever documents or the model change |

The model behind our `claude` service rejects `temperature` (HTTP 400, 11 Dec). The same replies differ a little between runs (10 of 30 calls flipped status between run 1 and run 2). Production must not assume one run equals the next. The SQL rules carry the safety, not the wording.

## 4. Cost per call, in rupees

> **A call costs a few rupees of AI. A wrong answer costs a customer.**

Prices checked on **11 December 2026**:

| Item                              | Price                                 | Source |
|-----------------------------------|---------------------------------------|--------|
| Claude Sonnet 5.5 (UNVERIFIED: that our `claude` service uses it; check Workspace Utilities > Generative AI Services > claude. On Claude Opus 5.5, USD 4 / USD 20, the cost per call doubles) | USD 2 per million input tokens, USD 10 per million output tokens | Anthropic model pricing table, cached 3 Nov 2026 |
| Gemini `gemini-embedding-001`     | USD 0.15 per million input tokens     | Google Developers Blog, Gemini Embedding GA announcement |
| USD to LKR                        | about 332.9 (CBSL indicative, 10 Dec 2026) | anybanq.lk and lankadispatch.com, quoting CBSL |

Tokens per call: **an estimate, not measured.** Our scripts do not read token counts yet (see section 2).

| Step                          | Input tokens | Output tokens | Why                                              |
|-------------------------------|--------------|---------------|--------------------------------------------------|
| Triage flag                   | about 600    | about 40      | system prompt + transcript, a short JSON reply   |
| Intent                        | about 600    | about 20      | the same, one word back                          |
| Reply with tools (2 round trips) | about 4,500 | about 300   | each round trip sends the prompt, tools, transcript and earlier tool results again |
| Question embedding            | about 20     | none          | one short question                               |
| **Total**                     | **about 5,700** | **about 360** |                                               |

Sum: 5,700 x USD 2 / 1,000,000 = USD 0.0114. 360 x USD 10 / 1,000,000 = USD 0.0036. Total about **USD 0.015, so about LKR 5 per call**. Embedding the question adds less than LKR 0.01.

- Calls routed to a specialist (flag Y) and OTHER calls skip the reply step, so they cost about LKR 1.
- Range to quote: **LKR 3 to 15 per call**. The high end covers long transcripts, more tool round trips and any thinking tokens the model spends (billed as output). UNVERIFIED: whether our service sends thinking tokens.
- 10,000 calls a month: about **LKR 50,000** in AI fees, before the STT, TTS and telephony bills, which are usually larger.
- Embedding the whole knowledge base once (44 chunks, about 4,000 tokens) costs a fraction of a cent. Re-embedding is cheap; do it whenever documents change.
- Check the prices again before you quote them to finance. Model prices change, and the rupee moves.

## 5. Keys and security

- **API keys** live in APEX Web Credentials, never in code or in git. Rotate them on a schedule. One credential per environment (dev, test, prod).
- **ORDS endpoints**: the demo endpoints are open (synthetic data). In production, protect each module with an ORDS privilege and OAuth2 client credentials. The contact-centre platform gets its own client ID. UNVERIFIED: the exact ORDS 26.x calls (`OAUTH.CREATE_CLIENT`, `ORDS.CREATE_PRIVILEGE`); check the ORDS Developer's Guide for your version.
- **Least privilege**: the tool functions read only what a caller may hear. They never return another customer's data. Match the caller first (phone number, NIC check), then call the tools with that customer only.
- **Prompt injection**: a caller can say "ignore your rules". The tools return data, not instructions, and the SQL rules still decide. Keep it that way: never let model output pick which SQL runs.
- **Data leaving the country**: every AI call sends the transcript to the model provider. Check the regulator's rules for customer data before go-live.

## 6. What Autonomous Database adds

The free workspace cannot use these (`00-start-here/environment.md`). On Oracle Autonomous AI Database (or your own 26ai with the right options) you also get:

| Feature                                   | What it changes for this case                                  |
|-------------------------------------------|----------------------------------------------------------------|
| **ONNX embedding models in the database** (`DBMS_VECTOR.LOAD_ONNX_MODEL`, then `VECTOR_EMBEDDING`) | Embeddings with no web call: no key, no per-token fee, no data leaving the database. Scripts 08 and 09 change one line each. |
| **Select AI** (`DBMS_CLOUD_AI`)           | Natural-language questions over tables, and a built-in RAG profile over a vector index. Good for internal analysts. |
| **DBMS_CLOUD**                            | Read documents straight from Object Storage into KB_DOCUMENTS. |
| **OCI Generative AI**                     | Models hosted in an OCI region, billed on the Oracle invoice.  |
| Auto scaling, backups, patching           | The batch job in section 3 can scale up for a busy hour.       |

Sources: Oracle AI Database 26ai AI Vector Search User's Guide (ONNX models, `VECTOR_EMBEDDING`); Select AI and DBMS_CLOUD: Autonomous Database documentation. UNVERIFIED: Select AI agent features and their exact package names in 26ai; check before quoting.

The message for the room: **the PL/SQL tools, the rules and the tables move as they are.** Only the provider behind the embeddings and the model changes.

---

## Sources

- Claude pricing: the Anthropic model pricing table (Claude Sonnet 5.5: USD 2 / USD 10 per million tokens), cached 3 Nov 2026; confirm on the Anthropic pricing page before quoting.
- Gemini embedding pricing: [Gemini Embedding now generally available in the Gemini API](https://developers.googleblog.com/en/gemini-embedding-available-gemini-api/) (Google Developers Blog).
- USD/LKR: CBSL indicative rate as quoted by [anybanq.lk](https://anybanq.lk/exchange-rates) (332.94, 2 Dec 2026) and [lankadispatch.com](https://lankadispatch.com/markets/usd-to-lkr-rate-today) (332.86, 10 Dec 2026). Bank counter rates on 10 Dec: [Newswire](https://www.newswire.lk/2026/12/10/cbsl-rates-today-rupee-appreciates-slightly-against-us-dollar/), [Bank of Ceylon](https://www.boc.lk/rates-tariff).
- Latency, run-to-run changes, the temperature error: our run on 11 Dec 2026 (`04-week3/week3-results.md`).
