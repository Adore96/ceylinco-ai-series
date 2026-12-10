-- =====================================================================
-- Week 3 / 07_chunk_kb.sql: cut the documents into chunks, in SQL
-- =====================================================================
-- ANCHOR: "Cut the document before you search it."
--
-- WHY: a search should return the two or three clauses that answer the
--   question, not a whole product sheet. So each document is cut into
--   small pieces (chunks) and each chunk is searched on its own. This is
--   the Week 1 chunking demo (02-week1/sql/02_chunking.sql), now on the
--   real knowledge base and saved in KB_CHUNKS.
--
-- WHAT IT DOES: one INSERT ... SELECT. DBMS_VECTOR_CHAIN.UTL_TO_CHUNKS
--   cuts every KB_DOCUMENTS.BODY; JSON_TABLE turns each chunk into
--   columns; the row goes into KB_CHUNKS with the document title in front.
--
-- WHY these settings:
--   split "blankline": every clause in BODY is its own paragraph, so a cut
--     only happens between clauses, never inside one.
--   by "characters", max 400: the longest clause is 335 characters (the
--     generator checks every clause is under 400), so no clause is ever
--     cut in two. UTL_TO_CHUNKS packs whole clauses up to 400 characters,
--     so a chunk holds one or two clauses. Every clause keeps its number,
--     so the answer can cite it.
--   Lesson (tested 11 Dec 2026): "split" says WHERE a cut may happen,
--     "max" says how much goes in. A clause longer than max is cut in the
--     middle anyway. We first tried by "words", max 60: UTL_TO_CHUNKS
--     counts "8.30" and "a.m." as several words, so clauses were cut.
--   normalize "none": keep the text exactly as written.
-- WHY the title in front: "2.1 Excess." alone does not say which product.
--   With "[Shield Motor Comprehensive: product sheet]" in front, the
--   embedding and the citation both know the document.
-- Re-runnable: it deletes the old chunks first. Run 08_embed_kb.sql again
--   after this script.
--
-- NEEDS: 02_load_kb.sql.
-- HOW TO RUN: SQL Workshop > SQL Scripts > Create. Paste. Run.
--   (Two statements and a commit, so SQL Scripts, not SQL Commands.)
-- EXPECTED: "Statements processed: 3, successful: 3, with errors: 0".
-- THEN CHECK (SQL Commands):
--   select d.title, count(*) chunks, max( c.chunk_no ) last_no
--     from kb_chunks c join kb_documents d on d.doc_id = c.doc_id
--    group by d.title order by 1;
--   -> 6 rows, 44 chunks in total, each starting with a clause number
--   (tested 11 Dec 2026).
--
-- Docs checked (11 Dec 2026), Oracle AI Database 26ai, PL/SQL Packages
--   and Types Reference, DBMS_VECTOR_CHAIN.UTL_TO_CHUNKS: by (characters),
--   max (50 to 4000 characters), split (blankline), normalize; returns one JSON document
--   per chunk (chunk_id, chunk_offset, chunk_length, chunk_data).
--   JSON_TABLE: Oracle AI Database 26ai JSON Developer's Guide.
--   REGEXP_REPLACE (\s class): 26ai SQL Language Reference.
-- =====================================================================
delete from kb_chunks;

insert into kb_chunks ( doc_id, chunk_no, chunk_text )
select d.doc_id,
       jt.chunk_id,
       '[' || d.title || ']' || chr(10) || jt.chunk_data
  from kb_documents d,
       table( dbms_vector_chain.utl_to_chunks(
                  -- WHY regexp_replace: "blankline" needs two line feeds
                  -- in a row. SQL Scripts stored each empty line of
                  -- 02_load_kb.sql as one space, and a file saved on
                  -- Windows adds a carriage return (chr 13). Both hide the
                  -- blank line, and clauses were cut in the middle
                  -- (11 Dec 2026). \s matches spaces, tabs and chr(13).
                  regexp_replace( d.body, '\s*' || chr(10) || '\s*' || chr(10) || '\s*', chr(10) || chr(10) ),
                  json( '{ "by": "characters", "max": "400", "split": "blankline", "normalize": "none" }' ) ) ) c,
       json_table( c.column_value, '$'
           columns (
               chunk_id   number        path '$.chunk_id',
               chunk_data varchar2(4000) path '$.chunk_data' ) ) jt;

commit;
