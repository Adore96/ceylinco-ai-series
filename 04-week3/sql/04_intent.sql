-- =====================================================================
-- Week 3 / 04_intent.sql: what does the caller want?
-- =====================================================================
-- ANCHOR: "The model proposes a label. A CHECK constraint decides if it is one."
--
-- WHY: the intent picks the path for the answer. POLICY and CLAIM need
--   the caller's own records (tools, script 05). PRODUCT_BRANCH needs the
--   documents (RAG, scripts 07 to 11). OTHER goes to a person. This is the
--   Week 1 classify demo (02-week1/sql/03_classify_calls.sql), now saved
--   in the CALLS table for every call.
--
-- WHAT IT DOES: classify_call( call_id ) asks "claude" for
--   {"intent":"POLICY"}, checks it with IS JSON and against the four
--   allowed labels, retries once, and saves it in CALLS.AI_INTENT. A reply
--   that is still not valid after the retry saves OTHER, which script 12
--   sends to a person. The CHECK constraint on AI_INTENT is the last line
--   of defence: the model can never write a label we did not plan for.
--
-- WHY "the main request" in the prompt: CALL-029 asks about a premium AND
--   a branch. One call gets one label; the reply step (script 12) still
--   answers both parts.
-- WHY "what the caller asks, not what the call should become": an accident
--   or a complaint is caught by the flag (script 03), not by the intent.
--   CALL-026 asks whether a policy covers scratches: its intent is POLICY
--   and its flag is Y.
-- WHY JSON in the prompt and not p_response_json_schema: spike S2 failed
--   with ORA-20959 on our "claude" service (00-start-here/environment.md).
--
-- HOW TO RUN: SQL Workshop > SQL Commands. Paste. Run.
-- EXPECTED: "Procedure created."
-- THEN TEST: begin classify_call( 'CALL-029' ); end;
--   DBMS Output: CALL-029 intent=POLICY
-- THEN RUN ALL 30 (SQL Commands, about 30 seconds):
--   begin for c in ( select call_id from calls order by call_id ) loop
--     classify_call( c.call_id ); end loop; end;
-- THEN COUNT: select ai_intent, count(*) from calls group by ai_intent;
--   Expected labels (01-shared/calls/transcripts.json): POLICY 11,
--   CLAIM 11, PRODUCT_BRANCH 6, OTHER 2.
--
-- Docs checked (11 Dec 2026): APEX_AI.GENERATE Signature 2 (p_prompt,
--   p_system_prompt, p_service_static_id), APEX 26.2 API Reference.
--   IS JSON, JSON_VALUE: Oracle AI Database 26ai JSON Developer's Guide.
-- =====================================================================
create or replace procedure classify_call ( p_call_id in calls.call_id%type )
is
    l_transcript calls.transcript%type;
    l_reply      clob;
    l_intent     calls.ai_intent%type;
begin
    select transcript into l_transcript from calls where call_id = p_call_id;

    for attempt in 1 .. 2 loop
        l_reply := apex_ai.generate(
            p_service_static_id => 'claude',
            p_system_prompt     =>
                'You label insurance call-centre transcripts with the caller''s main request. '
             || 'Choose exactly one label. '
             || 'POLICY: the caller''s own policy (premium due date or amount, payment received, renewal, '
             || 'lapse or revival, nominee, sum assured, cover, no claim bonus, surrender, premium refund). '
             || 'CLAIM: a claim (claim status, claim payment, rejection, assessor, documents for a claim, '
             || 'what to do after an accident). '
             || 'PRODUCT_BRANCH: general questions not about the caller''s own policy or claim '
             || '(products, plans, prices, branches, opening hours, ways to pay). '
             || 'OTHER: not about Lanka Shield insurance at all (wrong number, jobs). '
             || 'If the caller asks two things, label the first thing they ask about their own policy or claim. '
             || 'Label what the caller asks, not what the call should become. '
             || 'Reply with only a JSON object like {"intent":"POLICY"}. No other text.',
            p_prompt            => 'Transcript:' || chr(10) || l_transcript );

        if l_reply is json
           and json_value( l_reply, '$.intent' ) in ( 'POLICY', 'CLAIM', 'PRODUCT_BRANCH', 'OTHER' ) then
            l_intent := json_value( l_reply, '$.intent' );
            exit;
        end if;
    end loop;

    -- WHY OTHER when the reply is unusable: OTHER always goes to a person.
    l_intent := nvl( l_intent, 'OTHER' );

    update calls set ai_intent = l_intent where call_id = p_call_id;
    commit;

    sys.dbms_output.put_line( p_call_id || ' intent=' || l_intent );
end classify_call;
/
