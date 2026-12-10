-- =====================================================================
-- Week 3 / 08_embed_kb.sql: turn every chunk into a vector
-- =====================================================================
-- ANCHOR: "An embedding is a column. Meaning becomes numbers you can sort by."
--
-- WHY: to search by meaning, each chunk needs an embedding: a list of
--   3072 numbers from the Gemini model behind the Vector Provider
--   "gemini_embed". Chunks about the same thing get numbers that are close
--   together. Script 09 then sorts chunks by VECTOR_DISTANCE to the
--   question.
--
-- WHAT IT DOES: a PL/SQL loop over KB_CHUNKS rows with no embedding yet.
--   For each row it calls APEX_AI.GET_VECTOR_EMBEDDINGS and stores the
--   VECTOR in KB_CHUNKS.EMBEDDING. One web call per chunk: 44 chunks
--   took 9.4 seconds (tested 11 Dec 2026).
--
-- WHY a loop and not one UPDATE: one bad chunk or one network error must
--   not undo the whole batch. Each row is committed on its own, and the
--   loop only picks rows that are still empty, so running it again after
--   an error carries on where it stopped.
-- WHY the same provider for documents and questions: vectors from two
--   different models cannot be compared. Script 09 embeds the question
--   with "gemini_embed" too.
--
-- NEEDS: 07_chunk_kb.sql, and the Vector Provider "gemini_embed"
--   (04-week3/week3-embeddings-setup.md).
-- HOW TO RUN: SQL Workshop > SQL Commands. Paste. Run.
-- EXPECTED: "Embedded 44 chunks." (SQL Commands then shows "1 row(s)
--   updated.": it reports the last statement in the loop. That is fine.)
-- THEN CHECK:
--   select count(*) chunks,
--          count( case when embedding is not null then 1 end ) embedded,
--          min( vector_dimension_count( embedding ) ) dims
--     from kb_chunks;
--   -> 44, 44, 3072
--   (count( embedding ) raises ORA-22849: COUNT does not take a VECTOR.)
--
-- Docs checked (11 Dec 2026): APEX_AI.GET_VECTOR_EMBEDDINGS Signature 1
--   (p_value, p_service_static_id = the Vector Provider static ID), APEX
--   26.1 API Reference; the same call is verified on our 26.2 workspace
--   (spike S6). VECTOR_DIMENSION_COUNT: Oracle AI Database 26ai AI Vector
--   Search User's Guide.
-- =====================================================================
declare
    l_count pls_integer := 0;
begin
    for c in ( select chunk_id, chunk_text
                 from kb_chunks
                where embedding is null
                order by chunk_id ) loop
        update kb_chunks
           set embedding = apex_ai.get_vector_embeddings(
                               p_value             => c.chunk_text,
                               p_service_static_id => 'gemini_embed' )
         where chunk_id = c.chunk_id;
        commit;
        l_count := l_count + 1;
    end loop;
    sys.dbms_output.put_line( 'Embedded ' || l_count || ' chunks.' );
end;
/
