-- =====================================================================
-- Week 3 / 11_answer_from_kb.sql: the answer, written only from the clauses
-- =====================================================================
-- ANCHOR: "Retrieve the right rows first, then let the AI write the answer from them."
--
-- WHY: this is the G in RAG (generation). search_kb (script 10) found the
--   clauses. Now "claude" writes a short answer from those clauses only,
--   and names the clause behind each fact, so a person can check it in
--   seconds. If the clauses do not answer the question, the model must
--   say "I don't know." That is a correct answer, not a failure: the call
--   then goes to a person (script 12).
--
-- WHAT IT DOES: answer_from_kb( question ):
--   1. calls search_kb. If nothing is closer than the cut-off, it returns
--      "I don't know." straight away: no chunks, no AI call, no cost.
--   2. otherwise sends the question and the clauses to "claude" with
--      strict rules: use only these clauses, cite each one as
--      (document title, clause n.n), plain text, at most 80 words.
--
-- WHY plain text and not JSON: the answer is read by a caller (or out
--   loud by a voice system later). Script 12 checks it with SQL: does it
--   start with "I don't know"?
-- WHY "no Markdown": spike S3 showed the model likes **bold**. A caller's
--   SMS or a text-to-speech voice should not see asterisks.
--
-- NEEDS: 10_search_kb_function.sql.
-- HOW TO RUN: SQL Workshop > SQL Commands. Paste. Run.
-- EXPECTED: "Function created."
-- THEN TEST (1.5 to 4 seconds each; tested 11 Dec 2026):
--   select answer_from_kb( 'Is the Kandy branch open on Saturday? What time does the cash counter close?' ) from dual;
--   -> "Yes, the Kandy branch is open on Saturday, from 9.00 a.m. to 1.00
--      p.m. (Branches and opening hours, clause 1.2; ... clause 2.2). The
--      cash counter closes 30 minutes before the branch closes, which is
--      at 12.30 p.m. on Saturday (Branches and opening hours, clause 1.4)."
--   select answer_from_kb( 'Can I pay my premium at a post office or a supermarket?' ) from dual;
--   -> "Yes for the post office, no for the supermarket. ..." citing FAQ
--      clauses 1.2 and 1.3.
--   select answer_from_kb( 'Do you sell travel insurance?' ) from dual;
--   -> I don't know.   (distance 0.45: no AI call at all)
--   The wording changes from run to run. The facts and clause numbers
--   should not.
--
-- Docs checked (11 Dec 2026): APEX_AI.GENERATE Signature 2 (p_prompt,
--   p_system_prompt, p_service_static_id), APEX 26.2 API Reference.
--   JSON_VALUE in a PL/SQL expression: Oracle AI Database 26ai (tested;
--   JSON_SERIALIZE is SQL-only and fails here with PLS-00306).
-- =====================================================================
create or replace function answer_from_kb ( p_question in varchar2 ) return clob
is
    c_dont_know constant varchar2(20) := 'I don''t know.';
    l_kb        clob;
begin
    l_kb := search_kb( p_question );

    -- WHY stop here: with no close clause, any answer would be invented.
    if json_value( l_kb, '$.found' ) <> 'true' then
        return c_dont_know;
    end if;

    return apex_ai.generate(
        p_service_static_id => 'claude',
        p_system_prompt     =>
            'You answer questions for Lanka Shield Assurance callers. '
         || 'Use only the clauses given below. Do not use anything you know from elsewhere. '
         || 'After each fact, name its source in brackets as (document title, clause n.n). '
         || 'If the clauses do not answer the question, reply with exactly: I don''t know. '
         || 'If they answer only part of it, answer that part and say which part you cannot answer. '
         || 'Plain text only, no Markdown, no lists. At most 80 words.',
        p_prompt            =>
            'Question: ' || p_question || chr(10) || chr(10)
         || 'Clauses (the search result as JSON, closest first):' || chr(10)
         || l_kb );
end answer_from_kb;
/
