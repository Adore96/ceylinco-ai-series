# To-do before each session

One checklist for the presenter. Tick items as you go and commit the ticks.

> **Rehearse on the real workspace, not in your head.**

Free time: from 30 November. Sessions: Wed 25 Nov (Week 1), Wed 9 Dec (Week 2), Wed 16 Dec (Week 3).

---

## Week 1: 25 November (held)

Week 1 has already run. Tick what was done and move anything left over into Week 2.

- [ ] Signed in to the workspace and the demo apps before the start.
- [ ] Checked the outage notices on the workspace home page.
- [ ] Ran the Week 1 demos once that morning (`02-week1/sql/01` to `03`, natural-language report, AI agent).
- [ ] Spike app and `SPIKE_` objects kept until Week 1 ended (Week 1 shows the S7 agent).
- [ ] Questions from the room written down for the Week 2 recap and `00-start-here/apex-faq.md`.

---

## Week 2: 9 December

### Rehearsal, Mon 30 Nov (full build)

Follow `03-week2/week2-build-guide.md` from step 1 and export after each stage (`00-start-here/checkpoints.md`).

- [x] Rename the old app to `Lanka Shield Claims (rehearsal)` and close its open tasks.
- [x] Customer 360 (guide steps 3 and 4). Never built yet. Note the real dialog fields and the customer key item name, then fix the guide.
- [x] Upload page full chain (now page 20; steps 6, 7, 11, 13): save, then read/check/claim, then send to review. Also check Value Required and the Latest estimate region.
- [x] Task Definition Approved action as one block (step 12). E03 approve must give CLM-26-0013.
- [x] Claims come out as CLM-26-0011, 0012, 0013.
- [x] Export stage-1 to stage-6 into `apex/week2/` (never commit them).
- [ ] Round trip: import one stage with Auto Assign New Application ID, run it, upload E01.
- [ ] Data reset once, then confirm E01 becomes CLM-26-0011 again.
- [ ] Break-the-AI: render E13 on this laptop (no Caveat font found on 30 Nov; install it first) with the real Caveat font path. Write the path into the guide. Time it.
- [ ] Test what happens when the AI call fails mid-submit (FAQ says UNVERIFIED rollback).
- [x] Capture screenshots for the attendee build reference (see "Build reference" below).
- [x] Fix every UNVERIFIED line in the guide that rehearsal settles.

### Rehearsal, Tue 1 Dec (clock run and pre-flight)

- [ ] Run the whole guide once against a clock. Steps 12 to 14 are the tightest. Cut or move to stages where you overrun.
- [ ] Pre-flight from the guide: export, rename, close tasks, `S9_cleanup.sql`, `99_drop_schema.sql`.
- [ ] Confirm My Reviews will be empty: no open tasks left in the workspace.
- [ ] Copy `apex/week2/` to a USB stick.

### Deck and content

- [ ] Week 2 deck: recap of Week 1, data model (mind map, EER), Case 1 flow, E03 story, three anchors, production slide.
- [ ] Results slide from `03-week2/week2-extraction-results.md` (fallback if the AI service is down).
- [x] Build reference for attendees (PDF with screenshots).

### Morning of 2 Dec

- [ ] Check the outage notices.
- [ ] Sign in to the workspace; sign in to the new app when it first runs.
- [ ] Open the SQL files and `03-week2/estimates/` ready to copy and upload.

### Logistics

- [ ] Laptop charged, charger packed, screen adapter (HDMI or USB-C).
- [ ] Network: venue Wi-Fi tested, phone hotspot as backup.
- [ ] Screen resolution set so Page Designer is readable from the back (zoom the browser).
- [ ] Backup: the results doc, stage exports on USB, and the screenshot reference.
- [ ] Notifications off on the laptop.

---

## Week 3: 16 December (headline items; details go in a Week 3 build guide)

### Content to build

- [x] Week 3 build guide (`04-week3/week3-build-guide.md`), same format as Week 2.
- [x] `04-week3/sql/` scripts: triage, intent classification on `01-shared/calls/`, PL/SQL tools for policy and claim status, ORDS endpoints with `ORDS.DEFINE_SERVICE`, RAG (chunk, embed with `gemini_embed`, search).
- [x] Knowledge-base documents (products, branches) as synthetic text for RAG.
- [x] AI Agent with the policy and claim tools; a caller asks about CLM-26-0011 to 0013 from Week 2.
- [x] Reply step: answer written for the caller, uncertain answers to a person.
- [x] Production slide content: voice, logging, cost, keys, ORDS privileges and OAuth (the S5 endpoint has no auth), Autonomous Database.
- [x] Week 3 deck: `04-week3/week3-deck.pptx`, 50 slides, overview before the build (notes: `99-presenter/week3-deck-notes.md`).
- [x] Meme slide `meme-026` in the Week 3 deck approved by the presenter (11 Dec).
- [ ] Week 3 FAQ in `00-start-here/apex-faq.md`.

### Rehearsal (dates to set after Week 2)

- [x] Full build on the real workspace (11 Dec): SQL 01 to 12 ran live, pages 40 to 42 and the agent built.
- [ ] Run pages 40, 41, 42 and the chat in the app (needs the app sign-in). Check RUN_AI keeps the AI values after the form process.
- [ ] Export the four Week 3 stages to `apex/week3/` (see the build guide).
- [ ] Week 3 depends on Week 2 data: the three claims must exist. Keep the Week 2 app and data, or import stage-6 and redo E01 to E03.
- [ ] Clock run and pre-flight.
- [ ] After the series: run `99-presenter/spikes-sql/S9_cleanup.sql` and delete the spike app.

### Logistics

- [ ] Same as Week 2.
