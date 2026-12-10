-- =====================================================================
-- Week 3 / 12_reply.sql: write the reply, or hand the call to a person
-- =====================================================================
-- ANCHOR: "The AI drafts. SQL rules decide who sends it."
--
-- WHY: this is the last step of Case 2. Every call already has a flag
--   (script 03) and an intent (script 04). Now the caller gets an answer.
--   The AI writes it with three approved tools: get_policy_status and
--   get_claim_status (script 05) for the caller's own records, and
--   search_kb (script 10) for products, branches and rules. Then plain SQL
--   rules decide: AUTO_SENT, or NEEDS_HUMAN.
--
-- THE RULES (NEEDS_HUMAN when any is true):
--   1. ai_complaint_flag = 'Y'  -> no AI reply at all; a specialist calls.
--   2. ai_intent = 'OTHER'      -> no AI reply; not an insurance question.
--   3. a motor policy is past its end date (renewal_overdue) -> the
--                                  vehicle may have no cover; a person
--                                  calls (LSM-20007 ends 15 Dec 2026).
--   4. a policy or claim lookup found nothing -> wrong or unknown number.
--   5. POLICY or CLAIM, but no lookup tool was called -> the reply is not
--                                  based on the caller's records.
--   6. the reply says "I don't know" -> a question the caller asked has
--                                  no answer in the tools.
--   7. the reply is empty       -> the AI call failed.
--   WHY a search_kb miss is not a rule: the model often searches two or
--   three ways. One miss among them does not mean the answer has a gap;
--   the 0.35 cut-off plus rule 6 already cover a real gap (run 1,
--   CALL-019: a correct answer was held back by this rule).
--   WHY rules and not a confidence score from the model: the same lesson
--   as Week 2. Trust the checks, not the model's opinion of itself. Every
--   rule is a fact we can test and count (04-week3/week3-results.md).
--
-- WHAT IT CREATES: package CALL_REPLY with
--   reply_call( call_id ): applies the rules, calls "claude" with the three
--     tools, saves AI_REPLY, REPLY_STATUS, and in AI_SUMMARY the reason
--     plus the tools it called (the Week 3 page shows it next to the
--     reply, so a person sees WHY a call came to them).
--   tool_policy, tool_claim, tool_kb: the callbacks APEX runs when the
--     model calls a tool. They call the same functions as the ORDS
--     endpoints, and count lookups that found nothing.
--
-- WHY a package: the callbacks and reply_call share counters (lookups
--   made, lookups that found nothing) for the call being answered. A
--   package variable lives for the session, so reply_call resets it first.
-- WHY p_max_tool_roundtrips => 4: enough for a policy lookup, a claim
--   lookup and a clause search; a loop of tool calls cannot run up a bill.
--
-- NEEDS: 03, 04, 05, 10 and 11.
-- HOW TO RUN: SQL Workshop > SQL Scripts > Create. Paste. Run.
--   (A package spec and a body are two statements.)
-- EXPECTED: "Statements processed: 2, successful: 2, with errors: 0".
-- THEN TEST ONE CALL (SQL Commands, 3 to 10 seconds):
--   begin call_reply.reply_call( 'CALL-013' ); end;
--   DBMS Output: the status and reason, the tools it called
--   (get_claim_status(CP PH-3310)=true), and the reply about claim
--   CLM-26-0013. On 11 Dec 2026 it went NEEDS_HUMAN: the garage says the
--   total does not match, the record says APPROVED, and the model said
--   "I don't know" about the mismatch. That is the rule working.
-- THEN RUN ALL 30 in batches of 10 (SQL Commands has a time limit;
--   UNVERIFIED how long. 10 calls took 13 to 70 seconds on 11 Dec 2026;
--   calls routed to a specialist make no AI call at all):
--   begin for c in ( select call_id from calls
--                     where call_id between 'CALL-001' and 'CALL-010'
--                     order by call_id ) loop
--     call_reply.reply_call( c.call_id ); end loop; end;
--   then 'CALL-011' to 'CALL-020', then 'CALL-021' to 'CALL-030'.
-- RESULT on 11 Dec 2026: run 1 sent 9 replies, run 2 (this version)
--   sent 13; the rest went to a person. Same calls, different wording,
--   so a few calls flip between runs. 04-week3/week3-results.md has the
--   call by call table.
-- THEN LOOK:
--   select call_id, ai_intent, ai_complaint_flag, reply_status, ai_summary, ai_reply
--     from calls order by call_id;
--
-- Docs checked (11 Dec 2026): APEX_AI.GENERATE Signature 2 (p_tools,
--   p_max_tool_roundtrips), APEX 26.2 API Reference. APEX_AI data types
--   t_tool, t_tool_parameter, t_tool_exec_param (args_json is a
--   JSON_OBJECT_T), t_tool_exec_result (result): APEX 26.1 API Reference.
--   Tool callbacks tested in spike S3 (20 Nov 2026).
--   UNVERIFIED in the docs: that callback_procedure may name a packaged
--   procedure (package.procedure). It works on our workspace (11 Dec 2026).
-- =====================================================================
create or replace package call_reply
is
    procedure reply_call ( p_call_id in calls.call_id%type );

    -- Tool callbacks. APEX calls them with exactly these two parameters.
    procedure tool_policy ( p_param in apex_ai.t_tool_exec_param, p_result in out nocopy apex_ai.t_tool_exec_result );
    procedure tool_claim  ( p_param in apex_ai.t_tool_exec_param, p_result in out nocopy apex_ai.t_tool_exec_result );
    procedure tool_kb     ( p_param in apex_ai.t_tool_exec_param, p_result in out nocopy apex_ai.t_tool_exec_result );
end call_reply;
/

create or replace package body call_reply
is
    g_lookups  pls_integer := 0;   -- policy and claim lookups made
    g_misses   pls_integer := 0;   -- policy or claim lookups that found nothing
    g_overdue  boolean     := false; -- a motor policy past its end date
    g_log      varchar2(4000);     -- which tools ran, for DBMS Output

    -- One place that records every tool call and its outcome.
    procedure note ( p_tool in varchar2, p_arg in varchar2, p_result in clob )
    is
        l_found varchar2(5) := json_value( p_result, '$.found' );
    begin
        if l_found = 'false' and p_tool <> 'search_kb' then
            g_misses := g_misses + 1;
        end if;
        g_log := substr( g_log || p_tool || '(' || p_arg || ')=' || nvl( l_found, '?' ) || ' ', 1, 4000 );
    end note;

    procedure tool_policy ( p_param in apex_ai.t_tool_exec_param, p_result in out nocopy apex_ai.t_tool_exec_result )
    is
        l_ref varchar2(100) := p_param.args_json.get_string( 'ref' );
    begin
        g_lookups := g_lookups + 1;
        p_result.result := get_policy_status( l_ref );
        if json_exists( p_result.result, '$.policies[*]?(@.renewal_overdue == true)' ) then
            g_overdue := true;
        end if;
        note( 'get_policy_status', l_ref, p_result.result );
    end tool_policy;

    procedure tool_claim ( p_param in apex_ai.t_tool_exec_param, p_result in out nocopy apex_ai.t_tool_exec_result )
    is
        l_ref varchar2(100) := p_param.args_json.get_string( 'ref' );
    begin
        g_lookups := g_lookups + 1;
        p_result.result := get_claim_status( l_ref );
        note( 'get_claim_status', l_ref, p_result.result );
    end tool_claim;

    procedure tool_kb ( p_param in apex_ai.t_tool_exec_param, p_result in out nocopy apex_ai.t_tool_exec_result )
    is
        l_question varchar2(1000) := p_param.args_json.get_string( 'question' );
    begin
        p_result.result := search_kb( l_question );
        note( 'search_kb', substr( l_question, 1, 60 ), p_result.result );
    end tool_kb;

    procedure reply_call ( p_call_id in calls.call_id%type )
    is
        l_call   calls%rowtype;
        l_reply  clob;
        l_status calls.reply_status%type;
        l_reason varchar2(200);
    begin
        select * into l_call from calls where call_id = p_call_id;
        g_lookups := 0;
        g_misses  := 0;
        g_log     := null;
        g_overdue := false;

        if l_call.ai_complaint_flag = 'Y' then                      -- rule 1
            l_reply  := null;
            l_status := 'NEEDS_HUMAN';
            l_reason := 'Accident or complaint: a specialist calls back.';
        elsif l_call.ai_intent = 'OTHER' or l_call.ai_intent is null then  -- rule 2
            l_reply  := null;
            l_status := 'NEEDS_HUMAN';
            l_reason := 'Not an insurance question: a person replies.';
        else
            l_reply := apex_ai.generate(
                p_service_static_id   => 'claude',
                p_system_prompt       =>
                    'You write the reply to the caller in this Lanka Shield Assurance call transcript. '
                 || 'Today is ' || to_char( sysdate, 'FMDD Month YYYY' ) || '. '
                 || 'Use the tools for every fact: get_policy_status for the caller''s policy, '
                 || 'get_claim_status for the caller''s claims, search_kb for products, branches, '
                 || 'opening hours, payments and claim or policy rules. '
                 || 'Never guess a date, amount, status or rule. '
                 || 'If the tools cannot answer a question the caller asked, say exactly "I don''t know" '
                 || 'for that question. Do not mention facts the caller did not ask about. '
                 || 'Answer every question the caller asked. After each fact from search_kb, '
                 || 'name its source in brackets as (document title, clause n.n). '
                 || 'Write to the caller by name if you know it. Plain text only, no Markdown, '
                 || 'no lists. At most 120 words.',
                p_prompt              => 'Transcript:' || chr(10) || l_call.transcript,
                p_tools               => apex_ai.t_tools(
                    apex_ai.t_tool(
                        name               => 'get_policy_status',
                        description        => 'Returns the caller''s policies as JSON: status, product, sum assured, '
                                           || 'yearly premium, next premium due date, vehicles. found=false if no match.',
                        parameters         => apex_ai.t_tool_parameters(
                            apex_ai.t_tool_parameter(
                                name        => 'ref',
                                description => 'A policy number (LSL-10021), an NIC (671234567V) or a vehicle number (WP CAB-4521)',
                                data_type   => apex_ai.c_tool_param_type_varchar2,
                                is_required => true ) ),
                        callback_procedure => 'call_reply.tool_policy' ),
                    apex_ai.t_tool(
                        name               => 'get_claim_status',
                        description        => 'Returns the caller''s claims as JSON, newest first: status, amount, '
                                           || 'incident date, garage. found=false if no match.',
                        parameters         => apex_ai.t_tool_parameters(
                            apex_ai.t_tool_parameter(
                                name        => 'ref',
                                description => 'A claim number (CLM-26-0004), a vehicle number (WP CAB-4521) or a policy number',
                                data_type   => apex_ai.c_tool_param_type_varchar2,
                                is_required => true ) ),
                        callback_procedure => 'call_reply.tool_claim' ),
                    apex_ai.t_tool(
                        name               => 'search_kb',
                        description        => 'Searches the Lanka Shield documents (products, branches and opening '
                                           || 'hours, claim process, FAQ). Returns the closest clauses as JSON. '
                                           || 'found=false if no clause is close enough.',
                        parameters         => apex_ai.t_tool_parameters(
                            apex_ai.t_tool_parameter(
                                name        => 'question',
                                description => 'One question in plain words, for example: Is the Kandy branch open on Saturday?',
                                data_type   => apex_ai.c_tool_param_type_varchar2,
                                is_required => true ) ),
                        callback_procedure => 'call_reply.tool_kb' ) ),
                p_max_tool_roundtrips => 4 );

            l_status := 'NEEDS_HUMAN';
            if l_reply is null or length( trim( l_reply ) ) = 0 then             -- rule 7
                l_reason := 'The AI call returned nothing.';
            elsif g_overdue then                                                  -- rule 3
                l_reason := 'Motor policy past its end date: a person calls about renewal.';
            elsif g_misses > 0 then                                               -- rule 4
                l_reason := 'A policy or claim lookup found nothing.';
            elsif instr( lower( l_reply ), 'i don''t know' ) > 0
               or instr( lower( l_reply ), 'i do not know' ) > 0 then             -- rule 6
                l_reason := 'The reply says I don''t know for part of the question.';
            elsif l_call.ai_intent in ( 'POLICY', 'CLAIM' ) and g_lookups = 0 then -- rule 5
                l_reason := 'Policy or claim question, but no record was looked up.';
            else
                l_status := 'AUTO_SENT';
                l_reason := 'All checks passed.';
            end if;
        end if;

        update calls
           set ai_reply     = l_reply,
               reply_status = l_status,
               ai_summary   = l_reason || chr(10) || 'Tools: ' || nvl( g_log, '(none)' )
         where call_id = p_call_id;
        commit;

        sys.dbms_output.put_line( p_call_id || ' ' || l_status || ' | ' || l_reason );
        sys.dbms_output.put_line( '  tools: ' || nvl( g_log, '(none)' ) );
        sys.dbms_output.put_line( '  reply: ' || substr( l_reply, 1, 600 ) );
    end reply_call;
end call_reply;
/
