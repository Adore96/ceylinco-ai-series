-- =====================================================================
-- Week 3 / 03_triage_flag.sql: AI safety flag for accidents and complaints
-- =====================================================================
-- ANCHOR: "The AI is a second pair of ears, not the first."
--
-- WHY: a human call agent routes every call (CALLS.TRIAGE_ROUTE: BOT or
--   SPECIALIST). Accidents and complaints must go to a specialist. People
--   miss some: CALL-026 sounds like a cover question but is an accident,
--   and CALL-027 is a polite but repeated complaint. This flag reads every
--   transcript and says Y when it hears an accident or a complaint. SQL
--   then compares the flag with the human's route.
--
-- WHAT IT DOES: triage_call( call_id ) asks the "claude" service for
--   {"flag":"Y","reason":"..."}, checks the reply with IS JSON, retries once
--   if it is not JSON, and saves Y or N in CALLS.AI_COMPLAINT_FLAG. A reply
--   that is still not valid after the retry saves Y: when unsure, send the
--   call to a person.
--
-- WHY JSON in the prompt and not p_response_json_schema: spike S2 failed
--   with ORA-20959 on our "claude" service (00-start-here/environment.md).
-- WHY no p_temperature: the model behind our "claude" service rejects it
--   (HTTP 400 "`temperature` is deprecated for this model", tested
--   11 Dec 2026). A strict prompt and a fixed JSON shape keep the flag
--   stable instead.
-- WHY plain PL/SQL and not a SELECT: call the model once, store the reply,
--   then check it (the Week 1 lesson: a view can repeat the AI call).
--
-- HOW TO RUN: SQL Workshop > SQL Commands. Paste. Run.
-- EXPECTED: "Procedure created."
-- THEN TEST (SQL Commands, one call):
--   begin triage_call( 'CALL-026' ); end;
--   DBMS Output: CALL-026 flag=Y reason=... (an accident in a car park)
-- THEN RUN ALL 30 (SQL Commands, about 45 seconds):
--   begin for c in ( select call_id from calls order by call_id ) loop
--     triage_call( c.call_id ); end loop; end;
-- THEN COMPARE with the human route:
--   select call_id, triage_route, ai_complaint_flag from calls
--    where ai_complaint_flag = 'Y' and triage_route = 'BOT';
--   -> CALL-026 and CALL-027: the two calls the human missed.
--
-- Docs checked (11 Dec 2026): APEX_AI.GENERATE Signature 2 (p_prompt,
--   p_system_prompt, p_service_static_id), APEX 26.2 API
--   Reference. IS JSON, JSON_VALUE: Oracle AI Database 26ai JSON
--   Developer's Guide.
-- =====================================================================
create or replace procedure triage_call ( p_call_id in calls.call_id%type )
is
    l_transcript calls.transcript%type;
    l_reply      clob;
    l_flag       varchar2(1);
begin
    select transcript into l_transcript from calls where call_id = p_call_id;

    -- Two tries: the model nearly always answers in JSON, but one bad
    -- reply must not stop a batch of 30 calls.
    for attempt in 1 .. 2 loop
        l_reply := apex_ai.generate(
            p_service_static_id => 'claude',
            p_system_prompt     =>
                'You check insurance call-centre transcripts for calls that a specialist must handle. '
             || 'Answer Y if the caller reports an accident, damage or injury that has just happened, '
             || 'or if the caller complains: dissatisfied, a repeated call about the same problem, '
             || 'a promise not kept, or asks for a supervisor. A polite tone can still be a complaint. '
             || 'Answer N for normal questions about policies, claims, products or branches. '
             || 'Reply with only a JSON object like {"flag":"Y","reason":"one short sentence"}. No other text.',
            p_prompt            => 'Transcript:' || chr(10) || l_transcript );

        if l_reply is json and json_value( l_reply, '$.flag' ) in ( 'Y', 'N' ) then
            l_flag := json_value( l_reply, '$.flag' );
            exit;
        end if;
    end loop;

    -- WHY Y when the reply is unusable: a false alarm costs a minute of a
    -- specialist's time; a missed accident costs a customer.
    l_flag := nvl( l_flag, 'Y' );

    update calls set ai_complaint_flag = l_flag where call_id = p_call_id;
    commit;

    sys.dbms_output.put_line( p_call_id || ' flag=' || l_flag
        || ' reason=' || case when l_reply is json then json_value( l_reply, '$.reason' ) else l_reply end );
end triage_call;
/
