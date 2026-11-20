# CPSC 1710 AI consultation — November 19, 2026

**Subsequent user decision (November 19):** the user rejected the opening-only classifier and approved the revised question: **“Can a classifier identify which model commands a force from its decision patterns across matched simulation runs?”** The current plan uses repeated matched runs against a fixed scripted opponent, accelerated collection, and decision windows across run phases, with grouped run/condition holdouts and whole-run evaluation. The first-five-decisions recommendation below is historical and superseded. Read [the current agreed design](school-project.md#current-agreed-research-design--november-19-2026) before implementing collection or training. This update does not authorize API spending.

## Provenance and scope of consultation

At Andrew's explicit request, the principal consulted **GPT-6.2-astra with high reasoning effort** in a separate model session within this workspace. This was not a chat on an external website. The consultant received a self-contained summary of all proposal answers, personal motivation, deadlines and effort estimates, completed simulation work, logging/data artifacts, earlier advice, known limitations and authorization constraints. The consultant and principal inspected the historical archive read-only. No classifier was trained, no new battles or paid commander calls were run, and no gameplay implementation was changed for this consultation.

The repository had advanced in another session since this chat's wall handoff. The consultant identified the current save-33/build-tabs/aircraft handoff and corrected the outdated gameplay backlog in the initial briefing. This research advice does not replace that implementation handoff or authorize any spending. The proposal due date is November 19, 2026, end of day; presentations are December 8/10 and final report/code December 11.

## Condensed discussion record

These are summaries, not a verbatim transcript of every message.

1. **Initial critique:** the consultant recommended a bounded question about attribution from early order patterns, a descriptive/pipeline floor, a baseline plus small neural-network target, and an optional replay demonstration. One historical battle is not an independent training/test corpus. Scripted control should be a descriptive reference rather than an additional classifier class unless there is a clear reason and data for it.
2. **Principal's challenge:** six side-swapped seed pairs would produce only 24 controller-game examples; eight test examples from two seeds cannot substantiate strong generalization. Require complete paired blocks in a single split, no side/model leakage, no error sentinels disguised as no-order behavior, no hidden paid-run assumption, and a usable no-new-data fallback. Do not silently cancel current gameplay work; freeze a separate research snapshot only when starting a controlled experiment. Start writing during preprocessing, not after presentations.
3. **Consultant's refinement:** use counts per eligible response opportunity rather than redundant order counts/shares, plus genuine no-order fraction. Verified actual examples: red decision 0 has five `build_unit` orders and one `launch_uav`; blue decision 2 has genuine empty orders. Pin the first five eligible responses as the primary sample; acknowledge that this covers openings only. Different seeds must create materially different openings. Keep both games of a side-swapped seed pair and both players in the same partition. Fit preprocessing transforms on training data only.
4. **Agreement:** failed responses are not zeros. Report incomplete games and exclude incomplete seed-pair blocks from primary balanced comparisons under a rule declared before collection; disclose attrition and possible bias. Use historical data for audited schema development and descriptive analysis, not a claim about generalization. A small MLP failing to beat a linear baseline is an informative result. No architecture search, image model or operational military-effectiveness claim is required. Roughly 20 additional hours is a proposed planning assumption, not Andrew's confirmed availability. Instructor requirements and any new-run budget remain unknown.

## Final consultant response

The response below is reproduced from the consultant, with Markdown formatting preserved.

**November 19, 2026 · CPSC 1710 project consultation**

Andrew, I recommend organizing your proposal around one question you can explain and test: **Can the first five decisions of a commander in an unseen simulation match help identify which of two fixed API model configurations produced them?** The question gives the simulation a clear role, makes preprocessing a substantive part of your individual work, and leaves room to learn neural-network training even if a simpler method performs better. The proposal is due today. You can commit to analyzing the existing data and describe new model calls as conditional on time and an approved budget.

### What the existing battle can tell you

The archive contains 372 records from one Haiku-versus-GPT match. Haiku controlled red throughout and GPT controlled blue throughout. The archived build predates faction-parity changes, the original system prompt was not preserved, and the game stopped at a request-count limit without a terminal result. You can report differences between the orders issued by those two sides in that session. A random split of the 372 rows would put decisions from the same unfolding game into both training and testing. It could yield an impressive score while leaving your research question unanswered.

Two actual records make the preprocessing problem tangible. Red’s decision 0 contains five `build_unit` orders and one `launch_uav` order. Blue’s decision 2 contains an empty order list and an annotation explaining that it elected to issue no new order. That blue decision is a genuine observation of behavior. The budget-limit record also merits an entry in your audit, with a different treatment because the commander had no opportunity to respond. This distinction is something you can demonstrate directly in class.

### What to promise

- **Floor.** Produce a reproducible conversion from raw decisions to a numeric table and a CPU tensor. Trace the two examples above by hand, account for excluded records, and describe the historical match with explicit denominators. Include an observed scripted comparison if you locate a comparable existing trace or later run a separately authorized, fee-free scripted session. If neither is available, illustrate the scripted rule and identify the observed scripted comparison as outstanding.
- **Conditional target.** On fresh, controlled matches, compare a regularized logistic regression with a neural network containing one small hidden layer. Give them identical inputs and the same held-out games. A result showing that the network offers no advantage is a successful experiment. The learning comes from being able to explain the input, prediction, loss, and evaluation.
- **Stretch.** If the offline experiment works and time remains, demonstrate the saved classifier on a previously unseen replay, revealing its prediction after the fifth eligible response. Images, transformers, multimodal inputs, and a third scripted class each introduce a different research question. Leave those for subsequent work.

### How to build and evaluate it

Create one row per controller per game from its first five valid responses. For each of a few predefined order families, sum its issued orders and divide by five. Add one column for the fraction of those five responses that issued no orders. This representation handles an all-empty window cleanly. The feature table becomes a `float32` tensor with one row per example and one column per feature. A separate integer vector holds the configuration labels. Beginning with the opening five makes the demonstration inexpensive and easy to audit. It limits your conclusions to opening behavior.

Keep model names, faction, IDs, filenames, provider text, costs, latency, and privileged world snapshots out of the features. Use annotations to check your interpretation of a record. Report timeouts, repairs, and execution failures separately. A model can issue an order that the game rejects, and an accepted order can still fail to complete. Your chosen question concerns the orders issued.

For any fresh collection, record the game revision, balance, prompt, exact model configuration, scenario, and stopping rules. For each seed, play two games and swap the models’ sides. Keep both players and both games from that seed together when assigning training and testing data. Verify that different seeds actually produce different openings. If a side fails to reach five valid responses before the preset stop, report the reason and reserve complete seed pairs for the primary balanced comparison. Freeze a research copy of the game for this experiment while ordinary development continues separately.

Six seed pairs illustrate the scale of the problem. Twelve complete games would produce 24 controller-game examples. Reserving two seed pairs yields eight test examples from just **two held-out starting conditions**. That is enough to demonstrate an evaluation procedure and far too little for a strong claim about generalization. Report the number correct out of eight, errors by configuration, results for each seed pair, and the 50% constant-prediction baseline for this balanced design. No paid runs have been authorized. The historical analysis remains deliverable if that authorization never comes.

### Calendar and agreement

| Date | Finish line |
|---|---|
| **Nov 19** | Submit the 2–3 page proposal with the existing evidence, conditional experiment, and an honest account of AI assistance. |
| **Nov 20–25** | Audit the archive, reproduce the two worked examples, build the table and tensor, and begin the methods section. |
| **Nov 26–Dec 1** | Collect the controlled corpus only if time and cost are approved. Otherwise finish the descriptive analysis. |
| **Dec 2–5** | Run the baseline and small network if eligible data exist. Write results and limitations as you go. |
| **Dec 6–11** | Rehearse by Dec 7 for the Dec 8/10 presentation dates. Submit report and code Dec 11. |

The principal and consultant agree on this scope. Roughly 20 additional active hours is a planning assumption for you to check against your schedule. Confirm whether the instructor requires a trained network, and verify any background novelty claim against primary sources before submitting it. Your motivation can remain the delegation of decisions to algorithms. The experiment measures attribution within a particular simulator. Judging decision quality or real-world military effectiveness would require different evidence.

## Evidence and remaining limits

Historical source: `outputs/commander-decision-data-live-1794845953-10300.zip`, particularly its README and `raw/decisions.jsonl`. The archive's recorded matchup is red `anthropic/claude-haiku-5.5` versus blue `openai/gpt-5.4-mini` via OpenRouter. Its save version is 22. These are historical provenance values, not claims about current provider offerings. Privileged `raw/evaluation.jsonl` records were not commander observations and must not enter the proposed feature table.

No external literature review was performed in this consultation. The draft novelty claim remains unverified. This is an agreed recommendation from AI consultation, not instructor approval, a completed experiment, a promised accuracy level or approval of future API spending.
