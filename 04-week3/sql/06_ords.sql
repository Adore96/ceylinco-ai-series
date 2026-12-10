-- =====================================================================
-- Week 3 / 06_ords.sql: the same two tools as REST endpoints
-- =====================================================================
-- ANCHOR: "The API and the tool are the same code."
--
-- WHY: script 05 wrote get_policy_status and get_claim_status for the AI.
--   Here ORDS publishes the very same functions as two GET URLs. A mobile
--   app, a partner portal or another AI platform can call them. Nothing is
--   copied: change the function and both the AI and the API change.
--
-- WHY the ORDS PL/SQL API: APEX 26.2 removed the RESTful Services pages
--   from SQL Workshop (00-start-here/environment.md, spike S5). The ORDS
--   package is part of ORDS, so it still works, and a script is easier to
--   repeat than clicks.
-- WHY source_type_media: our functions already return JSON. The media
--   source sends the second column as the body with the content type in
--   the first column, so the JSON arrives as it is. A collection source
--   would wrap it in a string.
-- WHY no authentication: show-only, synthetic data. In production every
--   endpoint gets an ORDS privilege and OAuth2 (see
--   04-week3/week3-production-notes.md).
-- Re-runnable: DEFINE_MODULE replaces the module if it exists.
--
-- NEEDS: 05_tools.sql. The schema must be REST-enabled (spike S5: it is).
--
-- HOW TO RUN: SQL Workshop > SQL Commands. Paste. Run.
-- EXPECTED: "Statement processed."
-- THEN OPEN in a NEW browser tab (never in the builder tab), with your
--   schema alias from: select pattern from user_ords_schemas;
--   https://oracleapex.com/ords/<alias>/callcentre/policies/LSL-10021
--   https://oracleapex.com/ords/<alias>/callcentre/claims/CP%20PH-3310
--   -> the same JSON as select get_claim_status( 'CP PH-3310' ) from dual;
--   Never commit the alias to the repository.
--
-- Docs checked (11 Dec 2026), ORDS 26.1 Developer's Guide, ORDS PL/SQL
--   Package Reference: ORDS.DEFINE_MODULE, DEFINE_TEMPLATE, DEFINE_HANDLER,
--   source_type_media ("the first column is the MIME type, the second the
--   content"). UNVERIFIED: the ORDS version oracleapex.com runs; the same
--   calls worked in spike S5 (20 Nov 2026).
-- =====================================================================
begin
    ords.define_module(
        p_module_name    => 'callcentre',
        p_base_path      => 'callcentre/',
        p_items_per_page => 0,
        p_comments       => 'Week 3: policy and claim lookups (synthetic data, show only)' );

    ords.define_template( p_module_name => 'callcentre', p_pattern => 'policies/:ref' );
    ords.define_handler(
        p_module_name => 'callcentre',
        p_pattern     => 'policies/:ref',
        p_method      => 'GET',
        p_source_type => ords.source_type_media,
        -- :ref is a bind variable, so the URL can never change the SQL.
        p_source      => q'[select 'application/json', get_policy_status( :ref ) from dual]' );

    ords.define_template( p_module_name => 'callcentre', p_pattern => 'claims/:ref' );
    ords.define_handler(
        p_module_name => 'callcentre',
        p_pattern     => 'claims/:ref',
        p_method      => 'GET',
        p_source_type => ords.source_type_media,
        p_source      => q'[select 'application/json', get_claim_status( :ref ) from dual]' );

    commit;
end;
/
