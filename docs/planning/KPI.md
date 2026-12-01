# Scavenger · KPI framework

**Version:** Draft v0.1  
**Status:** Pending Founder Review  
**Document owner:** Xinchen (RSlover521), CTO  
**Purpose:** Measure readiness, player outcomes and available business funds. [Game design](GDD.md) · [Delivery owners](DRI.md).

**Contents** · [Measurement contract](#measurement-contract) · [Metric dictionary](#metric-dictionary) · [Founder scorecard](#founder-scorecard) · [Gate evaluation](#gate-evaluation) · [Outstanding decisions](#outstanding-decisions)

**Revision history** · 2026-12-01 · Initial audit of `28cc8d0` and incorporation of the November 30 founder amendment.


## Measurement contract

All targets are provisional internal planning assumptions. Triples show minimum / target / stretch. Collect a baseline from the first complete eligible window in the named source. TBD means no measured value for that population. Sources below specify the required evidence, including instrumentation still to be built under SYS-017. Keep internal fixtures, voluntary alpha, public beta and public launch in separate cohorts. Track build and platform, use UTC and publish counts beside percentages. Zero denominator or missing telemetry yields insufficient evidence.

Proposed sampling rules: development and financial counts use every applicable record. Inspect every critical scenario on each release candidate. For behavioral rates require 100 eligible players per cohort or reported segment, for reliability rates 1,000 sessions or requests, and for feedback 30 distinct respondents. For duration and rounds use at least 100 closed sessions. Use point estimates with 95% Wilson intervals for proportions. Pool comparable consecutive weeks if needed and show uncertainty near a threshold. For performance, capture at least three representative full rounds per device/load case including a full four-player round and waiting clients. Small internal runs diagnose problems but cannot establish retention. Acquisition counts are census counts. Commercial ratios require a full month and 100 eligible users, and report payer count. Suppress small identifiable breakdowns.

A session is one player join through leave or documented timeout. Deduplicate event IDs and record incomplete sessions separately. A round start is a server deployment, and a round end is a server-confirmed result. Include early leaves in first-run denominators. A new player first joins the eligible experience that UTC day. Day N retention counts a distinct return on exactly UTC day N after first join. Only include players whose entire day N has elapsed. Report weighted pooled counts alongside first-join week, platform, source and build, and flag beta selection bias. Anonymous survey responses use one invitation per player per wave. Use aggregate Creator Dashboard data when available. Restrict pseudonymous event access, expire raw events on an approved schedule, and exclude names, chat, contact details and external account links.

## Metric dictionary

Development, funnel, reliability and acquisition measures are leading indicators for launch. Cohort retention, settled finances and portfolio outcomes lag. Each section groups measures with a common review window unless a row specifies another period.

### Development

| ID | Metric | Definition | Formula | Data Source | Baseline | Proposed Target | Review Frequency | Owner | Action if Below Target |
|---|---|---|---|---|---|---|---|---|---|
| KPI-001 | Milestone completion | Accepted deliverables in current milestone | accepted / due in milestone | DRI log | TBD | 100% at exit | Per candidate | Xinchen | Reorder blocked dependencies |
| KPI-002 | Approved release requirement completion | Signed P0 plus P1 acceptance on candidate | accepted requirements / approved requirements | Acceptance matrix | TBD | 100% / 100% / 100% | Per candidate | Xinchen | Hold gate and list missing evidence |
| KPI-003 | Known unresolved critical bugs | Open data loss, integrity, crash or core-loop blocker | count open criticals | Triage register | TBD | 0 / 0 / 0 | Per candidate | Xinchen | Stop rollout and assign fix |
| KPI-004 | Regression rate | Previously passing cases that fail on candidate | new failures / rerun prior passes | Test reports | TBD | 0 critical regressions | Per candidate | Xinchen | Reproduce on last good build |
| KPI-005 | Critical test coverage | Critical contracts with executed acceptance tests | covered / enumerated critical contracts | QA matrix | TBD | 100% | Per candidate | Xinchen | Add missing environment or scenario |
| KPI-006 | Defect resolution time | Elapsed time from report to verified close by severity | median(verified close time − report time) | Issue history | TBD | TBD after alpha | Per candidate | Xinchen | Triage aging open issues separately |


### Technical reliability

| ID | Metric | Definition | Formula | Data Source | Baseline | Proposed Target | Review Frequency | Owner | Action if Below Target |
|---|---|---|---|---|---|---|---|---|---|
| KPI-007 | Crash-free sessions | Eligible sessions free of observed crash | 1 − crashed sessions / sessions with reliable outcome | Platform health and session telemetry | TBD | 98% / 99% / 99.9% | Per candidate | Xinchen | Investigate worst device and unknown exits |
| KPI-008 | Matchmaking success | Eligible queue attempts reaching correct instance with party intact within agreed timeout | successful attempts / eligible attempts | Queue and arrival events | TBD | 95% / 98% / 99.5% | Per candidate | Xinchen | Inspect timeout and split parties |
| KPI-009 | Critical persistence test pass rate | Private-store migration, save, lease, retry and shutdown suite | passed / required scenarios | Published test ledger | TBD | 100% / 100% / 100% | Per candidate | Xinchen | Hold candidate and reconcile records |
| KPI-010 | Server performance | Tail simulation frame time at planned load | p95 frame milliseconds per server load case | Server profiler | TBD | Propose ≤33 ms | Per candidate | Xinchen | Profile spikes and rerun load |
| KPI-011 | Client performance | Tail frame time on minimum supported devices | p95 frame milliseconds per device case | Device profiler | TBD | Propose ≤33 ms | Per candidate | Xinchen | Reduce expensive rendering and retest |
| KPI-012 | Cross-platform compatibility | Required end-to-end flows usable on desktop and mobile | passing device-flow cells / required cells | Hardware matrix | TBD | 100% critical flows | Per candidate | Xinchen | Fix blocked input or layout |


### Acquisition

| ID | Metric | Definition | Formula | Data Source | Baseline | Proposed Target | Review Frequency | Owner | Action if Below Target |
|---|---|---|---|---|---|---|---|---|---|
| KPI-013 | Unique players | Distinct active players in selected wave | distinct eligible joiners | Dashboard | TBD | Establish per-wave trend | Weekly | Ethan | Compare reach by source |
| KPI-014 | New players | First-ever eligible join in week | distinct first joins | Dashboard | TBD | Baseline then agree growth | Weekly | Ethan | Review discovery listing |
| KPI-015 | Daily active users | Distinct players per UTC day | count distinct joiners daily | Dashboard | TBD | 10 / 100 / 1,000 | Weekly | Ethan | Inspect discovery and returns |
| KPI-016 | Monthly active users | Distinct players per calendar month | count distinct joiners monthly | Dashboard | TBD | 100 / 1,000 / 10,000 | Weekly | Ethan | Review acquisition mix |
| KPI-017 | Acquisition sources | Share of attributable first joins including unknown bucket | first joins by source / all first joins | Discovery dashboard | TBD | Baseline per channel | Weekly | Ethan | Improve source attribution |


### Engagement

| ID | Metric | Definition | Formula | Data Source | Baseline | Proposed Target | Review Frequency | Owner | Action if Below Target |
|---|---|---|---|---|---|---|---|---|---|
| KPI-018 | Tutorial completion | First joiners completing original tutorial within 24h, skips retained in denominator | distinct completers / mature first joiners | Tutorial server events | TBD | 65% / 80% / 90% | Weekly | Xinchen | Observe first blocked action |
| KPI-019 | First-round completion | First joiners reaching first deployed round result within 24h, including defeat | distinct first-result players / mature first joiners | Join and result events | TBD | 55% / 70% / 85% | Weekly | Xinchen | Inspect queue and first-map exits |
| KPI-020 | Average session duration | Mean minutes per closed session | sum elapsed minutes / sessions | Session events | TBD | 10 / 20 / 30 min | Weekly | Xinchen | Inspect abandonment by phase |
| KPI-021 | Rounds per session | Deployments per closed session including zero-round joins | deployment count / sessions | Round events | TBD | 1.5 / 2.5 / 4 | Weekly | Xinchen | Inspect wait and replay friction |
| KPI-022 | Returning-player frequency | Active days among returning users per week | sum active days / distinct returning players | Join cohorts | TBD | Baseline then trend | Weekly | Xinchen | Interview willing returners |
| KPI-023 | Extraction completion | Voluntary successful exits among deployments | confirmed extractions / deployments | Service result events | TBD | Baseline per map and difficulty | Weekly | Xinchen | Review exits and loss tuning |
| KPI-024 | Quest completion | Distinct eligible player-goal offers completed in wave | completed pairs / eligible offered pairs | Objectives snapshots | TBD | Baseline per goal | Weekly | Xinchen | Inspect unclear or inaccessible goals |


### Retention

| ID | Metric | Definition | Formula | Data Source | Baseline | Proposed Target | Review Frequency | Owner | Action if Below Target |
|---|---|---|---|---|---|---|---|---|---|
| KPI-025 | Day 1 retention | Exact day 1 return | D1 returners / mature new cohort | Join cohorts | TBD | 15% / 25% / 35% | Weekly | Xinchen | Inspect tutorial and next-run motive |
| KPI-026 | Day 7 retention | Exact day 7 return | D7 returners / mature new cohort | Join cohorts | TBD | 5% / 10% / 15% | Weekly | Xinchen | Review progression pacing |
| KPI-027 | Day 30 retention | Exact day 30 return | D30 returners / mature new cohort | Join cohorts | TBD | 2% / 5% / 10% | Weekly | Xinchen | Review durable demand |
| KPI-028 | Cohort retention | Exact-day return by first-join week and platform | segment day N returners / eligible segment | Join cohorts | TBD | Compare matched cohorts to D1/7/30 tiers | Weekly | Xinchen | Isolate build or channel effects |
| KPI-029 | Player churn | Prior calendar month's active players absent all current month | absent prior players / prior MAU | Dashboard cohorts | TBD | Baseline by cohort | Monthly | Xinchen | Inspect loss of returning players |


### Monetization and funds

| ID | Metric | Definition | Formula | Data Source | Baseline | Proposed Target | Review Frequency | Owner | Action if Below Target |
|---|---|---|---|---|---|---|---|---|---|
| KPI-030 | Paying-player conversion | Distinct purchasers of approved real-money offers among MAU | distinct payers / MAU | Sales and dashboard | TBD | 0.5% / 1.5% / 3% | Monthly | Ethan | Review clarity, value and fairness |
| KPI-031 | Gross platform revenue | Recorded gross sales before deductions, Robux | sum gross sales | Platform sales ledger | TBD | Trend only | Monthly | Ethan | Review catalog and traffic |
| KPI-032 | Average revenue per user | Monthly gross sales in Robux per active player | gross sales / MAU | Sales and dashboard | TBD | Baseline | Monthly | Ethan | Inspect mix and reach |
| KPI-033 | Average revenue per paying user | Monthly gross Robux per payer | gross sales / distinct payers | Sales ledger | TBD | Baseline | Monthly | Ethan | Review purchase mix |
| KPI-034 | Applicable deductions | Actual fees, reversals and withholding by currency | sum itemized deductions per currency | Statements | TBD | 100% reconciled | Monthly | Ethan | Resolve unmatched entries |
| KPI-035 | Eligible payouts | Approved exchange amounts payable in USD, separate from settled cash | sum approved payout notices | DevEx notices | TBD | Reconcile each notice | Monthly | Ethan | Verify eligibility and settlement |
| KPI-036 | Operating expenses | Paid approved business costs in USD | sum receipted costs | Expense ledger | TBD | Within joint budget | Monthly | Ethan | Review discretionary costs |
| KPI-037 | Net available business funds | Cleared spendable USD after obligations | opening free cash + settled net receipts − expenses − required reserves − agreed allocations | Bank and allocation ledger | TBD | $0 / $120 / $500 | Monthly | Ethan | Hold discretionary allocations |
| KPI-038 | Reinvestment capacity | Uncommitted funds after operating buffer | maximum of zero and free funds less additional agreed buffer | Cash plan | TBD | Positive before new spend | Monthly | Ethan | Defer new commitments |


### Community

| ID | Metric | Definition | Formula | Data Source | Baseline | Proposed Target | Review Frequency | Owner | Action if Below Target |
|---|---|---|---|---|---|---|---|---|---|
| KPI-039 | Playtest participation | Voluntary attendance from opt-in invitations | unique attendees / invited volunteers | Aggregate sign-in counts | TBD | Agree wave capacity | Weekly | Ethan | Reschedule or narrow wave |
| KPI-040 | Structured feedback | Completeness of structured feedback per participant | usable forms / attendees | Anonymous survey | TBD | Baseline per wave | Weekly | Ethan | Shorten survey |
| KPI-041 | Positive player feedback | Rating 4 or 5 on consistent five-point overall question | positive / valid distinct respondents | Anonymous survey | TBD | 70% / 80% / 90% | Weekly | Ethan | Review themes and response bias |
| KPI-042 | Reported bugs and resolution | Confirmed unique issues verified fixed per wave | fixed / confirmed reports plus open count | Issue register | TBD | All criticals closed | Weekly | Ethan | Prioritize by impact |
| KPI-043 | Community event participation | Unique participants among exposed eligible players | event joiners / players shown invite | Event counts | TBD | Baseline if scheduled | Weekly | Ethan | Check fit and accessibility |


### Business and release decisions

| ID | Metric | Definition | Formula | Data Source | Baseline | Proposed Target | Review Frequency | Owner | Action if Below Target |
|---|---|---|---|---|---|---|---|---|---|
| KPI-044 | Market demand validation | Waves meeting retention minimum and feedback minimum | qualifying mature waves / eligible waves | Cohort and survey reports | TBD | Propose two consecutive waves | Monthly | Ethan | Review audience and positioning |
| KPI-045 | Net operating result | Monthly settled operating receipts less operating costs in USD | net receipts − operating expenses | Reconciled ledger | TBD | ≥ $0 | Monthly | Ethan | Review costs and viability |
| KPI-046 | Reusable technology adoption | Validated shared modules used by a second product | count modules with two verified production consumers | Repos and acceptance logs | TBD | One when justified | Monthly | Xinchen | Keep single-use code local |
| KPI-047 | Cross-experience efficiency | Hours saved for comparable accepted capability | first implementation hours − second integration hours | Delivery time records | TBD | Positive with equal quality | Monthly | Xinchen | Review abstraction cost |
| KPI-048 | AudioVisualizer funding | Cleared USD jointly earmarked for AudioVisualizer | sum unspent approved allocation from available funds | Allocation ledger | TBD | $120 | Monthly | Ethan | Wait for available net funds |
| KPI-049 | Sustainable founder workload | Workload versus individually agreed capacity | actual hours / available hours per founder | Weekly capacity note | TBD | ≤100% planned capacity | Weekly | Xinchen | Cut scope or pause parallel work |
| KPI-050 | Economy and progression balance | Time to first upgrade and Cash sources vs sinks per difficulty | median rounds to purchase and issued Cash / spent Cash | Server economy events | TBD | Approve bands before beta evaluation | Per candidate | Xinchen | Tune one variable and rerun cohort |
| KPI-051 | Commercial readiness | Rights, pricing, fairness, entitlement and policy checks accepted | accepted / mandatory checks | Offer review file | TBD | 100% | Per candidate | Ethan | Hold offer approval |
| KPI-052 | Marketing readiness | Approved launch listing, assets, audience plan and support route | accepted / four checklist items | Launch packet | TBD | 100% | Per candidate | Ethan | Address missing asset or channel |
| KPI-053 | Founder release approval | Explicit approvals on same candidate and gate record | count founder approvals | Decision log | TBD | 2 of 2 | Per candidate | Ethan | Hold launch |
| KPI-054 | Portfolio expansion readiness | Demand, cash, capacity, reuse and opportunity cost assessed | documented assessments / five | Portfolio review | TBD | 5/5 plus joint decision | At lifecycle review | Ethan | Keep alternative in research |
| KPI-055 | Live save reliability | Server-confirmed durable writes among attempted logical saves, retries grouped | confirmed saves / attempted saves | Save outcome counters | TBD | Approve SLO after private rehearsal, zero confirmed loss | Daily during rollout | Xinchen | Freeze affected rollout and inspect failures |


## Founder scorecard

At the weekly meeting record window, build, cohort, numerator/denominator, prior → current, tier, confidence and one owner/action. Xinchen brings MVP group acceptance (SYS-001–009), open criticals, private persistence, device flow coverage, first tutorial/round, D1/D7/D30 and capacity. Ethan brings source/DAU/MAU, feedback, conversion, cleared funds, AudioVisualizer allocation and marketing readiness. Review live save failures daily during rollout. Report TBD for absent data. The 765 deterministic checks and 41 matching exports are completed engineering evidence for DRI-022. Neither supplies a denominator for production reliability.

Keep the amendment's numbers through the first measured waves. A ten-minute round cap makes four rounds per session sensitive to early exits and queue time. Short sessions can reflect successful casual play. Inspect outcomes before lengthening rounds. At 1,000 observed sessions a single crash shifts the crash-free rate by 0.1 percentage points. Treat the stretch tier as directional. Acquisition and money targets apply after launch. Net operating result and accumulated free funds measure different things. Reconcile Robux and USD separately. Enter receipts already net of fees only once. Record Creator Rewards separately from sales. Move a joint AudioVisualizer allocation from free cash to its own balance exactly once.

## Gate evaluation

All ten launch gates are **REQUIRES VERIFICATION** for the independent release. Phase 0 exits with inventory and rights dispositions, phase 1 with nine accepted MVP flows and internal QA, phase 2 with isolated data and voluntary alpha evidence, phase 3 with candidate device/load and mature public beta cohorts. Phase 4 requires the gate record below. Phase 5 reviews outcomes at approximately 30 and 90 public days when data suffice. Freeze thresholds before examining the deciding cohort. The suggested minimums for behavioral gates require founder ratification. Commercial volumes, conversion, profit and AudioVisualizer funding never gate public launch.

| Gate | Deliverable | KPI evidence | Pass rule |
|---|---|---|---|
| Approved public requirements | DRI-032 | KPI-002 | Every signed P0/P1 acceptance record passes on candidate |
| Critical bugs | DRI-033 | KPI-003 | Zero open criticals after candidate triage |
| Reliable persistence | DRI-034 | KPI-009, KPI-055 | 100% critical private-store tests and no unresolved data loss |
| Client and server performance | DRI-035 | KPI-007, KPI-010, KPI-011, KPI-012 | Both p95 budgets met in each approved load/device case, all critical device flows pass and crash-free minimum met |
| Onboarding validation | DRI-036 | KPI-018, KPI-019 | Mature beta first-join cohort reaches approved tutorial and first-round floors |
| Sufficient retention | DRI-037 | KPI-025, KPI-026, KPI-027 | Mature beta D1/D7/D30 meet approved floors with sample and uncertainty reviewed |
| Balanced economy and progression | DRI-038 | KPI-050 | Both approved bands met in beginner and standard cohorts, no unresolved critical integrity defect |
| Marketing readiness | DRI-039 | KPI-052 | All four launch packet items approved and assets cleared |
| Approved monetization and compliance | DRI-040 | KPI-051 | All mandatory checks signed, including ownership and revenue terms before accepting revenue |
| Joint founder approval | DRI-041 | KPI-053 | Both founders sign same build after preceding nine gates |


## Outstanding decisions

Founders approve samples, thresholds, queue timeout, device/load profiles, cash and upgrade pacing bands, operational save SLO, baseline window and privacy retention. Select actual paid products and statutory obligations before making a revenue forecast. Ethan coordinates financial records privately. Exact revenue sharing, portfolio investment and additional-product capacity require joint agreement.
