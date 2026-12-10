-- =====================================================================
-- Week 3 / 10_search_kb_function.sql: the search as a function and a tool
-- =====================================================================
-- ANCHOR: "If nothing is close enough, say so. Do not let the AI fill the gap."
--
-- WHY: script 09 is a query to look at. The answer step (script 11), the
--   reply step (script 12) and the AI Agent all need the same search, so
--   it becomes one function, search_kb. It is also the third tool next to
--   get_policy_status and get_claim_status: the model can look up a clause
--   the same way it looks up a policy.
--
-- WHAT IT DOES: search_kb( question ) embeds the question with
--   "gemini_embed", takes the 5 closest chunks by cosine distance, and
--   returns JSON: {"found":true,"best_distance":0.17,"chunks":[...]}.
--   Only chunks closer than 0.35 are returned. If none is, the answer is
--   {"found":false,...} and the AI gets nothing to make an answer from.
--
-- WHY 0.35: measured on 11 Dec 2026 (script 09). Full questions the
--   documents answer scored 0.17 to 0.28. Short ones score higher: "What
--   is the NCB percentage?" scored 0.31. Questions the documents do not
--   answer scored 0.37 (a job advert), 0.38 (a bank loan), 0.45 (travel
--   insurance) and 0.53 (the capital of France). 0.35 sits in the gap.
--   It is a setting, not a law: measure again when the documents or the
--   embedding model change. A question just under the line still has a
--   second guard: script 11 tells the model to say "I don't know" when
--   the clauses do not answer it.
-- WHY 5 chunks: a two-part question ("Is Kandy open on Saturday? When
--   does the cash counter close?") found the cash counter clause in 5th
--   place (11 Dec 2026). With 4, the model correctly said it could not
--   answer that part. A chunk is one or two short clauses, so 5 costs
--   little.
-- WHY the SQL decides and not the model: a distance is a number we can
--   test and log. "I am not sure" from a model is not.
--
-- NEEDS: 08_embed_kb.sql.
-- HOW TO RUN: SQL Workshop > SQL Commands. Paste. Run.
-- EXPECTED: "Function created."
-- THEN TEST:
--   select search_kb( 'Can I pay my premium at a supermarket?' ) from dual;
--   -> found true, best_distance 0.267, first chunk FAQ clause 1.3
--      (supermarkets do not take premiums)
--   select search_kb( 'Do you sell travel insurance?' ) from dual;
--   -> {"found":false,"best_distance":0.448,"chunks":null}
--
-- Docs checked (11 Dec 2026): VECTOR_DISTANCE (COSINE), FETCH FIRST,
--   JSON_OBJECT, JSON_ARRAYAGG: Oracle AI Database 26ai. APEX_AI.
--   GET_VECTOR_EMBEDDINGS: APEX 26.1 API Reference, verified on 26.2
--   (spike S6).
-- =====================================================================
create or replace function search_kb (
    p_question in varchar2,
    p_top      in pls_integer default 5 ) return clob
is
    -- The line between "the documents answer this" and "they do not".
    c_max_distance constant number := 0.35;
    l_question     vector;
    l_best         number;
    l_result       clob;
begin
    -- Embed once, then reuse the vector in the query (one web call).
    l_question := apex_ai.get_vector_embeddings(
                      p_value             => p_question,
                      p_service_static_id => 'gemini_embed' );

    select min( vector_distance( embedding, l_question, cosine ) )
      into l_best
      from kb_chunks;

    select json_object(
               'question'      value p_question,
               'found'         value case when l_best <= c_max_distance then 'true' else 'false' end format json,
               'best_distance' value round( l_best, 3 ),
               'chunks'        value json_arrayagg(
                   json_object(
                       'source'   value title,
                       'distance' value round( distance, 3 ),
                       'text'     value text )
                   order by distance returning clob )
           returning clob )
      into l_result
      from ( select d.title,
                    vector_distance( c.embedding, l_question, cosine ) as distance,
                    substr( c.chunk_text, instr( c.chunk_text, ']' ) + 2 ) as text
               from kb_chunks c
               join kb_documents d on d.doc_id = c.doc_id
              where vector_distance( c.embedding, l_question, cosine ) <= c_max_distance
              order by distance
              fetch first p_top rows only );

    return l_result;
end search_kb;
/
