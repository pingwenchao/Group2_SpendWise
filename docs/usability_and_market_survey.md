# SpendWise | Student usability and market study

**SSW3401 Group 2 · Issue #7 · MA LINGXIANG · Week 13 fieldwork / Week 14 review**

**Status — ready for fieldwork.** Blank cells mean no observation. Collect at least five independent sessions with university students outside Group 2 before reporting results. Invite students who manage a monthly allowance in Malaysia, including club treasurers where possible. Record recruitment channel, dates, build SHA, Android version and screen size for each test round. Keep the working copy private. Only include anonymised findings in the report.

## Consent and setup

Read aloud before starting.

> We are testing SpendWise for a university project. This takes around 12 minutes. We are testing the app, so mistakes help us. You can skip a question or stop at any time. We record an anonymous code, task outcomes, times, ratings and brief observations for our course report. We use a test account, invented amounts and a paper prop. Please do not enter your own email, passwords, bank details, balances or receipts. No payment is taken. We do not record faces, voices or screens. May we proceed?

- Record verbal consent under P1–P5, then P6 onward. Stop if declined. Keep no name-to-code key. Delete a withdrawn session before aggregation and discard working notes after grading.
- Use the integrated Android build, a clean test profile for each session, a team-controlled disposable email, a mock receipt reading **Club Lunch RM 12.00** and a device with rotation enabled. Keep thumbnail sync off. Reset the app, test account and exported files between sessions.
- Give only the participant prompts. Start timing when the prompt ends. Stop on completion, abandonment or 180 seconds. After a stall, offer one neutral hint and record it. After each task ask **“How easy was that task?”** (1 very difficult, 2 difficult, 3 neutral, 4 easy, 5 very easy).
- If an earlier task fails, restore the stated starting data outside the timer. Mark unavailable integrations as blocked. Run the five-question survey after the tasks and note that seeing the demo may affect price responses.

## Part A — Observed tasks (Rubric B)

| ID | Read to the participant | Observer checks |
| --- | --- | --- |
| T1 | Register with the supplied account. Set this month's overall budget to RM 100 and Food to RM 20. Reopen the budgets. | Both values persist under the correct month. The overall and Food limits are distinct. |
| T2 | Save a Food expense of RM 12 with the note “Club Lunch”. Photograph the mock receipt and find it again. | Permission appears on demand. One expense, correct note, readable preview and RM 8 left for Food. Record any gallery or manual fallback separately. |
| T3 | Find “Club Lunch” in History. Correct it to RM 14, check the saved amount, then delete it. | Search finds the right item. Editing updates the same item. After the undo window, it stays deleted and Food spend is RM 0. |
| T4 | Compare both Pro prices. Try Pro and record Food expenses of RM 16 and then RM 4. Explain what changed after each save. Export this month's PDF and CSV. Close each share sheet without sending anything. | No checkout. Food shows Near Limit at 80% and Over Budget at 100%, once each. Overall stays at 20%. Both share sheets open with the correct month and extension. |
| T5 | Switch to dark mode, rotate to landscape, check the Food budget, then return to portrait. | Labels remain readable, controls reachable, totals unchanged and theme retained. Record clipping, lost state or crashes. |

**Record one cell per task** as outcome / seconds / ease. Use **S** for independent success, **H** for success with help, **F** for failure or timeout, **B** for blocked and **–** for skipped. Record elapsed time for failed attempts. Leave unavailable ratings blank. Add rows for additional participants.

| Code | Consent | T1 | T2 | T3 | T4 | T5 | Observed difficulty or hint |
| --- | --- | --- | --- | --- | --- | --- | --- |
| P1 | | | | | | | |
| P2 | | | | | | | |
| P3 | | | | | | | |
| P4 | | | | | | | |
| P5 | | | | | | | |

For each task, report independent success as S / (S + H + F), plus separate counts of H, B and skipped sessions. Report median seconds for successful attempts (S + H) and median ease across available ratings, each with its own sample size. Use “insufficient data” for zero denominators.

| Task | Independent / attempted | Helped | Blocked / skipped | Median seconds (n) | Median ease (n) |
| --- | --- | --- | --- | --- | --- |
| T1 | | | | | |
| T2 | | | | | |
| T3 | | | | | |
| T4 | | | | | |
| T5 | | | | | |

### Findings, changes and retest

Prioritise lost records, incorrect totals and blocked tasks. Describe what participants did before proposing a cause. Repeat the same prompt and starting data after a fix. Report unresolved issues too.

| Task and codes | Observation and frequency | Impact | Change and owner | Issue or commit | Retest build and outcome |
| --- | --- | --- | --- | --- | --- |
| | | | | | |
| | | | | | |
| | | | | | |

**Separate team checks after integration.** On Free, confirm that saving at 80% shows no Pro modal. On Pro, with RM 100 limits for both overall and Food, move from RM 79 to RM 80, then RM 90, then RM 100. Expect one combined alert, silence, then one combined alert. Check a direct jump from RM 79 to RM 101. Verify RM 20 added to an RM 80/100 savings goal shows Reached. Inspect exported test files locally for correct totals and no receipt images. Record these checks separately from participant observations.

## Part B — One-minute student survey (Rubric D)

Choose one answer per question. You may skip any item. SpendWise Free includes offline tracking, categories, budgets, history, basic charts and local camera receipts. Pro adds the options in Q4. No bank connection is required.

1. **Which payment channel do you use most often on campus?** A DuitNow QR · B Touch 'n Go eWallet · C debit or credit card · D cash · E other. If methods overlap, choose the one you normally name.
2. **What is your biggest difficulty tracking spending?** A forgetting small purchases · B payments spread across apps · C lost receipts · D noticing overspending too late · E other · F no difficulty.
3. **How concerned would you be about linking a bank account to a budgeting app?** 1 not at all · 2 slightly · 3 moderately · 4 very · 5 extremely.
4. **Which one Pro feature would be most valuable to you?** A cloud backup and device sync · B optional receipt thumbnail sync · C instant 80% and 100% alerts · D monthly PDF and CSV exports · E savings goals and top-ups · F none.
5. **How likely would you be to pay RM 5.90 per month for Pro if Free remained available?** 1 definitely would not · 2 unlikely · 3 unsure · 4 likely · 5 definitely would.

| Code | Q1 channel | Q2 difficulty | Q3 concern | Q4 feature | Q5 willingness |
| --- | --- | --- | --- | --- | --- |
| P1 | | | | | |
| P2 | | | | | |
| P3 | | | | | |
| P4 | | | | | |
| P5 | | | | | |

### Report summary

Count valid responses separately for each question. Show ties, skipped items and raw counts alongside percentages. Keep the five-point distributions, including negative responses.

| Item | Valid n / skipped | Counts in option order | Report this result | Decision to review |
| --- | --- | --- | --- | --- |
| Q1 | | A__ B__ C__ D__ E__ | Leading channel and count | Which payment example to use at orientation |
| Q2 | | A__ B__ C__ D__ E__ F__ | Most common difficulty and count | Which workflow to simplify |
| Q3 | | 1__ 2__ 3__ 4__ 5__ | Ratings 4–5 / valid n | How prominently to explain bank-free entry |
| Q4 | | A__ B__ C__ D__ E__ F__ | Top feature and count, including “none” | Which benefit to demonstrate first |
| Q5 | | 1__ 2__ 3__ 4__ 5__ | Ratings 4–5 / valid n and median | Whether the monthly price deserves a larger trial |

**Report paragraph to complete after testing**

> We recruited ___ students outside Group 2 through ___ on ___. On build ___, ___ of ___ independently completed T4. We observed ___, changed ___ and found ___ on retest. The leading difficulty was ___ (___/___). The most selected Pro benefit was ___ (___/___). At RM 5.90 per month, ___/___ rated willingness 4 or 5. This small convenience sample measures stated interest after a demo. Actual purchases and annual-plan demand remain untested.

### Week 14 business case

- **Customer and gap.** Test whether students paying across several channels value manual MYR entry without a bank login. Compare the proposal's reference workflows in Money Lover (wallets and reminders), Wallet by BudgetBakers (bank sync and reports) and Monefy (quick entry). Check current Malaysian versions, dates and free-tier limits before claiming any competitor lacks a feature. Demonstrate a campus purchase, local receipt and club claim in one flow.
- **Value and pricing.** Free keeps all five core functions, offline SQLite, receipts and basic charts. Pro adds Firebase backup and sync, optional receipt thumbnails under 150 KB, threshold alerts, exports and goals. Twelve monthly payments cost RM 70.80. Annual billing at RM 49.90 saves RM 20.90 (29.52%, rounded to 30%). The switch demonstrates access without charging anyone.
- **Feasibility.** Local originals and opt-in thumbnails limit cloud use. A small pilot could have near-zero hosting charges within Firebase Spark allowances. Monitor reads, writes and storage. Allow for support, distribution and payment fees before estimating profit. Ten monthly subscribers would generate RM 59 gross per month, a scenario only.
- **Pilot and risks.** Invite UPM student clubs and orientation groups to try receipt-backed claims. Measure repeat use after one week, failed syncs and completed exports. Review privacy concerns and conflicts between offline edits before expanding. Use Q4 and Q5 to decide whether to revise the offer or run a larger pricing trial.
