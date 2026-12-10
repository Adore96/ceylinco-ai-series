"""Build the Week 3 attendee build reference (HTML, then PDF through Edge).

Usage (PowerShell; the Bash sandbox blocks Edge):
  python 99-presenter/build-reference/make_reference_week3.py --edge "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"

WHY a second script and not a flag on make_reference.py: Week 3 adds
Where | Property | Value tables. Attendees mixed up a field's label with the
value to type in Week 2, so every setting here is one table row. The page
layout (CSS) is shared with Week 2 so both PDFs look the same.

The screenshots come from the 11 Dec 2026 build and live in shots-week3/.
The text follows 04-week3/week3-build-guide.md.
"""
import argparse
import html
import pathlib
import subprocess

from make_reference import CSS as BASE_CSS

HERE = pathlib.Path(__file__).parent
SHOTS = "shots-week3"

# Each step: dict with n, title, intro, clicks, table (rows of Where, Property, Value),
# codes (list of strings), expect, shots (list of (file, caption)).
STEPS = [
    dict(n="1", title="Load the calls and the knowledge base",
         intro="A transcript is just a CLOB. Thirty calls and six documents become rows.",
         clicks=["SQL Workshop > SQL Scripts > Create. Paste 04-week3/sql/01_load_calls.sql. Name w3_01_load_calls. Run, then Run again.",
                 "Same again for 04-week3/sql/02_load_kb.sql. Name w3_02_load_kb."],
         expect="01: 32 statements, 32 successful. 02: 8 statements, 8 successful. CALLS has 30 rows, KB_DOCUMENTS 6.",
         shots=[("t01a-load-calls-script.jpg", "The calls script in the SQL Scripts editor."),
                ("t01b-load-calls-result.jpg", "32 statements processed, 0 errors."),
                ("t02a-load-kb-result.jpg", "The knowledge base script: 8 statements, 0 errors.")]),
    dict(n="2", title="The AI safety flag",
         intro="The AI is a second pair of ears, not the first. It flags accidents and complaints the human missed.",
         clicks=["SQL Workshop > SQL Commands. Paste 04-week3/sql/03_triage_flag.sql. Run.",
                 "Run the loop below (about 45 seconds), then the compare query."],
         codes=["begin\n  for c in ( select call_id from calls order by call_id ) loop\n    triage_call( c.call_id );\n  end loop;\nend;",
                "select call_id, triage_route, ai_complaint_flag\n  from calls\n where ai_complaint_flag = 'Y' and triage_route = 'BOT';"],
         expect="\"Procedure created.\" The compare query returns CALL-026 and CALL-027."),
    dict(n="3", title="Classify the intent",
         intro="The model proposes a label. A CHECK constraint decides if it is one.",
         clicks=["SQL Commands. Paste 04-week3/sql/04_intent.sql. Run.",
                 "Run the loop below (about 30 seconds), then count."],
         codes=["begin\n  for c in ( select call_id from calls order by call_id ) loop\n    classify_call( c.call_id );\n  end loop;\nend;",
                "select ai_intent, count(*) from calls group by ai_intent;"],
         expect="POLICY 11, CLAIM 11, PRODUCT_BRANCH 6, OTHER 2."),
    dict(n="4", title="The Calls pages",
         intro="APEX is SQL with a screen. One wizard makes a report and a form on CALLS.",
         clicks=["App Builder > your app > Create Page > Interactive Report.",
                 "Fill in the table below. Next. Pick the primary key. Create Page."],
         table=[("Create Interactive Report", "Page Number", "40"),
                ("Create Interactive Report", "Name", "Calls"),
                ("Create Interactive Report", "Include Form Page", "On"),
                ("Create Interactive Report", "Form Page Number", "41"),
                ("Create Interactive Report", "Form Page Name", "Call"),
                ("Data Source", "Table / View Name", "CALLS"),
                ("Primary Key (next screen)", "Primary Key Column 1", "CALL_ID")],
         expect="Page 40 Calls (report) and page 41 Call (form) in the page list.",
         shots=[("t13a-create-ir-page.jpg", "Create Page: page number, name, and Include Form Page."),
                ("t13b-create-ir-table.jpg", "Data Source: the CALLS table."),
                ("t13c-create-ir-pk.jpg", "The form's primary key: CALL_ID.")]),
    dict(n="5", title="Two tools as PL/SQL functions",
         intro="The AI never touches a table. It calls a function we wrote.",
         clicks=["SQL Scripts > Create. Paste 04-week3/sql/05_tools.sql. Run, then Run.",
                 "Test both functions in SQL Commands."],
         codes=["select get_policy_status( '199012345678' ) from dual;\nselect get_claim_status( 'WP CAB-4521' ) from dual;"],
         expect="2 statements, 2 successful. Two policies for the NIC; claim CLM-26-0011 for the vehicle."),
    dict(n="6", title="The same tools as REST",
         intro="The API and the tool are the same code.",
         clicks=["SQL Commands. Paste 04-week3/sql/06_ords.sql. Run.",
                 "Find your schema alias with the query below.",
                 "Open a NEW browser tab (never the builder tab) on the URL below, with your alias."],
         codes=["select pattern from user_ords_schemas;",
                "https://oracleapex.com/ords/<alias>/callcentre/policies/LSL-10021"],
         expect="\"Statement processed.\" The URL shows the same JSON as get_policy_status( 'LSL-10021' ).",
         shots=[("t06a-ords-policy-json.jpg", "The policy JSON from the REST endpoint.")]),
    dict(n="7", title="The AI Agent and its first two tools",
         intro="An agent is a system prompt plus tools you approve.",
         clicks=["Shared Components > Generative AI > AI Agents > Create.",
                 "Fill in the table, the System Prompt and the Welcome Message. Create.",
                 "Tools tab > Add Tool. Fill in the tool rows. Add Parameter, then double-click a cell to type in it.",
                 "Create. Repeat for get_claim_status (same settings, code below)."],
         table=[("Identification", "Name", "Call Centre Assistant"),
                ("Advanced", "Static ID", "call_centre_assistant (clear the pre-filled value first)"),
                ("Generative AI", "Service", "Application Default"),
                ("Advanced", "Temperature", "leave empty"),
                ("Response Format", "Type", "Text"),
                ("Tool: Identification", "Name", "get_policy_status"),
                ("Tool: Identification", "Type", "Retrieve Data"),
                ("Tool: Identification", "Execution Point", "On Demand"),
                ("Tool: Parameters", "Parameter Name", "REF"),
                ("Tool: Parameters", "Data Type / Required", "VARCHAR2 / Yes"),
                ("Tool: Settings", "Data Description", "JSON from the get_policy_status function in the database."),
                ("Tool: Settings", "Type", "Function Body"),
                ("Tool: Settings", "Language", "PL/SQL")],
         codes=["You help Lanka Shield Assurance call centre staff answer callers.\nUse the tools for every fact: get_policy_status for a caller's policy, get_claim_status for a caller's claims, search_kb for products, branches, opening hours, payments and claim or policy rules.\nNever guess a date, amount, status or rule. If the tools cannot answer, say exactly \"I don't know\".\nAfter each fact from search_kb, name its source in brackets as (document title, clause n.n).\nPlain text only, no Markdown. Keep answers short.",
                "Hello. Ask me about a policy (number, NIC or vehicle), a claim, or our products and branches.",
                "return get_policy_status( :REF );",
                "return get_claim_status( :REF );"],
         expect="The Tools tab lists the tools under On Demand: Retrieve Data, Server-side.",
         shots=[("t16a-shared-ai-agents.jpg", "Shared Components: AI Agents is under Generative AI."),
                ("t16b-agent-prompt.jpg", "The agent: name, service and system prompt."),
                ("t16c-agent-advanced.jpg", "Watch out: APEX pre-fills the Static ID. Typing adds to it (as here). Clear the field first."),
                ("t16d-tool-policy-params.jpg", "Tool get_policy_status: the REF parameter in the grid."),
                ("t16e-tool-policy-function.jpg", "Tool settings: Function Body, PL/SQL, one line of code.")]),
    dict(n="8", title="Chunk the documents",
         intro="Cut the document before you search it.",
         clicks=["SQL Scripts > Create. Paste 04-week3/sql/07_chunk_kb.sql. Run, then Run."],
         expect="3 statements, 3 successful. 44 chunks over 6 documents.",
         shots=[("t07a-chunk-result.jpg", "Chunks per document.")]),
    dict(n="9", title="Embed the chunks",
         intro="An embedding is a column. Meaning becomes numbers you can sort by.",
         clicks=["SQL Commands. Paste 04-week3/sql/08_embed_kb.sql. Run."],
         expect="\"Embedded 44 chunks.\" in about 10 seconds. \"1 row(s) updated\" is normal.",
         shots=[("t08a-embed-result.jpg", "44 chunks embedded.")]),
    dict(n="10", title="Search by meaning in plain SQL",
         intro="Similarity search is ORDER BY distance.",
         clicks=["SQL Commands. Paste 04-week3/sql/09_search_kb.sql. Run.",
                 "Change the question to 'Do you sell travel insurance?' and run again."],
         expect="Top row: Branches and opening hours, about 0.17. Travel insurance: about 0.45, nothing close.",
         shots=[("t09a-search-result.jpg", "The four closest chunks for the Kandy question.")]),
    dict(n="11", title="The search function and the answer",
         intro="Retrieve the right rows first, then let the AI write the answer from them.",
         clicks=["SQL Commands. Paste 04-week3/sql/10_search_kb_function.sql. Run.",
                 "Paste 04-week3/sql/11_answer_from_kb.sql. Run.",
                 "Ask the two questions below."],
         codes=["select answer_from_kb( 'Is the Kandy branch open on Saturday? Can I pay in cash there?' ) from dual;\nselect answer_from_kb( 'Do you sell travel insurance?' ) from dual;"],
         expect="Kandy: yes, 9.00 a.m. to 1.00 p.m., with clause citations. Travel insurance: I don't know.",
         shots=[("t11a-answer-kandy.jpg", "The Kandy answer with its citations.")]),
    dict(n="12", title="Page 42, the third tool and the chat",
         intro="One page asks the documents. One button opens the agent.",
         clicks=["Create Page > Blank Page: number 42, name Ask the Knowledge Base, Page Mode Normal.",
                 "Rendering tree: right-click to create the region, items and buttons in the table.",
                 "Processing tab: create the process (code below).",
                 "Shared Components > AI Agents > Call Centre Assistant > Tools > Add Tool: search_kb, as in step 7 with parameter QUESTION.",
                 "Back on page 42: right-click CHAT > Create Dynamic Action. Save."],
         table=[("Body > new region", "Title / Type", "Question / Static Content"),
                ("Question > new item", "Name / Type", "P42_QUESTION / Text Field"),
                ("P42_QUESTION", "Label", "Your question"),
                ("Question > new button", "Button Name / Hot", "ASK / On"),
                ("Question > new item", "Name / Type", "P42_ANSWER / Display Only"),
                ("Process", "Name / Type", "Answer from the documents / Execute Code"),
                ("Process > Server-side Condition", "When Button Pressed", "ASK"),
                ("search_kb tool > Parameters", "Parameter Name", "QUESTION"),
                ("Question > new button", "Button Name", "CHAT"),
                ("CHAT", "Label", "Chat with the assistant"),
                ("CHAT", "Action", "Defined by Dynamic Action"),
                ("Dynamic Action", "Name / Event", "Open the assistant / Click"),
                ("True action", "Action", "Show AI Assistant"),
                ("True action > Generative AI", "Agent", "Call Centre Assistant"),
                ("True action > Appearance", "Display As", "Dialog")],
         codes=[":P42_ANSWER := answer_from_kb( :P42_QUESTION );",
                "return search_kb( :QUESTION );"],
         expect="Page 42 saved. Run it: Ask gives the cited answer; Chat with the assistant opens the agent.",
         shots=[("t15a-create-blank-page.jpg", "Create Page: Blank Page 42."),
                ("t15b-ask-process.jpg", "The process and its PL/SQL."),
                ("t16f-tool-kb-params.jpg", "Tool search_kb: the QUESTION parameter."),
                ("t16g-agent-three-tools.jpg", "The agent now has three tools."),
                ("t17a-show-ai-assistant.jpg", "The CHAT dynamic action: Show AI Assistant with our agent.")]),
    dict(n="13", title="The reply, and SQL rules that decide",
         intro="The AI drafts. SQL rules decide who sends it.",
         clicks=["SQL Scripts > Create. Paste 04-week3/sql/12_reply.sql. Run, then Run.",
                 "SQL Commands: try one call, then run all 30 in batches of 10 (change the range each time)."],
         codes=["begin call_reply.reply_call( 'CALL-013' ); end;",
                "begin\n  for c in ( select call_id from calls\n              where call_id between 'CALL-001' and 'CALL-010'\n              order by call_id ) loop\n    call_reply.reply_call( c.call_id );\n  end loop;\nend;"],
         expect="About 13 AUTO_SENT and 17 NEEDS_HUMAN. A few calls change between runs; that is normal.",
         shots=[("t12a-reply-results.jpg", "Status, reason and tool log for each call.")]),
    dict(n="14", title="One button on page 41",
         intro="Transcript in, decision out: one click runs the whole chain.",
         clicks=["Page Designer, page 41. Create the button in the table.",
                 "Processing tab: create the process after Process form Call. Save."],
         table=[("Call region > new button", "Button Name", "RUN_AI"),
                ("RUN_AI", "Label", "Run AI on this call"),
                ("RUN_AI", "Hot", "On"),
                ("RUN_AI", "Action", "Submit Page"),
                ("Process", "Name / Type", "Run AI on this call / Execute Code"),
                ("Process", "Sequence", "20"),
                ("Process > Server-side Condition", "When Button Pressed", "RUN_AI")],
         codes=["triage_call( :P41_CALL_ID );\nclassify_call( :P41_CALL_ID );\ncall_reply.reply_call( :P41_CALL_ID );"],
         expect="Open a call from page 40, click Run AI on this call: the report shows the new flag, intent, status and reply.",
         shots=[("t14a-run-ai-button.jpg", "The RUN_AI button on page 41."),
                ("t14b-run-ai-process.jpg", "The process: three procedure calls, When Button Pressed RUN_AI.")]),
]

CSS = BASE_CSS + """
table.set { border-collapse: collapse; margin: 2mm 0; font-size: 10pt; page-break-inside: avoid; }
table.set th, table.set td { border: 1px solid #bbb; padding: 1mm 2.5mm; text-align: left; vertical-align: top; }
table.set th { background: #e8e8e8; }
table.set td.v { font-family: Consolas, monospace; font-weight: bold; }
"""


def build_html():
    e = html.escape
    parts = [f"<!doctype html><html><head><meta charset='utf-8'><title>Week 3 build reference</title><style>{CSS}</style></head><body>"]
    parts.append("<div class='cover'><h1>Week 3 build reference</h1>"
                 "<p><b>AI in Oracle APEX</b> &middot; Noob Dev &middot; Case 2: the intelligent call centre. "
                 "Fictional insurer Lanka Shield Assurance; all data is synthetic.</p>"
                 "<p class='anchor'>The AI drafts. SQL rules decide who sends it.</p>"
                 "<p>One page per build step: what to click, the settings, the code to paste, what you should see, "
                 "and a screenshot of the real screen (APEX 26.2.2, built on 11 December 2026). "
                 "Settings tables: <b>Where</b> is the section you are in, <b>Property</b> is the label on the screen, "
                 "<b>Value</b> is what you type or pick. "
                 "The SQL files are in the repository: 04-week3/sql/01 to 12.</p>"
                 "<ol class='toc'>" + "".join(f"<li>{e(s['title'])}</li>" for s in STEPS) + "</ol></div>")
    for s in STEPS:
        parts.append(f"<section><h2>Step {s['n']}. {e(s['title'])}</h2><p class='intro'>{e(s['intro'])}</p>")
        parts.append("<ol>" + "".join(f"<li>{e(c)}</li>" for c in s["clicks"]) + "</ol>")
        if s.get("table"):
            parts.append("<table class='set'><tr><th>Where</th><th>Property</th><th>Value</th></tr>"
                         + "".join(f"<tr><td>{e(w)}</td><td>{e(p)}</td><td class='v'>{e(v)}</td></tr>"
                                   for w, p, v in s["table"]) + "</table>")
        for code in s.get("codes", []):
            parts.append(f"<pre>{e(code)}</pre>")
        parts.append(f"<div class='expect'><b>You should see:</b> {e(s['expect'])}</div>")
        for shot, cap in s.get("shots", []):
            parts.append(f"<figure><img src='{SHOTS}/{shot}'><figcaption>{e(cap)}</figcaption></figure>")
        parts.append("</section>")
    parts.append("</body></html>")
    return "".join(parts)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--edge", required=True)
    args = ap.parse_args()
    missing = [f for s in STEPS for f, _ in s.get("shots", []) if not (HERE / SHOTS / f).exists()]
    if missing:
        raise SystemExit(f"missing screenshots: {missing}")
    out_html = HERE / "week3-build-reference.html"
    # The PDF is for attendees, so it goes to the Week 3 folder; the HTML stays here (ignored by git).
    out_pdf = HERE.parent.parent / "04-week3" / "week3-build-reference.pdf"
    out_html.write_text(build_html(), encoding="utf-8")
    subprocess.run([args.edge, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
                    "--allow-file-access-from-files", f"--print-to-pdf={out_pdf}", out_html.as_uri()],
                   check=True, capture_output=True)
    print(f"wrote {out_pdf} ({out_pdf.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
