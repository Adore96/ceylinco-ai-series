# Week 2 deck: companion notes

Deck: `03-week2/week2-deck.pptx` (PowerPoint, editable). Source: `03-week2/deck-source/` (one HTML file per slide, speaker notes in `<aside>`). Rebuild from PowerShell (the Bash sandbox blocks headless Edge):

```powershell
python 99-presenter/deck-tools/build_deck.py --source 03-week2/deck-source --out 03-week2/week2-deck.pptx --fonts "$env:LOCALAPPDATA\Microsoft\Windows\Fonts"
```

Session: Wednesday 2 December 2026, 210 minutes. 43 slides. Full speaker notes (clicks, what to say, expected result, fallback, timing checkpoint, transition) are in each slide's notes.

Sources: `03-week2/week2-build-guide.md` (the rehearsed 16-step script; the deck follows its clock), `00-start-here/plan.html`, `03-week2/week2-extraction-results.md`, `00-start-here/apex-faq.md` (Week 2), `00-start-here/checkpoints.md`, `03-week2/week2-build-reference.pdf`, `03-week2/sql/02` to
`04`, `01-shared/reference-ids.md`, `01-shared/calls/transcripts.json`. All data synthetic (Lanka Shield Assurance).

**Design choice:** the deck teaches, the PDF carries the clicks. Each build step has one slide with the reason, 3 to 5 short clicks and the expected result. Its footer names the page in the build reference PDF, so anyone who loses track can catch up. Only four moments get a screenshot or rehearsal
result slide.

## Block timings (sum 210)

| Block                             | Minutes | Ends at | Build guide steps | Anchor                                                                                  |
|-----------------------------------|---------|---------|-------------------|-----------------------------------------------------------------------------------------|
| Recap of Week 1 (with opening)    | 10      | 0:10    | slides only       | The AI reads. SQL decides.                                                              |
| Data model                        | 20      | 0:30    | 1, 2              | APEX is SQL with a screen.                                                              |
| Core app                          | 45      | 1:15    | 3, 4              | One wizard, seven pages, no code.                                                       |
| Break                             | 15      | 1:30    |                   |                                                                                         |
| Case 1a · Upload and AI extract   | 35      | 2:05    | 5 to 8            | The AI reads.                                                                           |
| Break                             | 10      | 2:15    |                   |                                                                                         |
| Case 1b · Checks, approval, claim | 50      | 3:05    | 9 to 15           | Trust the checks, not the model's opinion of itself. Only checked data becomes a claim. |
| Q&A (with challenge and closing)  | 25      | 3:30    | 16                |                                                                                         |
| **Total**                         | **210** |         |                   |                                                                                         |

## Slide list (time per slide and clock checkpoint)

### Recap of Week 1 (0:00 to 0:10)

1. AI in Oracle APEX (`cover`): 1 min. 0:00 -> 0:01.
2. The AI reads. SQL decides. (`anchor`): 1 min. 0:01 -> 0:02.
3. Running order (`agenda`): 1.5 min. 0:02 -> 0:03.5.
4. Seven components. Today we use five. (`recap-components`): 3 min. 0:03.5 -> 0:06.5.
5. From an estimate photo to a claim (`recap-case1`): 2.5 min. 0:06.5 -> 0:09.
6. One app, one AI flow, one trust pattern (`today`): 1 min, introduces the build reference PDF. 0:09 -> 0:10.

### Data model (0:10 to 0:30)

7. Data model (`d-data`): 0.5 min. 0:10 -> 0:10.5.
8. Step 1 · Eight tables from one script (`step1`): 7.5 min, live, PDF p. 2. 0:10.5 -> 0:18.
9. Person, policy, car, estimate, claim (`mindmap`): 4 min. 0:18 -> 0:22.
10. Three tables lit, on the shared core (`eer`): 4 min, `eer-week2.png`. 0:22 -> 0:26.
11. Step 2 · One row per estimate, three jobs (`step2`): 4 min, live, PDF p. 6. 0:26 -> 0:30.

### Core app (0:30 to 1:15)

12. Core app (`d-core`): 0.5 min. 0:30 -> 0:30.5.
13. Step 3 · One wizard, seven pages, no code (`step3`): 19.5 min, live, PDF p. 7. 0:30.5 -> 0:50.
14. Step 4 · Customer 360 is a few queries (`step4`): 13 min, live, PDF p. 15. 0:50 -> 1:03.
15. One customer, one screen (`shot-c360`): 7 min, screenshot, PDF p. 18. 1:03 -> 1:10.
16. Your questions, or try the search (`spare`): 5 min, buffer. 1:10 -> 1:15.

### Break

17. Back at T + 15 (`break1`): 15 min. 1:15 -> 1:30.

### Case 1a · Upload and AI extract (1:30 to 2:05)

18. Upload and AI extract (`d-extract`): 0.5 min. 1:30 -> 1:30.5.
19. Step 5 · The image goes with the prompt (`step5`): 3.5 min, live, PDF p. 19. 1:30.5 -> 1:34.
20. Step 6 · The file waits in a temporary table (`step6`): 15 min, live, PDF p. 20. 1:34 -> 1:49.
21. Step 7 · Two processes, one button (`step7`): 8 min, live, PDF p. 24. 1:49 -> 1:57.
22. Step 8 · Upload E01. Click once. Wait. (`step8`): 4 min, live, PDF p. 27. 1:57 -> 2:01.
23. Read from a picture in a few seconds (`json-e01`): 4 min, rehearsal JSON, PDF p. 30. 2:01 -> 2:05.

### Break

24. Back at T + 10 (`break2`): 10 min. 2:05 -> 2:15.

### Case 1b · Checks, approval, claim (2:15 to 3:05)

25. Checks, approval, claim (`d-check`): 0.5 min. 2:15 -> 2:15.5.
26. Step 9 · Four checks. One failure sends it to a person. (`step9`): 3.5 min, live, PDF p. 31. 2:15.5 -> 2:19.
27. Step 10 · Same code, no screen (`step10`): 5 min, live, PDF p. 32. 2:19 -> 2:24.
28. Step 11 · Read, check, and only then claim (`step11`): 4 min, live, PDF p. 35. 2:24 -> 2:28.
29. Step 12 · An approval, built into APEX (`step12`): 12 min, live, PDF p. 37. 2:28 -> 2:40.
30. Step 13 · If a check failed, a person gets a task (`step13`): 5 min, live, PDF p. 44. 2:40 -> 2:45.
31. Which becomes a claim right away? (`predict`): 2 min, show of hands. 2:45 -> 2:47.
32. Step 14 · An inbox, then E02 and E03 (`step14`): 7 min, live, PDF p. 46. 2:47 -> 2:54.
33. 93% sure. One SUM said no. (`shot-e03`): 1 min, screenshot, PDF p. 48. 2:54 -> 2:55.
34. Meme: based on the E03 test (`meme-e03`): 1 min. 2:55 -> 2:56.
35. Three estimates, three claims (`shot-claims`): 1 min, screenshot, PDF p. 53. 2:56 -> 2:57.
36. 12 of 12 as expected (`results`): 2 min. 2:57 -> 2:59.
37. Meme: based on the E08 test (`meme-score`): 1 min. 2:59 -> 3:00.
38. Case 1 in three sentences (`anchors`): 2 min. 3:00 -> 3:02.
39. Before this goes to production (`production`): 3 min. 3:02 -> 3:05.

### Q&A (3:05 to 3:30)

40. Questions (`qa`): 10 min, FAQ answers in the notes. 3:05 -> 3:15.
41. Break-the-AI challenge (`challenge`): 10 min, build guide step 16. 3:15 -> 3:25.
42. The caller asks about today's claims (`next-week`): 3 min. 3:25 -> 3:28.
43. Thank you (`closing`): 2 min. 3:28 -> 3:30. END at 3:30 (210 min).

## Live cues and expected results

| Clock  | Slide | Step                              | Expected (rehearsal 30 Nov)                              | Fallback                                        |
|--------|-------|-----------------------------------|----------------------------------------------------------|-------------------------------------------------|
| 0:10.5 | 8     | Run 00_schema, 01_seed_data       | 16 and 136 statements, 0 errors                          | 99_drop_schema, run both again                  |
| 0:30.5 | 13    | Create App wizard                 | Pages 1 to 10, Customer 360 = page 8                     | Import stage-1                                  |
| 0:50   | 14    | Vehicles and Claims regions       | Kasun Ranasinghe: LSL-10160, LSM-20007, WP CAB-4521      | Import stage-2                                  |
| 1:30.5 | 19    | Compile extract_estimate          | Procedure created                                        | Paste again                                     |
| 1:34   | 20    | Page 20 Upload Estimate           | P20_FILE, P20_ESTIMATE_ID, UPLOAD                        | Import stage-3                                  |
| 1:49   | 21    | Save and read processes           | Two processes in order                                   | Import stage-4                                  |
| 1:57   | 22    | Upload E01 once                   | DULANJANA AUTO WORKS, .97                                | Data reset; truth-file update if the AI is down |
| 2:15.5 | 26    | Compile checks and claim gate     | Procedure created, Function created                      |                                                 |
| 2:19   | 27    | Check E01 from SQL                | CLM-26-0011, AUTO_OK                                     | Data reset, upload E01 again                    |
| 2:24   | 28    | Page calls read, check, claim     | Validation successful                                    | Import stage-5                                  |
| 2:28   | 29    | Task Definition Estimate Review   | Approved (10), Rejected (20)                             | Import stage-6, skip to step 14                 |
| 2:40   | 30    | Send to review                    | Three processes in order                                 | Import stage-6                                  |
| 2:47   | 32    | Page 30, upload E02, E03, approve | CLM-26-0012; E03 NEEDS_REVIEW; approve gives CLM-26-0013 | See slide 32 notes                              |
| 3:15   | 41    | Render and upload E13             | Depends on the room's change                             | Upload E08 or E09                               |

Never upload E01 a second time without the data reset (`00-start-here/checkpoints.md`): the claim numbers must be CLM-26-0011, 0012, 0013 for Week 3.

## Screenshots

The four screenshot slides use cropped copies in `03-week2/deck-source/img/`, made from `99-presenter/build-reference/shots/` (s04c, s14c, s15b). The crops leave out the account email, schema name and App ID. The rehearsal-screenshot exception in `CLAUDE.md` covers `99-presenter/build-reference/`
only, so the deck does not carry those details. Slide 23 shows the E01 JSON as text, copied from shot s08c, because the screenshot text is too small to read.

## Open items

1. **Clock run (1 Dec):** the build guide times come from a run by an assistant, not at presenter speed. Steps 3 and 12 to 14 are the tightest. If a block runs over, cut the spare slide (16) first, then shorten the mind map and EER slides.
2. **Break-the-AI render** (slide 41): not yet rehearsed on the presenter laptop with the Caveat font. Fallback is E08 or E09.
3. **Closing slide links:** the 26.2 deep links for APEX_AI.GENERATE and "Creating a Task Definition" were not opened from this session. Paste the exact URLs before sending the follow-up email.
4. **Fonts:** the .pptx uses Syne and DM Sans (installed per user on this PC) and Consolas for code. Install Syne and DM Sans on any other presenting laptop, or export to PDF on this PC beforehand.

## UNVERIFIED points (in speaker notes, not on slides as facts)

- That an AI failure mid-submit rolls back the new estimate row in every case (`00-start-here/apex-faq.md`).
- The full list of task history views in 26.2.
- Creating tasks from an APEX Automation.
- The Workflow description (Task Definition or Workflow question): read the Workflows chapter before going deeper.
- The E13 render on the presenter laptop (Caveat font path, timing).
