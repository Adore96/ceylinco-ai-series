# Week 3 embeddings setup: from documents to a search by meaning

> **RAG is a search query before the answer.**

This page explains the knowledge base search in Week 3, step by step. It covers the setup that happens once (the Vector Provider) and the four scripts that build and use the search (07 to 10). Tested on 11 December 2026 on the APEX 26.2.2 workspace.

## The idea in one picture

```text
KB_DOCUMENTS (6 documents)
   | 07: cut into chunks (UTL_TO_CHUNKS)
   v
KB_CHUNKS (44 chunks, 1 or 2 clauses each)
   | 08: one embedding per chunk (gemini_embed, 3072 numbers)
   v
KB_CHUNKS.EMBEDDING (VECTOR)
   | 09 / 10: embed the question, sort by VECTOR_DISTANCE, keep the close ones
   v
search_kb( question ) -> JSON with the top clauses
   | 11: the model writes the answer from those clauses only
   v
answer_from_kb( question ) -> answer with citations, or "I don't know."
```

The search is plain SQL. The AI appears twice only: to turn text into numbers (the embedding), and to write the final sentence.

## Step 0. The Vector Provider (once per workspace)

The Vector Provider is a workspace setting. Week 1 created it (spike S6, 21 November). Do not create it again. Check that it is there.

**Clicks**: App Builder > Workspace Utilities > **Vector Providers**.

| Where              | Property      | Value                                                 |
|--------------------|---------------|-------------------------------------------------------|
| Vector Provider    | Name          | `gemini_embed`                                        |
| Vector Provider    | Static ID     | `gemini_embed`                                        |
| Vector Provider    | Provider Type | Generative AI Service                                 |
| Vector Provider    | AI Provider   | Google Gemini                                         |
| Vector Provider    | Base URL      | `https://generativelanguage.googleapis.com/v1`        |
| Advanced           | AI Model      | `gemini-embedding-001`                                |
| Credentials        | Credential    | a Web Credential with the Gemini API key (never in git) |

**Expect**: Test Connection passes. Source: `00-start-here/environment.md`, S6.

Why Gemini and not an ONNX model in the database: the free workspace has no ONNX models (`environment.md`). On your own database you can load an ONNX embedding model and embed with no web call at all. See `week3-production-notes.md`.

Why the same provider for documents and questions: vectors from two different models cannot be compared. Every script uses `gemini_embed`.

## Step 1. Chunk (script 07)

> **Cut the document before you search it.**

Run `04-week3/sql/07_chunk_kb.sql` in **SQL Scripts**.

The settings and why:

| Setting           | Value        | Why                                                                         |
|-------------------|--------------|-----------------------------------------------------------------------------|
| `by`              | `characters` | "words" counts "8.30" and "a.m." as several words and cut clauses in two.   |
| `max`             | `400`        | The longest clause is 335 characters, so no clause is ever cut.             |
| `split`           | `blankline`  | Every clause is its own paragraph, so a cut falls between clauses only.     |
| `normalize`       | `none`       | Keep the text exactly as written.                                           |
| title in front    | `[Title] `   | "2.1 Excess." alone does not say which product. The title does.             |

**Expect**: "Statements processed: 3, successful: 3, with errors: 0". Then 44 chunks over 6 documents.

Lesson: `split` says **where** a cut may happen. `max` says **how much** goes in one chunk. A clause longer than `max` is cut in the middle anyway.

## Step 2. Embed (script 08)

> **An embedding is a column. Meaning becomes numbers you can sort by.**

Run `04-week3/sql/08_embed_kb.sql` in **SQL Commands**.

```sql
update kb_chunks
   set embedding = apex_ai.get_vector_embeddings(
                       p_value             => c.chunk_text,
                       p_service_static_id => 'gemini_embed' )
 where chunk_id = c.chunk_id;
```

**Expect**: "Embedded 44 chunks." in about 10 seconds (9.4 s on 11 Dec). SQL Commands also shows "1 row(s) updated.". That is fine: it reports the last statement in the loop.

Why a loop with a commit per row: one network error must not undo the batch. The loop only picks rows that are still empty, so you can run it again and it carries on.

Check:

```sql
select count(*) chunks,
       count( case when embedding is not null then 1 end ) embedded,
       min( vector_dimension_count( embedding ) ) dims
  from kb_chunks;
```

**Expect**: 44, 44, 3072. Do not write `count( embedding )`: COUNT does not take a VECTOR (ORA-22849).

## Step 3. Search in plain SQL (script 09)

> **Similarity search is ORDER BY distance.**

Run `04-week3/sql/09_search_kb.sql` in **SQL Commands**. It embeds one question and sorts the chunks by `VECTOR_DISTANCE( embedding, question, cosine )`.

**Expect** for "Is the Kandy branch open on Saturday?": the top row is "Branches and opening hours", clauses 1.1 and 1.2, distance about 0.17. About 0.3 s.

A smaller distance means closer in meaning. What we measured on 11 December:

| Question kind                                   | Best distance |
|-------------------------------------------------|---------------|
| In scope, full sentence (Kandy, supermarket)    | 0.17 to 0.28  |
| In scope, very short ("NCB percentage?")        | up to 0.31    |
| Off-topic (travel insurance, a cricket score)   | 0.37 to 0.53  |

## Step 4. The search as a function (script 10)

Run `04-week3/sql/10_search_kb_function.sql` in **SQL Commands**. It creates `search_kb( p_question, p_top default 5 ) return clob`.

Two numbers, and why:

| Number       | Value  | Why                                                                                  |
|--------------|--------|--------------------------------------------------------------------------------------|
| Cut-off      | `0.35` | 0.33 lost "NCB percentage?" (0.31). Off-topic starts at 0.37. 0.35 sits in the gap. |
| Top chunks   | `5`    | With 4, the cash counter clause (Branches 1.4) was missed. It ranked 5th.           |

The function returns JSON: `found` (true or false), `best_distance`, and the `chunks` with source, distance and text.

```sql
select search_kb( 'Do you sell travel insurance?' ) from dual;
```

**Expect**: `{"found":false,"best_distance":0.448,"chunks":null}`. No close clause means no answer. Script 11 then says "I don't know." without calling the model at all.

The cut-off belongs to this knowledge base and this model. If you add documents or change the model, measure again with script 09 and move the number.

## When to run what again

| You changed                       | Run again                      |
|-----------------------------------|--------------------------------|
| A document in KB_DOCUMENTS        | 07, then 08                    |
| The chunk settings                | 07, then 08                    |
| The embedding model or provider   | `update kb_chunks set embedding = null;` then 08, then measure with 09 |
| Nothing, but 08 stopped halfway   | 08 only (it picks up the empty rows) |

## Sources

- `APEX_AI.GET_VECTOR_EMBEDDINGS` (p_value, p_service_static_id): APEX 26.1 API Reference; the call is tested on our 26.2 workspace (S6, and script 08 on 11 Dec).
- `DBMS_VECTOR_CHAIN.UTL_TO_CHUNKS`, `VECTOR_DISTANCE`, `VECTOR_DIMENSION_COUNT`: Oracle AI Database 26ai AI Vector Search User's Guide.
- Vector Providers click path: tested on 26.2.2 (environment.md S6).
- Distances and timings: our run on 11 December 2026 (`04-week3/week3-results.md`).
