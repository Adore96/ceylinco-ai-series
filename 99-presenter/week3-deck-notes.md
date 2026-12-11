# Week 3 deck: companion notes

Deck: `04-week3/week3-deck.pptx` (PowerPoint, editable). Source: `04-week3/deck-source/` (one HTML file per slide, speaker notes in `<aside>`, `deck.css` copied from Week 2). Rebuild from PowerShell (the Bash sandbox blocks headless Edge):

```powershell
python 99-presenter/deck-tools/build_deck.py --source 04-week3/deck-source --out 04-week3/week3-deck.pptx --fonts "$env:LOCALAPPDATA\Microsoft\Windows\Fonts"
```

Session: Wednesday 16 December 2026, 210 minutes. 50 slides. Each slide's notes hold the timing checkpoint, what to say, full clicks or code, the expected result, the fallback and the transition.

Sources: `04-week3/week3-build-guide.md` (the 14-step script; the deck follows its clock), `04-week3/week3-results.md` (all numbers on the slides), `04-week3/week3-production-notes.md` (production block), `04-week3/week3-embeddings-setup.md`, `04-week3/week3-build-reference.pdf` (page numbers in the footers), `04-week3/sql/01` to `12`. All data synthetic (Lanka Shield Assurance).

**Design choice:** same as Week 2. The deck gives the overview and the reason; the PDF carries the clicks. The first 10 minutes walk the whole case (flow, components, what you leave with) before any APEX work. Each build step then has one slide with the reason, 3 to 5 short clicks and the expected result, and its footer names the build reference page.

**No builder screenshots in this deck.** They show the rehearsal workspace; they stay in the PDF only.

## Check before Wednesday

- **Meme slide 17 (`meme-026`) is a sample.** Approve it, change it or delete it from `deck.json`. It uses the real CALL-026 result from 11 Dec.
- Step 4, 12 and 14 slides say "UNVERIFIED: built, not run" in the notes. Rehearse them and remove the line.
- The cost slide's Claude price is from a pricing table cached 3 Nov 2026, and the model behind the `claude` service is UNVERIFIED. Confirm both before quoting.
- The challenge slide's four cases are untested. The notes say so; predict with the room, then run.

## Block timings (sum 210)

| Block                        | Minutes | Ends at | Build guide steps | Anchor                                                                 |
|------------------------------|---------|---------|-------------------|------------------------------------------------------------------------|
| Recap and overview           | 10      | 0:10    | slides only       | The AI drafts. SQL rules decide who sends it.                          |
| Triage                       | 15      | 0:25    | 1, 2              | The AI is a second pair of ears, not the first.                        |
| Intent                       | 25      | 0:50    | 3, 4              | The model proposes a label. A CHECK constraint decides if it is one.   |
| Break                        | 15      | 1:05    |                   |                                                                        |
| Tools and AI agent           | 40      | 1:45    | 5, 6, 7           | The AI never touches a table. It calls a function we wrote.            |
| RAG knowledge base           | 45      | 2:30    | 8 to 12           | RAG is a search query before the answer.                               |
| Break                        | 10      | 2:40    |                   |                                                                        |
| Reply and end-to-end run     | 20      | 3:00    | 13, 14            | The AI drafts. SQL rules decide who sends it.                          |
| Production                   | 15      | 3:15    | slides only       | The demo is the logic. Production adds the phone, the logs and the bill. |
| Q&A, challenge, series wrap  | 15      | 3:30    |                   |                                                                        |
| **Total**                    | **210** |         |                   |                                                                        |

## Slide list (time per slide and clock checkpoint)

### Opening and recap of Week 2, overview of Case 2 (10 min)

1. AI in Oracle APEX (`cover`): 1 min (block Recap 10 min starts). Checkpoint 0:00 -> 0:01.
2. The AI drafts. SQL rules decide who sends it. (`anchor`): 1 min. Checkpoint 0:01 -> 0:02.
3. Running order (`agenda`): 1.5 min. Checkpoint 0:02 -> 0:03.5.
4. Last week’s claims are today’s calls (`recap-week2`): 2 min. Checkpoint 0:03.5 -> 0:05.5.
5. From a phone call to a reply (`case2-flow`): 2.5 min. Checkpoint 0:05.5 -> 0:08.
6. Seven components. Today the last two join. (`components`): 1 min. Checkpoint 0:08 -> 0:09.
7. Classify, look up, answer, decide (`today`): 1 min. Checkpoint 0:09 -> 0:10. END OF RECAP at 0:10.

### Block 2, Triage (15 min)

8. Triage (`d-triage`): 0.5 min. Checkpoint 0:10 -> 0:10.5. Block runs to 0:25.
9. Person, policy, claim, then a phone call (`mindmap`): 1 min. Checkpoint 0:10.5 -> 0:11.5.
10. Three tables lit, on the shared core (`eer`): 1.5 min. Checkpoint 0:11.5 -> 0:13.
11. Thirty calls, six documents, two scripts (`step1`): 4 min (live). Checkpoint 0:13 -> 0:17. Build guide step 1.
12. Bot or specialist? (`call-026`): 2 min. Checkpoint 0:17 -> 0:19.
13. A second pair of ears (`step2`): 6 min (live). Checkpoint 0:19 -> 0:25. END OF TRIAGE at 0:25. Build guide step 2.

### Block 3, Intent (25 min)

14. Intent (`d-intent`): 0.5 min. Checkpoint 0:25 -> 0:25.5. Block runs to 0:50.
15. Four labels, one CHECK constraint (`step3`): 9.5 min (live). Checkpoint 0:25.5 -> 0:35. Build guide step 3.
16. A report and a form, from a wizard (`step4`): 13 min (live). Checkpoint 0:35 -> 0:48. Build guide step 4.
17. The AI is a second pair of ears, not the first (`meme-026`): 2 min. Checkpoint 0:48 -> 0:50. END OF INTENT at 0:50.

### Break (15 min)

18. Back at T + 15 (`break1`): 15 min break. Checkpoint 0:50 -> 1:05.

### Block 4, Tools and AI agent (40 min)

19. Tools and the AI agent (`d-tools`): 0.5 min. Checkpoint 1:05 -> 1:05.5. Block runs to 1:45.
20. The model asks. Our code answers. (`tool-idea`): 3.5 min. Checkpoint 1:05.5 -> 1:09.
21. Two functions the AI may call (`step5`): 8 min (live). Checkpoint 1:09 -> 1:17. Build guide step 5.
22. The same code as a REST API (`step6`): 8 min (live). Checkpoint 1:17 -> 1:25. Build guide step 6.
23. An agent: a prompt plus tools you approve (`step7`): 18 min (live). Checkpoint 1:25 -> 1:43. Build guide step 7.
24. An agent for people, PL/SQL for batches (`two-ways`): 2 min. Checkpoint 1:43 -> 1:45. END OF TOOLS at 1:45.

### Block 5, RAG knowledge base (45 min)

25. The knowledge base (`d-rag`): 0.5 min. Checkpoint 1:45 -> 1:45.5. Block runs to 2:30.
26. Find the right rows, then write (`rag-idea`): 3.5 min. Checkpoint 1:45.5 -> 1:49.
27. Cut the documents before you search them (`step8`): 5 min (live). Checkpoint 1:49 -> 1:54. Build guide step 8.
28. Meaning becomes numbers you can sort by (`step9`): 5 min (live). Checkpoint 1:54 -> 1:59. Build guide step 9.
29. Similarity search is ORDER BY distance (`step10`): 8 min (live). Checkpoint 1:59 -> 2:07. Build guide step 10.
30. The line sits at 0.35 (`distances`): 4 min. Checkpoint 2:07 -> 2:11.
31. No rows, no answer (`step11`): 9 min (live). Checkpoint 2:11 -> 2:20. Build guide step 11.
32. A question page and a chat button (`step12`): 10 min (live). Checkpoint 2:20 -> 2:30. END OF RAG at 2:30. Build guide step 12.

### Break (10 min)

33. Back at T + 10 (`break2`): 10 min break. Checkpoint 2:30 -> 2:40.

### Block 6, Reply and end-to-end run (20 min)

34. Reply and decide (`d-reply`): 0.5 min. Checkpoint 2:40 -> 2:40.5. Block runs to 3:00.
35. Seven rules decide (`rules`): 2.5 min. Checkpoint 2:40.5 -> 2:43.
36. Sent, or a person? (`predict-013`): 1 min. Checkpoint 2:43 -> 2:44.
37. One draft per call, then the rules (`step13`): 7 min (live). Checkpoint 2:44 -> 2:51. Build guide step 13.
38. One sent, one handed over (`replies`): 2 min. Checkpoint 2:51 -> 2:53.
39. Thirty calls, end to end (`results`): 3 min. Checkpoint 2:53 -> 2:56.
40. One click runs the whole chain (`step14`): 4 min (live). Checkpoint 2:56 -> 3:00. END OF REPLY at 3:00. Build guide step 14.

### Block 7, Production (15 min)

41. On your own Oracle (`d-prod`): 0.5 min. Checkpoint 3:00 -> 3:00.5. Block runs to 3:15. Slides only.
42. The database only ever sees text (`voice`): 4 min. Checkpoint 3:00.5 -> 3:04.5.
43. Log every decision. Cap every loop. (`logs-limits`): 3.5 min. Checkpoint 3:04.5 -> 3:08.
44. About five rupees of AI per call (`cost`): 3.5 min. Checkpoint 3:08 -> 3:11.5.
45. What Autonomous Database adds (`autonomous`): 3.5 min. Checkpoint 3:11.5 -> 3:15. END OF PRODUCTION at 3:15.

### Block 8, Q&A, challenge and series wrap (15 min)

46. The AI never touches a table. (`anchors`): 1 min. Checkpoint 3:15 -> 3:16.
47. Questions (`qa`): 5 min. Checkpoint 3:16 -> 3:21.
48. Write a call. Does a rule catch it? (`challenge`): 4 min. Checkpoint 3:21 -> 3:25.
49. Three weeks, three sentences (`series`): 3 min. Checkpoint 3:25 -> 3:28.
50. Thank you (`closing`): 2 min. Checkpoint 3:28 -> 3:30. END at 3:30.
