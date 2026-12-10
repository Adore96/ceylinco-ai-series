-- =====================================================================
-- Week 3 / 05_tools.sql: policy and claim lookups the AI is allowed to use
-- =====================================================================
-- ANCHOR: "The AI never touches a table. It calls a function we wrote."
--
-- WHY: callers ask about their own policy or claim. The model must not
--   guess those facts, and it must not write SQL against our tables. So we
--   give it two approved PL/SQL functions ("tools"). The model only picks
--   the function and passes a reference. The database does the lookup.
--   Script 06 publishes the same two functions as REST endpoints, and
--   script 12 and the AI Agent call them: "the API and the tool are the
--   same code".
--
-- WHAT IT DOES:
--   get_policy_status( ref ): ref is a policy number (LSL-10021), an NIC
--     (199012345678) or a vehicle number (WP CAB-4521). Returns JSON with
--     every matching policy: status, product, sum assured, premium, the
--     next premium due date, and the vehicles on it.
--   get_claim_status( ref ): ref is a claim number (CLM-26-0004), a
--     vehicle number or a policy number. Returns JSON with every matching
--     claim, newest first, and the garage estimate behind it (Week 2).
--   Both return {"found":false} when nothing matches. They never raise an
--   error for a bad reference: the model gets a clear answer either way.
--
-- WHY vehicle numbers: CALL-003 and CALL-011 to 013 give only a vehicle
--   number. The Week 2 claims CLM-26-0011 to 0013 are found that way.
--   Spaces and hyphens are ignored, the same rule as 03-week2 create_claim.
-- WHY an NIC can return two rows: CALL-005, Priyantha Silva, has two life
--   policies.
-- WHY next_premium_due is calculated: the premium is a yearly amount
--   (KB: life products, clause 1.3). A life premium is due on the next
--   policy anniversary. A motor premium is due at renewal, on the end
--   date. A motor policy past its end date shows renewal_overdue = true
--   (LSM-20007 ends 15 Dec 2026). A lapsed policy has no due date.
--   The answer depends on today's date: as_of is in the JSON.
--
-- HOW TO RUN: SQL Workshop > SQL Commands. Paste. Run.
-- EXPECTED: "Function created." (SQL Commands runs the first statement
--   only if you paste both. Paste and run each function on its own, or run
--   the whole file in SQL Scripts: 2 statements, 2 successful.)
-- THEN TEST (SQL Commands):
--   select get_policy_status( '199012345678' ) from dual;  -> 2 policies
--   select get_claim_status( 'WP CAB-4521' ) from dual;    -> CLM-26-0011
--
-- Docs checked (11 Dec 2026), Oracle AI Database 26ai SQL Language
--   Reference: JSON_OBJECT, JSON_ARRAYAGG (RETURNING CLOB, ORDER BY),
--   REGEXP_REPLACE, ADD_MONTHS, MONTHS_BETWEEN.
-- =====================================================================
create or replace function get_policy_status ( p_ref in varchar2 ) return clob
is
    -- WHY one key: callers say "WP CAB 4521", "wp cab-4521" or "LSL 10021".
    l_key    varchar2(100) := upper( regexp_replace( p_ref, '[ -]', '' ) );
    l_result clob;
begin
    select json_object(
               'as_of'    value to_char( sysdate, 'YYYY-MM-DD' ),
               'found'    value case when count(*) > 0 then 'true' else 'false' end format json,
               'policies' value json_arrayagg(
                   json_object(
                       'policy_no'          value p.policy_no,
                       'holder'             value c.full_name,
                       'policy_type'        value p.policy_type,
                       'product'            value p.product_name,
                       'status'             value p.status,
                       'sum_assured_lkr'    value p.sum_assured_lkr,
                       'annual_premium_lkr' value p.premium_lkr,
                       'start_date'         value to_char( p.start_date, 'YYYY-MM-DD' ),
                       'end_date'           value to_char( p.end_date, 'YYYY-MM-DD' ),
                       'next_premium_due'   value to_char(
                           case
                               when p.status <> 'ACTIVE'      then null
                               when p.policy_type = 'MOTOR'   then p.end_date
                               else add_months( p.start_date,
                                        12 * ceil( months_between( trunc( sysdate ), p.start_date ) / 12 ) )
                           end, 'YYYY-MM-DD' ),
                       'renewal_overdue'    value case when p.policy_type = 'MOTOR' and p.status = 'ACTIVE'
                                                        and p.end_date < trunc( sysdate )
                                                       then 'true' else 'false' end format json,
                       'vehicles'           value ( select json_arrayagg( v.reg_no || ' ' || v.make || ' ' || v.model || ' ' || v.year )
                                                      from vehicles v where v.policy_id = p.policy_id )
                       absent on null )
                   order by p.policy_no returning clob )
           returning clob )
      into l_result
      from policies p
      join customers c on c.customer_id = p.customer_id
     where upper( regexp_replace( p.policy_no, '[ -]', '' ) ) = l_key
        or upper( c.nic ) = l_key
        or p.policy_id in ( select v.policy_id from vehicles v
                             where upper( regexp_replace( v.reg_no, '[ -]', '' ) ) = l_key );
    return l_result;
end get_policy_status;
/

create or replace function get_claim_status ( p_ref in varchar2 ) return clob
is
    l_key    varchar2(100) := upper( regexp_replace( p_ref, '[ -]', '' ) );
    l_result clob;
begin
    select json_object(
               'as_of'  value to_char( sysdate, 'YYYY-MM-DD' ),
               'found'  value case when count(*) > 0 then 'true' else 'false' end format json,
               'claims' value json_arrayagg(
                   json_object(
                       'claim_no'        value cl.claim_no,
                       'policy_no'       value p.policy_no,
                       'vehicle'         value v.reg_no,
                       'claim_type'      value cl.claim_type,
                       'incident_date'   value to_char( cl.incident_date, 'YYYY-MM-DD' ),
                       'status'          value cl.status,
                       'amount_lkr'      value cl.amount_lkr,
                       -- The Week 2 estimate behind the claim, if there is one.
                       'garage'          value e.garage_name,
                       'estimate_review' value e.review_status
                       absent on null )
                   order by cl.claim_no desc returning clob )
           returning clob )
      into l_result
      from claims cl
      join policies p      on p.policy_id = cl.policy_id
      left join vehicles v on v.vehicle_id = cl.vehicle_id
      left join estimates e on e.estimate_id = cl.estimate_id
     where upper( regexp_replace( cl.claim_no, '[ -]', '' ) ) = l_key
        or upper( regexp_replace( v.reg_no, '[ -]', '' ) ) = l_key
        or upper( regexp_replace( p.policy_no, '[ -]', '' ) ) = l_key;
    return l_result;
end get_claim_status;
/
