"""Build the Week 2 attendee build reference (HTML, then PDF through Edge).

Usage (PowerShell; the Bash sandbox blocks Edge):
  python 99-presenter/build-reference/make_reference.py --edge "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"

WHY a generated PDF: attendees build at their own pace. One page per step with
the clicks, the code and a screenshot of the real screen lets them catch up
without asking. The screenshots come from the 30 Nov 2026 rehearsal and live in
99-presenter/build-reference/shots/. The text follows 03-week2/week2-build-guide.md.
"""
import argparse
import html
import pathlib
import subprocess

HERE = pathlib.Path(__file__).parent

# Each step: (number, title, intro, [clicks], [(code_lang, code)], expect, [(shot, caption)])
STEPS = [
    ("1", "Create the tables and the seed data",
     "Eight tables hold everything we build. The seed data comes from one spec file, so every reg number on an estimate exists in our tables.",
     ["SQL Workshop > SQL Scripts > Create.",
      "Paste 01-shared/sql/00_schema.sql. Script Name 00_schema. Click Run, then Run again on the confirm page.",
      "SQL Scripts > Create. Paste 03-week2/sql/01_seed_data.sql. Name week2_01_seed_data. Run, then Run."],
     [],
     "Schema: 16 statements, 16 successful. Seed: 136 statements, 136 successful.",
     [("s01a-schema-script.jpg", "The schema script pasted into the SQL Scripts editor."),
      ("s01b-run-confirm.jpg", "The confirm page: click Run again."),
      ("s01c-schema-result.jpg", "16 statements processed, 16 successful, 0 errors."),
      ("s01d-seed-result.jpg", "Seed data: 136 statements, 136 successful.")]),
    ("2", "Look at the data model",
     "APEX is SQL with a screen. The ESTIMATES table keeps the image (BLOB), what the AI read (JSON) and what SQL decided (JSON).",
     ["SQL Workshop > Object Browser > Tables > ESTIMATES."],
     [],
     "IMAGE is a BLOB. EXTRACTED_JSON and CHECK_RESULTS use the native JSON type.",
     [("s02a-object-browser-estimates.jpg", "ESTIMATES in Object Browser.")]),
    ("3", "Create the app with the wizard",
     "One wizard makes seven pages from our tables. No code.",
     ["App Builder > Create > Use Create App Wizard.",
      "Name: Lanka Shield Claims.",
      "Add Page > Interactive Report: Customers, table CUSTOMERS, tick Include Form. Add Page. (The Add Page dialog can take 10 to 20 seconds to appear.)",
      "Add Page > Interactive Report for POLICIES, VEHICLES, CLAIMS and ESTIMATES (no form).",
      "Add Page > Master Detail > Side by Side: Customer 360, table CUSTOMERS, Primary Display FULL_NAME, Secondary NIC, Detail Table POLICIES.",
      "Create Application (about 40 seconds)."],
     [],
     "Pages 1 Home, 2 Customers, 3 Customer, 4 Policies, 5 Vehicles, 6 Claims, 7 Estimates, 8 Customer 360, 9 Customer, 10 Policy, 9999 Login.",
     [("s03a-create-app-start.jpg", "App Builder > Create: choose Use Create App Wizard."),
      ("s03b-add-page-types.jpg", "The Add Page dialog."),
      ("s03c-customers-report-form.jpg", "Customers: Interactive Report with Include Form."),
      ("s03d-customer-360-master-detail.jpg", "Customer 360: Master Detail, Side by Side."),
      ("s03e-wizard-pages-list.jpg", "All pages before Create Application."),
      ("s03f-app-created.jpg", "The new application and its pages."),
      ("s03h-customer-360-runtime.jpg", "Customer 360 at run time: pick a customer on the left.")]),
    ("4", "Add vehicles and claims to Customer 360",
     "Vehicles and claims hang off policies, not customers, so we add two report regions with our own SQL.",
     ["Page 8 Customer 360 > Rendering tree > right-click Policies > Duplicate.",
      "Copy: Name Vehicles, Source Type SQL Query (code below), Static ID vehicles.",
      "Right-click Vehicles > Duplicate. Name Claims, Static ID claims, SQL Query (code below).",
      "Save. Run the app, open Customer 360, search Kasun, click Kasun Ranasinghe."],
     [("sql", "select v.reg_no, v.make, v.model, p.policy_no, p.status\n  from vehicles v\n  join policies p on p.policy_id = v.policy_id\n where p.customer_id = :P8_CUSTOMER_ID"),
      ("sql", "select c.claim_no, c.claim_type, c.status, c.amount_lkr, c.incident_date\n  from claims c\n  join policies p on p.policy_id = c.policy_id\n where p.customer_id = :P8_CUSTOMER_ID\n order by c.claim_no")],
     "Policies LSL-10160 and LSM-20007, vehicle WP CAB-4521, no claims yet.",
     [("s04a-vehicles-region-sql.jpg", "The Vehicles region SQL in the code editor."),
      ("s04b-customer-360-designer.jpg", "Page Designer: Customers, Policies, Vehicles, Claims."),
      ("s04c-customer-360-with-vehicles-claims.jpg", "Customer 360 with the new regions.")]),
    ("5", "Compile the extraction procedure",
     "The AI reads. SQL decides. extract_estimate sends the image to the model with APEX_AI.GENERATE and stores the JSON reply.",
     ["SQL Workshop > SQL Commands. Paste 03-week2/sql/02_extract_estimate.sql. Run."],
     [],
     "Procedure created.",
     [("s05a-extract-procedure-created.jpg", "Procedure created.")]),
    ("6", "Build the upload page",
     "A File Upload item puts the file in APEX_APPLICATION_TEMP_FILES. Our process copies it into ESTIMATES.",
     ["Create Page > Component > Blank Page. Page Number 20, Name Upload Estimate. Create Page.",
      "Right-click Body > Create Region: Upload.",
      "Right-click Upload > Create Page Item: P20_FILE, type File Upload, label Estimate image. Storage Type Table APEX_APPLICATION_TEMP_FILES, Purge File at End of Request, File Types image/*, Value Required On.",
      "Create Page Item: P20_ESTIMATE_ID, type Hidden.",
      "Create Button: UPLOAD, label Upload and read. Save."],
     [],
     "Upload region with P20_FILE, P20_ESTIMATE_ID and the UPLOAD button.",
     [("s06a-blank-page-20.jpg", "Create Blank Page: number 20."),
      ("s06b-file-upload-item.jpg", "P20_FILE: storage in APEX_APPLICATION_TEMP_FILES, purge at End of Request."),
      ("s06c-upload-page-tree.jpg", "The finished Upload region.")]),
    ("7", "Add the save and read processes",
     "Two processes run in order on one button: save the file, then call the same procedure we compiled.",
     ["Processing tab > right-click Processing > Create Process: Save estimate, Execute Code (code below), Success Message Estimate &P20_ESTIMATE_ID. saved., When Button Pressed UPLOAD.",
      "Create Process: Read, check and claim, Execute Code: begin extract_estimate( :P20_ESTIMATE_ID ); end; When Button Pressed UPLOAD.",
      "Rendering: Body > Create Region: Latest estimate, Classic Report, SQL Query (code below). Save."],
     [("plsql",
       "declare\n    l_id estimates.estimate_id%type;\nbegin\n    for f in ( select filename, mime_type, blob_content\n                 from apex_application_temp_files\n                where name = :P20_FILE ) loop\n        insert into estimates ( file_name, mime_type, image )\n        values ( f.filename, f.mime_type, f.blob_content )\n        returning estimate_id into l_id;\n    end loop;\n    :P20_ESTIMATE_ID := l_id;\nend;"),
      ("sql", "select estimate_id, file_name, garage_name, model_score, review_status,\n       json_serialize( check_results ) as checks,\n       ( select claim_no from claims c where c.claim_id = e.claim_id ) as claim_no\n  from estimates e\n where e.estimate_id = :P20_ESTIMATE_ID")],
     "Processes: Save estimate, then Read, check and claim.",
     [("s07a-save-estimate-process.jpg", "The Save estimate code."),
      ("s07b-latest-estimate-region.jpg", "The Latest estimate region SQL.")]),
    ("8", "Upload E01 and look at the JSON",
     "Click Upload and read once and wait: the AI call takes a few seconds.",
     ["App: Upload Estimate. Choose 03-week2/estimates/E01.jpg. Upload and read.",
      "SQL Commands: run the query below."],
     [("sql", "select estimate_id, model_score, json_serialize( extracted_json pretty ) as json\n  from estimates\n order by created_on desc\n fetch first 1 row only")],
     "DULANJANA AUTO WORKS, score 0.97, reg WP CAB-4521, 6 line items, total 139200.",
     [("s08a-upload-e01-chosen.jpg", "E01.jpg chosen."),
      ("s08b-e01-read.jpg", "Estimate saved and read: score 0.97, no checks yet."),
      ("s08c-e01-json.jpg", "The JSON the model returned.")]),
    ("9", "Compile the checks and the claim gate",
     "Trust the checks, not the model's opinion of itself. Four SQL checks decide AUTO_OK or NEEDS_REVIEW. Only AUTO_OK or APPROVED estimates become claims.",
     ["SQL Commands: paste 03-week2/sql/03_check_estimate.sql, Run. Paste 03-week2/sql/04_create_claim.sql, Run."],
     [],
     "Procedure created. Function created.",
     [("s09a-check-procedure-created.jpg", "check_estimate created.")]),
    ("10", "Check E01 from SQL and make the first claim",
     "Same code, no screen. The page will call exactly this.",
     ["SQL Commands: run the block below, then look at the checks."],
     [("plsql", "declare\n    l_id estimates.estimate_id%type;\nbegin\n    select estimate_id into l_id\n      from estimates where file_name = 'E01.jpg' and claim_id is null;\n    check_estimate( l_id );\n    dbms_output.put_line( create_claim( l_id ) );\n    commit;\nend;")],
     "CLM-26-0011. E01 is AUTO_OK with all four checks true.",
     [("s10a-e01-claim-0011.jpg", "CLM-26-0011."),
      ("s10b-e01-checks.jpg", "All four checks true.")]),
    ("11", "Let the page check and claim",
     "Read, check, and only then claim.",
     ["Page 20 > Processing > Read, check and claim > code editor: replace with the code below. Validate, OK, Save."],
     [("plsql",
       "declare\n    l_status estimates.review_status%type;\n    l_claim  claims.claim_no%type;\nbegin\n    extract_estimate( :P20_ESTIMATE_ID );\n    check_estimate( :P20_ESTIMATE_ID );\n    select review_status into l_status\n      from estimates where estimate_id = :P20_ESTIMATE_ID;\n    if l_status = 'AUTO_OK' then\n        l_claim := create_claim( :P20_ESTIMATE_ID );\n    end if;\nend;")],
     "Validation successful.",
     [("s11a-read-check-claim-code.jpg", "The full process code, validated.")]),
    ("12", "Create the Task Definition Estimate Review",
     "An approval built into APEX: who may approve, and what happens on Approve or Reject.",
     ["Shared Components > Workflows and Automations > Task Definitions > Create.",
      "Name Estimate Review, Approval Task, Subject Review estimate &FILE_NAME. from &GARAGE_NAME., Potential Owner and Business Admin = your APEX user. Create.",
      "Initiator Can Complete On. Actions Source Table, ESTIMATES, key ESTIMATE_ID. Apply Changes.",
      "Open it again > Create Task Details Page > OK (next free page number).",
      "Add Action: Approved, On Event Complete, Outcome Approved, code below. Add Action: Rejected, Outcome Rejected, update review_status to REJECTED."],
     [("plsql", "declare\n    l_claim claims.claim_no%type;\nbegin\n    update estimates\n       set review_status = 'APPROVED', reviewer = v('APP_USER')\n     where estimate_id = :ESTIMATE_ID;\n    l_claim := create_claim( :ESTIMATE_ID );\nend;")],
     "Two actions on event Complete: Approved and Rejected. Static ID estimate-review.",
     [("s12a-shared-components.jpg", "Shared Components: Task Definitions under Workflows and Automations."),
      ("s12b-create-task-definition.jpg", "The Create Task Definition dialog."),
      ("s12c-task-settings-actions-source.jpg", "Initiator Can Complete and the Actions Source table."),
      ("s12d-approved-action-settings.jpg", "Action Approved: On Event Complete, Outcome Approved."),
      ("s12e-approved-action-code.jpg", "The Approved action code."),
      ("s12f-task-actions.jpg", "Both actions.")]),
    ("13", "Add Send to review",
     "If any check failed, a person gets a task.",
     ["Page 20 > Processing > Create Process: Send to review, type Human Task - Create.",
      "Definition Estimate Review. Details Primary Key Item P20_ESTIMATE_ID.",
      "When Button Pressed UPLOAD. Condition Rows returned (query below). Save."],
     [("sql", "select 1 from estimates\n where estimate_id = :P20_ESTIMATE_ID\n   and review_status = 'NEEDS_REVIEW'")],
     "Three processes: Save estimate, Read check and claim, Send to review.",
     [("s13a-send-to-review.jpg", "Send to review: Human Task - Create.")]),
    ("14", "Inbox, then E02 and E03",
     "E03 is the story: the model was 0.93 sure, the handwritten total is 145,000, the lines add up to 118,500. One SQL SUM sent it to a person.",
     ["Create Page > Component > Unified Task List: page 30, My Reviews, Report Context My Tasks.",
      "App: upload E02.jpg (once, wait). Upload E03.jpg (once, wait).",
      "My Reviews: open the E03 task, click Approve."],
     [],
     "E02 AUTO_OK, CLM-26-0012. E03 NEEDS_REVIEW, then approved: CLM-26-0013 for 145,000.",
     [("s14a-create-unified-task-list.jpg", "Create Unified Task List: page 30, My Tasks."),
      ("s14b-e02-auto-claim-0012.jpg", "E02: AUTO_OK and CLM-26-0012."),
      ("s14c-e03-needs-review.jpg", "E03: items_add_up false, NEEDS_REVIEW. (A second click on the empty form is stopped by Value Required.)"),
      ("s14d-my-reviews.jpg", "My Reviews: one task for E03."),
      ("s14e-task-details.jpg", "Task Details drawer: Approve or Reject."),
      ("s14f-task-approved.jpg", "Task approved.")]),
    ("15", "The result",
     "The AI reads. SQL decides. Only checked data becomes a claim.",
     ["Open Estimates, Claims and Customer 360."],
     [],
     "CLM-26-0011 (139,200), CLM-26-0012 (215,500), CLM-26-0013 (145,000).",
     [("s15a-estimates-report.jpg", "Estimates: JSON, scores, checks, status, reviewer."),
      ("s15b-claims-0011-0013.jpg", "Claims 0011 to 0013 from the three estimates."),
      ("s15c-customer-360-claim.jpg", "Customer 360 now shows CLM-26-0011.")]),
]

CSS = """
@page { size: A4 landscape; margin: 12mm; }
body { font-family: Arial, sans-serif; color: #1d1d1d; font-size: 11pt; line-height: 1.35; }
h1 { font-size: 26pt; margin: 0 0 4mm; }
.cover { padding-top: 8mm; }
.toc { columns: 2; column-gap: 12mm; }
.cover p { font-size: 13pt; max-width: 220mm; }
.anchor { font-size: 16pt; font-weight: bold; margin: 8mm 0; }
section { page-break-before: always; }
h2 { font-size: 18pt; margin: 0 0 2mm; border-bottom: 2px solid #1d1d1d; padding-bottom: 1mm; }
.intro { font-style: italic; margin: 0 0 2mm; }
ol { margin: 1mm 0 2mm 6mm; padding-left: 4mm; }
pre { background: #f3f3f3; border: 1px solid #ccc; padding: 2mm 3mm; font-size: 9pt; white-space: pre-wrap; page-break-inside: avoid; }
.expect { background: #eef6ee; border-left: 4px solid #3a8a3a; padding: 1.5mm 3mm; margin: 2mm 0; }
figure { margin: 3mm 0; page-break-inside: avoid; }
figure img { width: 100%; max-height: 150mm; object-fit: contain; border: 1px solid #999; }
figcaption { font-size: 9.5pt; color: #444; margin-top: 1mm; }
.toc li { margin: 0.5mm 0; }
"""


def build_html():
    e = html.escape
    parts = [f"<!doctype html><html><head><meta charset='utf-8'><title>Week 2 build reference</title><style>{CSS}</style></head><body>"]
    parts.append("<div class='cover'><h1>Week 2 build reference</h1>"
                 "<p><b>AI in Oracle APEX</b> &middot; Noob Dev &middot; Case 1: garage estimate document AI. "
                 "Fictional insurer Lanka Shield Assurance; all data is synthetic.</p>"
                 "<p class='anchor'>The AI reads. SQL decides. A person signs off when SQL says no.</p>"
                 "<p>One page per build step: what to click, the code to paste, what you should see, and a screenshot "
                 "of the real screen (APEX 26.2.2, rehearsal on 30 November 2026). Build at your own pace. "
                 "The SQL files are in the repository: 01-shared/sql/00_schema.sql, 03-week2/sql/01 to 04.</p>"
                 "<ol class='toc'>" + "".join(f"<li>{e(t)}</li>" for n, t, *_ in STEPS) + "</ol></div>")
    for n, title, intro, clicks, codes, expect, shots in STEPS:
        parts.append(f"<section><h2>Step {n}. {e(title)}</h2><p class='intro'>{e(intro)}</p>")
        parts.append("<ol>" + "".join(f"<li>{e(c)}</li>" for c in clicks) + "</ol>")
        for _lang, code in codes:
            parts.append(f"<pre>{e(code)}</pre>")
        parts.append(f"<div class='expect'><b>You should see:</b> {e(expect)}</div>")
        for shot, cap in shots:
            parts.append(f"<figure><img src='shots/{shot}'><figcaption>{e(cap)}</figcaption></figure>")
        parts.append("</section>")
    parts.append("</body></html>")
    return "".join(parts)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--edge", required=True)
    args = ap.parse_args()
    missing = [s for *_, shots in STEPS for s, _ in shots if not (HERE / "shots" / s).exists()]
    if missing:
        raise SystemExit(f"missing screenshots: {missing}")
    out_html = HERE / "week2-build-reference.html"
    # The PDF is for attendees, so it goes to the Week 2 folder; the HTML stays here (ignored by git).
    out_pdf = HERE.parent.parent / "03-week2" / "week2-build-reference.pdf"
    out_html.write_text(build_html(), encoding="utf-8")
    subprocess.run([args.edge, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
                    "--allow-file-access-from-files", f"--print-to-pdf={out_pdf}", out_html.as_uri()],
                   check=True, capture_output=True)
    print(f"wrote {out_pdf} ({out_pdf.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
