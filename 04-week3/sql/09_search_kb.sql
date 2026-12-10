-- =====================================================================
-- Week 3 / 09_search_kb.sql: search the knowledge base by meaning
-- =====================================================================
-- ANCHOR: "RAG is a search query before the answer."
--
-- WHY: this is the R in RAG (retrieval), and it is plain SQL. Embed the
--   question with the same model as the chunks, then ORDER BY
--   VECTOR_DISTANCE and FETCH FIRST 4 ROWS. The smallest distance is the
--   closest meaning. No AI writes anything yet.
--
-- WHAT IT SHOWS: the question "Is the Kandy branch open on Saturday?"
--   finds clause 1.2 (Saturday) of the branch list, although the words
--   differ ("open on Saturday" vs "Only the Colombo, Kandy and Negombo
--   branches open on Saturday"). Change the question and run it again.
--
-- WHY ROWNUM in the WITH clause: it stops Oracle from merging the view and
--   calling the embedding service once per use of Q.V (the Week 1 lesson
--   in 00-start-here/environment.md).
-- WHY COSINE: the distance between two meanings, from 0 (same) to 2
--   (opposite). It is also the default for VECTOR_DISTANCE; we write it
--   out so nobody has to remember that.
-- WHY no vector index: 44 rows. Oracle reads them all in milliseconds. A
--   real knowledge base with thousands of chunks adds a vector index
--   (CREATE VECTOR INDEX ... ORGANIZATION NEIGHBOR PARTITIONS); the query
--   stays the same apart from APPROX.
--
-- NEEDS: 08_embed_kb.sql.
-- HOW TO RUN: SQL Workshop > SQL Commands. Paste. Run.
-- EXPECTED: 4 rows in under a second. The first row is
--   Branches and opening hours | 1.1 Weekdays ... 1.2 Saturday ... | 0.174
--   All 4 rows come from the branch list (0.27 s, tested 11 Dec 2026).
--   Distances measured on 11 Dec 2026: questions the documents answer
--   scored 0.17 to 0.28; questions they do not answer (a bank loan, a job
--   advert, travel insurance) scored 0.37 to 0.53. Script 10 uses 0.35 as
--   the line between the two.
--
-- Docs checked (11 Dec 2026), Oracle AI Database 26ai AI Vector Search
--   User's Guide: VECTOR_DISTANCE (metric COSINE, the default), FETCH
--   FIRST n ROWS ONLY. APEX_AI.GET_VECTOR_EMBEDDINGS: APEX 26.1 API
--   Reference, verified on our 26.2 workspace (spike S6).
-- =====================================================================
with q as (
    select rownum as rn,
           apex_ai.get_vector_embeddings(
               p_value             => 'Is the Kandy branch open on Saturday?',
               p_service_static_id => 'gemini_embed' ) as v
      from dual
)
select d.title,
       substr( c.chunk_text, instr( c.chunk_text, ']' ) + 2, 120 )    as chunk_start,
       round( vector_distance( c.embedding, q.v, cosine ), 3 )        as distance
  from kb_chunks c
  join kb_documents d on d.doc_id = c.doc_id
 cross join q
 order by vector_distance( c.embedding, q.v, cosine )
 fetch first 4 rows only;
