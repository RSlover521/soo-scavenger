# Stash release artifact reconciliation

**Assignment 1 · 14 December 2026 UTC · Decision — preserve the filed MVP and hold promotion.**

The best-supported local release candidate is the root `SOO Scavenger.rbxl` saved in `77306e3`. It starts the staging UI, uses version 3 profiles and a fixed 24-slot backpack. The exports describe a second build with version 4 equipment progression. **A full synchronization changes the game and the data it writes.** It cannot be treated as a packaging repair.

On a disposable copy I brought all 64 mapped paths into exact agreement. All 116 resulting scripts compiled, the extracted mapped sources passed 1,157 checks and simulated startup reached the first waiting snapshot. The original also reached that snapshot. Its 113 scripts compiled, but the current suite stopped in setup because it expects a module the original does not contain. Both artifacts retain 52 scripts outside the source maps. These results establish a reproducible local comparison. Neither confirms the published revision, engine behavior or permission to ship.

## 1. What to use

| Decision | Evidence and confidence | Disposition |
|---|---|---|
| **A · Reproduce the filed MVP** | High confidence in the local baseline. The root handoff explicitly names this artifact. The release commit saves a working staging and fixed-capacity combination with shared, later branding and audio edits. | Preserve the exact file and its 113 script identities. Use A for incident comparison and a controlled reconstruction of the release line. A is unsafe as a blind rollback if v4 may have written data. |
| **B · Investigate the next integration** | High confidence in its contents, unresolved approval. This is the general source map plus the dedicated audio map applied to A. Gear configuration, UI, persistence and tests agree on an internally consistent v4 change. | Keep as a disposable QA candidate. Require explicit approval of the schema, compatibility, fairness and UI choices. It also retains two merge leftovers. |
| **Historical lobby branch** | Strong evidence for a separate design. Neither A nor B starts the five exported lobby modules. | Exclude from both comparisons. Reintroduce only as a separately reviewed integration with its own entry point, dependencies, guides and acceptance tests. |
| **Public Early Access build** | Unknown. The release label in Git is meaningful local evidence. There is no local tag or verified link to a published place version and no authorized published snapshot was supplied. | Request the exact published artifact and release record from its owner. Reconcile offline before choosing a forward update or rollback. |

**Basis for choosing A.** Root `HANDOFF.md:3–5,19–26` gives authority to the root place. Root `README.md:3–16,43–47,71–77` documents mandatory extraction, the 24-slot market and the historical status of the ZIP and backups. `docs/planning/GDD.md:43–51` separates the authored world from earlier migration evidence. Commits `f6d9d6b` and `77306e3` updated the binary and selected exports while preserving the v3 boundary. Conversely, `Scavenger/EQUIPMENT_PROGRESSION.md:21–26,36–44,55–60` describes provisional tuning, the version change and isolated QA before integration. The history supports staged development. It does not establish whether someone intentionally withheld the change or missed an integration step. Neither modification times nor the file count decided the selection.

### Pinned evidence

| Item | Identity |
|---|---|
| Git commit · subject | `77306e3d084701dbf96d2640b4e27006564bb9a8` · `MVP released` |
| Git tree | `fbf9b384f5aebd4877d27aa0c32f69cf2ee5115e` |
| A · file SHA-256 | `64f40b7c1416544392db958e3cec9ca3ce758e54eba226547d7986f5a45e608d` · 1,107,148 bytes |
| B · first trial SHA-256 | `8fb56d951ef9b89f348145c6d8ab7ffab7a089d1f0f934a80c278bebc3517535` · 1,205,827 bytes. For this run only. |
| A · script fingerprint | `d3f75f25b0d2b033a0b7da02549ed32a9e026baa9a0fa82b4ac26d27caecf257` |
| B · script fingerprint | `5526a0a0ecf5f0af99ef44b23912bc20f2c26ef7bffdec08050d6c9d419a1485` |
| Evidence boundary | The reconciliation covered 304 tracked files, findings H1, C1 and H2–H5 from the earlier local readiness audit, and all 25 reachable commits with 20 distinct root place hashes. No remote lookups were used for the audit. |

## 2. Manifest and completeness

This report contains the release decision, discrepancy register, verification results and recommended workflow. The supporting files listed below are separate local audit records in `docs/audits/stash-release-77306e3/`. They are outside this Markdown publication.

The local manifest describes the pinned inputs and one observed trial. Each short ID refers to a record with instance paths, filenames, source lengths, hashes, flags, parents, classifications, actions and trial results. A separate approval record is still required for a release.

| Local evidence file | How to use it |
|---|---|
| `scripts.csv` | Filter 170 rows by `status` or `scope`. Each loose script file has one row. Each embedded instance appears once, paired to its export where present. |
| `manifest.json` | Use `records` for exact identities. `change_hunks` gives all 42 changed line ranges and block hashes, including insertions and deletions. A zero count marks the boundary before the indicated line. |
| `history.csv` | Inspect the Git graph, file hashes, counts and status by path at each revision. It projects the **same 69 paths** backwards. Blank means absent on both sides. It does not assume every historical sync tool registered all these paths. |
| `lineage.json` | Look up hashes for historical exceptions, changed IDs relative to each first parent, the original five lobby instances and checks of inherited metadata. |
| `historical-scripts.json` | Inspect every source occurrence in saved historical places, backup JSON, the Studio source snapshot and handoff ZIP, separate from release inputs. |
| `verification.json` | Inspect tool versions and hashes, command results, reconstruction, preservation, compilation, tests, controlled changes and simulated reads. |
| `REPRODUCE.md` · `SHA256SUMS` | Replay the central checks entirely inside a fresh local archive. Verify evidence integrity from this directory with `sha256sum -c stash-release-77306e3/SHA256SUMS`. |

### Accounting for every current script

| Baseline status | Rows | Meaning |
|---|---:|---|
| `match` | 54 | Exact raw source agreement, including the dedicated audio module |
| `different` | 7 | Exactly one instance at the mapped path, with different source |
| `missing` | 3 | Registered modules absent from the entire original hierarchy |
| `outside_mapping` | 5 | Runtime-style lobby exports without a current target or installer |
| `nonruntime` | 49 | 23 Luau test files, four manual Studio QA scripts, 14 authoring scripts and eight Python tools including the test runner |
| `binary_only` | 52 | Inherited source instances without a corresponding current export |

- **Files** total 118, made up of 110 Luau and eight Python files. The 64 mapped files include 23 integration exports. The 49 nonruntime files are excluded deliberately. They have no exact embedded source counterpart in either artifact.
- **A** contains 29,545 instances and 113 scripts, comprising 61 paired sources and 52 inherited ones. There are 70 ModuleScripts, 20 Scripts and 23 LocalScripts. **B** contains 29,548 instances and 116 scripts. All three additions are ModuleScripts.
- **Scope** matters. `tools/sync_place.py:213–230,314–325` selects 63 paths, of which 53 match A. `tools/sync_audio.py:40–53` selects four, all matching. Three overlap the general map at S066, S069 and S073. S001 `ReplicatedStorage.Scavenger.Audio` is unique to audio. The nine-path equipment check is a subset of the general map. Neither check includes the five lobby files.
- **Identity** is the exact place SHA-256 plus its numeric instance reference. Paths are labels and can repeat. For another save, cross-check class, parent, path, hashed ScriptGuid and UniqueId, raw UTF-8 source and flags before matching identities. Do not assume references survive Studio saves. Raw and newline-normalized digests agree for all 110 Luau files. All seven pairs still differ after removing whitespace.
- **Execution state** comes from serialized properties. A has 19 enabled Scripts and 20 enabled LocalScripts. Of the 20 Scripts, three use server context, two client and 15 legacy. All LocalScripts use legacy context. ModuleScript activation depends on callers. No serialized script had a nonempty `LinkedSource`. An enabled property alone cannot establish that a template runs.
- **Fingerprint** hashes the sorted script rows with path, reference, class, parent, execution settings, link presence and exact source digest and sizes. It omits the two opaque identity hashes. Compare those separately for all existing rows, and check the whole binary and geometry independently. The manifest specifies the canonical encoding.

In the remainder, source references without a root prefix are relative to `Scavenger/`. **A lines** count from 1 within the named instance's decoded `Source`. **Export lines** refer to the pinned files. No binary offsets are implied.

## 3. Discrepancy register

### Seven differing pairs · High as a combined release risk

All seven files have substantive source differences. These are the complete paired exceptions. No differently named instance in A contains an exact copy of any of the seven exports, three missing modules or five lobby files.

| ID · A reference · changed ranges | A behavior and lines | Export evidence and required decision |
|---|---|---|
| S010 · 26428 · 4 | `StarterPlayer.StarterPlayerScripts.ScavengerClient` lines 306, 321–323 and 390–398 start staging and route Gear through `ScavengerGearRequested`. | `Client.client.luau:306–312,328–330,397–405` adds equipment management, different save wording and `ScavengerEquipmentRequested`. Select it only with the matching market handler and server snapshot. |
| S031 · 27360 · 15 | `ReplicatedStorage.Scavenger.MarketplaceUI` lines 9–26, 93–109 and 167–169 implement the supply flow without gear dependencies. | `MarketplaceUI.luau:9–22,33–45,64–91,122–190,198–207,266–268` requires two more modules and adds a gear view, comparisons, selection and navigation. Test both entry points, buy/sell and return routing together. |
| S036 · 27417 · 2 | `ServerScriptService.Scavenger.Objectives` lines 70–72 bound credited loot by the base carry limit. | `Objectives.luau:70–74` accepts occupied slots from the caller. Keep it paired with the matching extraction caller and test a successful extraction above 24 slots. |
| S038 · 27404 · 5 | `ServerScriptService.Scavenger.Profiles` lines 34, 47, 79 and 91 enforce the base bound and stamp version 3. | `Profiles.luau:10–11,30–36,48–53,82–98` reads and persists equipment, retains excess valid supplies and stamps version 4. Block mixed writers until the rollback reader passes compatibility tests. |
| S046 · 27405 · 14 | `ServerScriptService.Scavenger.Service` lines 96–103, 227, 242, 258–267, 476, 508, 620–627, 713, 751 and 917–918 implement fixed capacity, supply commerce and the prior player state. | `Service.luau:16–17,98–111,235,250,266–293,502,534,646–654,740,779,946–947` adds an ownership summary, new dependencies, capacity checks, equipment transactions and health, an additional server-closing check, occupied-slot accounting and new trader text. Separate the independent shutdown and ownership changes during review. |
| S049 · 27367 · 1 | `ReplicatedStorage.Scavenger.StagingUI` lines 335–347 use the periodic loadout display. | `StagingUI.luau:335–350` first displays names from the new snapshot and otherwise falls back. Verify both first load and subsequent changes in the selected build. |
| S054 · 26839 · 1 | `ReplicatedStorage.Blaster.Scripts.BlasterController` line 78 has the earlier UI guard. | `integrations/ReplicatedStorage.Blaster.Scripts.BlasterController.luau:78` adds a check for `ScavengerLobbyOpen`. The only writer found is in the unselected `LobbyController.luau:314,327`. Active staging sets `ScavengerStagingVisible` at `StagingUI.luau:301`. Decide which UI state contract to keep and test menu transitions. |

**Two independent decisions are hidden inside the seven pairs.** S046 combines a lobby-era ownership summary with equipment work. S054 contains only the lobby-era change. The scoped equipment installer still takes the entire S046 export. It cannot isolate individual changes inside that file.

### Three absent registered modules · High if partly integrated

| ID · file | Required target · trial reference | Dependency |
|---|---|---|
| S018 · `Equipment.luau:26–66,103–114` | `ServerScriptService.Scavenger.Equipment` · 29545 | Validation, derived capacity, ownership, snapshots and health. Used by S038 and S046. |
| S019 · `EquipmentAssets.luau:1–9` | `ReplicatedStorage.Scavenger.EquipmentAssets` · 29547 | Presentation data required by S031. |
| S020 · `EquipmentConfig.luau:6–24` | `ReplicatedStorage.Scavenger.EquipmentConfig` · 29546 | Registry including 24, 32 and 40 slots. Used by the UI and server. |

`tools/sync_place.py:321–325,369–378` groups these additions with six changed consumers. A does not need the three modules to start. B needs the matching consumer set. Do not copy only the new files, only the client, or only the saved-data reader.

### Five runtime-style exports without active mappings · Medium

All five are absent from A and B. The instance paths below use the historical parent `ReplicatedStorage.Scavenger`, verified in `ca6f1fc`. The matching policy for this release is explicit exclusion pending the UI decision.

| ID · module and export stem | Historical function | Current file vs historical instance |
|---|---|---|
| S024 · `LobbyController` | Entry, navigation and modal state. Requires S025–S027 at lines 6–8. | Different |
| S025 · `LobbyPages` | Page rendering. Requires S026–S027 at lines 1–2. | Different |
| S026 · `LobbyRegistry` | Destination definitions and availability | Different |
| S027 · `LobbyUI` | Theme and shared controls | Exact |
| S030 · `MarketPresentation` | Item presentation and quote helpers | Exact |

The five exports alone cannot restore the branch. The client entry point, marketplace, related UI routing and tests changed at merge. `LOBBY.md:3,55–75` describes Overview, central navigation and 55 matching exports. Root `TUTORIAL.md:7,12,30` and `MARKETPLACE.md:3` still describe Deployment, Trade or F2. `UI_REDESIGN.md:3,11–18,41–49` describes a different staging implementation with 57 matches. Both historical counts are reproducible on their own branch tips. Neither describes current parity. Align the player guide, QA checklist and staging flow after picking one product contract.

### Inherited instances · ownership and release decisions outstanding

**S119–S170** are 52 binary-only instances. All were present in the initial commit and the original archived place. Across all 25 reachable revisions their path, exact source, class, enabled state, run context and linked-source presence match. This establishes continuity only. No third-party approval, author identity or current necessity follows from this result.

| Cohort | Observation | Recommended disposition before promotion |
|---|---|---|
| S146 · `ServerScriptService.ChatServer` | Enabled. A lines 124–171 and matching client S066 at `integrations/StarterGui.ChatGui.ChatClientScript.luau:27–46,541–545,590–624` are the earlier audit's **Critical C1**. | Hold the custom transport until recipient eligibility, blocking and safe logging are resolved. Bring the reviewed server component under explicit source ownership or exclude it together with dependent UI. |
| S149 and S152 · `ServerScriptService.Script` and `.TwoXHealthGamePass` | Enabled. A lines 3–41 and 15–105 respectively retain account and entitlement exceptions. B adds another health writer. **High H5** remains open. | Exclude the account exception from a future candidate. Have the owner reconcile existing entitlements and require equal competitive stats for equal earned loadouts. |
| S148 · `ServerScriptService.RoomReporter` | Enabled. A lines 13–16 and 77–153 couple private-room behavior to an inherited service. | Confirm owner, mode, service responsibility and failure behavior before retaining or explicitly retiring it. |
| S151, S161, S164 and S168 | The four disabled instances. S161 shares a path with an enabled instance. | Preserve their disabled state until dependencies and retirement are reviewed. Never select one by path alone. |
| Remaining 44 instances | 28 modules and 16 enabled scripts or templates across shared libraries, server utilities, character behavior, storage, UI dependencies and world objects. | Assign a responsible owner per ID. Export first-party code in a later authorized change. Pin approved third-party code to origin, license, version and hash. Explicitly exclude unnecessary components after dependency tests. Keep any unresolved entry on hold. |

S064 `ServerScriptService.SubPlaceKillTracker` is a **mapped match**, outside the 52. Its shared leaderboard behavior at `integrations/ServerScriptService.SubPlaceKillTracker.luau:39–64,127–168` still needs the **High H4** ownership and data-integrity decision. Parity does not resolve prior audit findings.

**Identity collisions.** A has 112 distinct script paths and 109 distinct source hashes. `StarterPlayer.StarterCharacterScripts.LocalScript` occurs twice under the same parent. S161 is ref 26433, disabled. S162 is ref 26434, enabled. They have different sources and identifiers. Separately, S134/S135/S136/S158 share one source hash and S166/S170 another. Preserve these as distinct instances. No mapped path is ambiguous. `tools/sync_place.py:112–119` rejects duplicate script targets, while `:149–156` indexes possible parents by path. Enforce unique target and parent identities before any future additions.

## 4. How the versions diverged

### Git evidence

I decoded all 20 distinct root files reachable from the 25 commits, compared every script with the matching file at that revision where available and followed both parents of the two merges. The fixed-path comparison is useful because a manifest can lose a module during a merge and still report success on what remains.

| Revision | Observation | Interpretation |
|---|---|---|
| `d068b82` to `fad5637` | The archived ZIP's place is exactly the initial root. `4e6fdaf` has 48 matching exports and two differences, S041 (SchoolBotConfig) and S044 (SchoolBotService). Both are registered at `4e6fdaf:Scavenger/tools/sync_place.py:213–228,270–272`. `fad5637` has 50 matches. | The later 50/50 statement about `4e6fdaf` at `docs/planning/GDD.md:51` cannot be reproduced from that commit. This earlier gap was closed. |
| `ca6f1fc` and `9827000` | The two children of `fad5637` each agree with their own exports. The former has 55 matches and 1,823 instances including the five lobby modules. The latter has 57 and 1,821 with the redesigned staging UI. See their respective `Scavenger/tools/sync_place.py:278` and `:316`. | Independent designs were both internally synchronized. A union of their loose files is not an integration specification. |
| `ab00c10` | The merge uses the **exact place bytes** from `9827000` as well as its registry, entry point and client tests. Relative to that parent it retains five loose lobby modules, lobby docs, S046 and S054 from the other parent. Of 57 paired exports, 55 still agree. | **First cause.** The merge selected the staging implementation while retaining incompatible source and documentation from the other branch. This starts both persistent differences and all five exclusions. |
| `9958e30` to `beef657` | The world changes from 5,204 to 17,421 instances. **No embedded source hash at any path changes.** Nine runtime files change on disk. Three are new and six are existing consumers. The registry and test suite also change. | **Second cause.** The equipment change entered the export and test workflow without reaching the saved runtime. S046 was already different. The distinct pair count therefore rises from two to seven, with three missing modules. |
| `840a17b`, `9bb7af7`, `2be3603` and `c4b5fb3` | The second merge retains the 29,543-instance `840a17b` place, byte for byte, over the 17,421-instance alternative. A later chest-prompt edit reaches the place. | The merge explains a map fork. It did not originate or repair the seven mismatches. Restoring either older place would remove later work. |
| `de7b432`, `f6d9d6b` and `77306e3` | Later changes reach both sides. The hotfix brings the total to 113 scripts and 29,545 instances. At the release commit 11 embedded paths change and the corresponding exports also change. Three additional lobby files change only on disk. | The seven differing pairs and three missing registrations persist across intentional, selective saves. Even the latest branding edits in the lobby files are weak evidence for selecting that branch. |

### Reconstruction and remaining ambiguity

**Independent evidence for the content decision.** Starting with the current exports, I reversed the equipment deltas from `9958e30..beef657`, then the lobby leftovers from `9827000..ab00c10` on the seven affected files in scratch. I used exact matching blocks with unique surrounding text, retaining the later common market return listener (`840a17b`, current `MarketplaceUI.luau:267`) and currency wording (`77306e3`, current `Client.client.luau:330`). The seven reconstructed strings matched **all seven original SHA-256 values**. The local verification record contains both hashes per path.

S036 and S038 have exact earlier exports at `9958e30` and S054 at `9827000`. No same-path export in any reachable commit exactly matches A's S010, S031, S046 or S049. Restoring entire old files misses subsequent shared edits. Applying the seven reconstructed strings and 54 exact matches back to A's existing structure, omitting the three absent modules, produced A's original file hash. This is a **no-change source replay on an existing world**. It does not independently regenerate the world or supply a separately approved v3 source branch.

### Older copies and validation records

Historical sources are counted by occurrence so backups can be traced without treating duplicates as runtime inputs. Comparison requires a matching path and raw source hash in A. All 199 matched historical place instances also agreed on class and execution flags.

| Historical container | Source occurrences | Same as A | Different | No current runtime mapping |
|---|---:|---:|---:|---:|
| `Scavenger/validation/2026-10-14/marketplace/before.rbxl` | 83 | 57 | 26 | 0 |
| `Scavenger/validation/2026-12-06/research-complex-v2/before.rbxl` | 111 | 89 | 22 | 0 |
| `SOO-Scavenger-handoff.zip` embedded place | 79 | 53 | 26 | 0 |
| Same ZIP, loose Luau files | 15 | 1 | 12 | 2 |
| `Scavenger/backup/original-scripts-{0,1,2}.json` | 15 | 4 | 11 | 0 |
| Same three backups inside the ZIP | 15 | 4 | 11 | 0 |
| `Scavenger/validation/2026-10-09/studio-before-chest-ui-fix.json` | 15 | 1 | 14 | 0 |
| **Total** | **333** | **209** | **122** | **2** |

The two unmapped ZIP files are `BuildMap.luau` and `GameplayQA.server.luau`. Neither historical `before.rbxl` exactly matches a reachable root file. The ZIP passed its integrity check. No archived source was executed.

The local validation coverage index compares 22 historical source-digest maps and 43 other top-level digest claims in the tracked project JSON. None of those file digests identifies A or B. At most 14 mapped A sources match any one old source-digest map. For example, `validation/2026-10-26/mandatory-extraction/automated-results.json` records 76 source files. Only 23 still match the loose files byte for byte and 14 match A at a corresponding mapped path. `validation/2026-10-26/equipment-architecture/inspection.json:4–9` separately reports the same two early differences as S041/S044 against **another** place hash. These are historical records of particular inputs. Their hashes cannot certify the release commit.

### Why the gap survived

1. **The build tools cover different sets.** `tools/sync_place.py:213–230` combines hard-coded groups with an integrations glob. The audio tool has its own list and legacy sound setting at `tools/sync_audio.py:11–29,40–53`. Unregistered files, binary-only scripts and execution-state changes can pass a source comparison.
2. **Tests select the filesystem.** `tests/run.py:18–26,37,50–71` compiles loose Luau files, bundles sources into a test double and can record their hashes. It never verifies the root place. An unselected lobby file can compile without becoming reachable. A passing v4 suite does not identify A.
3. **The writer can change more than source.** `TESTING.md:375–382` describes an existing-source-only patch. The current full command can rename legacy modules, move legacy starts and append modules (`tools/sync_place.py:143–210,277–311,328–354,379–395`). Its separate `--output` option is restricted to scoped equipment writes at lines 357–365. The tool resolves its own location at lines 16–17. Calling the original tool from a different shell working directory still targets the original place.
4. **Release evidence is fragmented.** The tracked tree has no single release manifest declaring all executable instances, variant, schema, exclusions, exact promoted hash and approvals. No checked-in CI workflow was found enforcing equivalent checks at merge. External release controls or unpublished decisions cannot be inferred from this checkout.

## 5. Disposable synchronization and verification

The work used a local `git archive` of the pinned commit and independent copies of its root file. All sync writes, generated test trees, negative controls and validator output stayed in scratch. The prepared environment supplied Python 3.12.14, lz4 4.4.5, zstandard 0.25.0 and Luau 0.722. No installation or network access was needed. Tool fingerprints and the 23 synchronization command outcomes, including expected failures, are in `verification.json`.

### What changed

| Input and operation | Exact union parity | General · equipment · audio checks | Conclusion |
|---|---:|---|---|
| A untouched | 54/64 | Fail · fail · pass | Seven changed, three missing. The nine-path subset has six differences and three missing. |
| A with audio-only output | 54/64 | Same file as A | Byte-identical output, including the disabled legacy autoplay setting. |
| A with equipment-only output | 63/64 | Fail · pass · pass | Six replacements and three additions. S054 remains different. This is an intermediate build. |
| Scoped output followed by full write | 64/64 | General and audio passed. All nine scoped hashes matched independently. | Same script fingerprint as both fresh full builds. |
| A to B, two independent full writes from original bytes | 64/64 each | Pass · pass · pass on each | Seven replacements, three additions and no other instance changes observed. |
| Repeat general and audio writes on each synchronized file | 64/64 | No further changes | Byte-identical to its own first result. |

A separately implemented binary reader checked the header, chunk bounds, decompression, class and reference arrays, parent graph, names, source bytes and script attributes. It agreed with the repository decoder on classes, paths, parents and sources for A, the source replay, the scoped trial, the combined trial and both independent full builds. `tools/validate_deployment_place.py:17–44,48–72` also passed on the second full build.

- **All 29,545 existing references, names, classes and parents survived.** All 113 original scripts kept their non-source properties, including their identities. The 52 unmapped sources stayed byte-identical. No existing script was removed. The three new modules have distinct nonempty IDs, the intended class and unambiguous parents.
- **2,918 of 2,933 raw chunks stayed identical.** The 15 changes comprise one ModuleScript instance array, 12 ModuleScript properties including Source, LocalScript.Source and the parent table. The header's instance count increased by three. Geometry was unchanged. The validator's generic parent-table label mentions privatizing starts, but its move list was empty and both readers confirmed no pre-existing reparent. No legacy rename was observed.
- **Independent builds have equivalent scripts and different file hashes.** The second fresh full SHA-256 was `1fc771e80e11914109a1eb56c7627e3ae72eb2e1efe1327e9456880deec2b91c`. Only the ScriptGuid and UniqueId property chunks differed across the full trials, solely for the three new instances. `tools/sync_place.py:178–181,186–193` generates UUIDs for new modules. Preserve the approved binary once. Do not discard identity differences on pre-existing instances.
- **The documented replay was itself run from a further clean archive.** It checked the pinned manifest, detected the expected baseline and scoped failures, reproduced both script fingerprints and the suite outcomes below, and verified preservation and repeat-write stability. Its new trial hash was `147ae688a9b1f28b78ab0726f8e3801f085e8fe2ac25cf00f651e7f294736650`.

### Compilation, actual source inputs and startup

For each artifact I extracted every embedded source into a standalone file per reference and compiled the files with `luau-compile --null`. For the runtime suite, I separately copied the unchanged runner and 23 test files and populated its source tree **only** from that artifact's mapped instances. No missing runtime file was supplied from the loose exports. The 52 inherited scripts were compiled and inventoried, without executing their entry points.

| Test input | Compiled files | Result |
|---|---:|---|
| Normal checkout exports, including nonruntime Luau | 110 | 1,157 checks passed |
| All embedded sources, A | 113 | Compilation passed |
| All embedded sources, scoped, combined and both fresh builds | 116 each | Compilation passed on all four |
| A, mapped sources with current tests | 61 + 23 = 84 | **Setup failed, zero checks completed.** `tests/runtime.luau:161–172` calls `loadstring` on missing `EquipmentConfig.luau`. |
| Scoped and B, mapped sources with current tests | 64 + 23 = 87 each | 1,157 checks passed on each. The scoped build still differs at S054. |
| A, separate reconstructed v3 diagnostics | 61 + 22 = 83 | 1,127 checks passed. Diagnostic only. |

The three 1,157-check runs produced the same sorted check-label digest after removing variable table addresses. Equal labels do not prove equal coverage. To isolate harness incompatibility, I removed the equipment-specific suite and reversed only its related test edits from `9958e30..beef657` in a separate temporary test tree. The 61 runtime sources remained A's exact bytes. `verification.json → diagnostic_v3_only` records those fixture hashes. This diagnostic cannot replace a maintained test suite for the chosen release.

**Startup probe.** Both copies retained `ReplicatedStorage.GameMode = Scavenger` and `SoundService.Sound.Playing = false`. With mapped sources from each file, simulated Roblox services and the corresponding module set, I invoked the actual `Bootstrap.server.luau:1–5` and service initialization. Both reached intermission, initialized the two encounter services and produced a waiting, unqueued, session-only first player update with capacity 24. A omitted equipment and B included it. The probe used the test runtime's simulated clock, world, player and service objects with additional service stubs. It verifies this narrow server path only.

### Compatibility check · High release and rollback risk

I exercised B's actual v4 profile writer against a synthetic in-memory store, released the lease, attempted to load each record with A's v3 reader, then reloaded through B. The fixture used an owned larger pack and valid carried supplies. It extends the forward-migration coverage at `tests/equipment_runtime.luau:74–90`. See `Profiles.luau:46–73,82–98`, A S038 lines 34, 47, 56–65 and 91, and `tests/runtime.luau:378–385`.

| Carried items written by B | A's v3 reader | Subsequent B read |
|---|---|---|
| 0 and 24 | Accepted and changed the version marker to 3 during acquisition. The tested top-level equipment entitlement remained present. | Succeeded with tested item count, balance and entitlement intact |
| 25, 32 and 40 | Refused the load. The stored v4 record was unchanged. | Succeeded with tested item count, balance and entitlement intact |

This reproduces a conditional lockout and version downgrade in a test double. It does not show actual player loss or prove v4 ever ran publicly. Once v4 writes are possible, A alone is an unsafe rollback target. A compatible fallback must accept all valid saved counts, preserve unknown or retired entitlements, fence unsupported versions without rewriting them and verify durability across reconnect and shutdown. Resolve H2 and H3 before migration.

### Negative controls · why all scripts need a separate check

Each isolated change used a fresh disposable derivative of B. I ran only read-only validators on those altered fixtures. No modified source was executed.

| One deliberate change | General check | Equipment check | Audio check | Whole-script fingerprint |
|---|---|---|---|---|
| S141, unmapped utility comment | Pass | Pass | Pass | Changed |
| S001, audio module comment | Pass | Pass | Fail | Changed |
| S069, toggle Disabled only | Pass | Pass | Pass | Changed |
| S049, staging comment | Fail | Fail | Pass | Changed |

The existing checks detect differences within their scopes. They cannot be the sole release gate. A full fingerprint comparison must be paired with identity checks and a binary preservation review.

## 6. Release decisions and remediation

The comparisons are complete for the available local inputs. **No unexplained source difference remains among the 64 mapped paths.** The following decisions remain open. Severity reflects the potential consequence of proceeding today. Effort estimates describe scope, with S for a bounded review or documentation change, M for cross-file work with focused tests and L for a multi-system change or migration rehearsal.

| Priority · effort | Owner and decision | Evidence required to close | Dependency |
|---|---|---|---|
| Critical · M | Safety owner reviews S146 and S066 together (C1). | Authorized evidence of eligible-only chat delivery, blocked and restricted pairs, filtering failure behavior and safe logs, or reviewed removal of the transport. | Start immediately in parallel with provenance. |
| High · S for comparison | Release owner identifies the exact public build (H1). | Authorized offline snapshot, place and published version identifiers, export time, producing commit or build record, exact hash where available, and an explained delta to A and B. | Required to select the actual update and rollback baseline. |
| High · L | Data owner authorizes v3 maintenance or a v4 transition (H2/H3). | Confirm the highest schema ever written. Demonstrate lossless migration, supported fallback reader, stale-writer fencing, unavailable-store behavior, shutdown and rejoin on isolated profiles. | Public build identity, writer inventory and recovery plan precede v4 enablement. |
| High · M | Gameplay and product owners review S149, S152, S064 and S148 (H4/H5). | Approved entitlement handling, one consistent health policy, isolated leaderboard and room-service decisions, no unexplained account behavior. | Required before progression or a wider audience. |
| High · M–L | Engineering and rights owners classify S119–S170. | Every ID has an owner, provenance, explicit retention or removal, identity checks and dependency tests. Resolve S161/S162 individually. | Needed for a complete release allowlist. Review in parallel with data work. |
| High · M | Build owner unifies variant selection and evidence. | One reviewed source registry, explicit exclusions, all negative controls rejected by the combined gate and a clean replay from the approved inputs. | Registry design can start now. Final contents depend on the above decisions. |
| Medium · S for staging, L for a lobby revival | Product selects staging or central lobby and signs off on S046/S054. | Match the entry point, navigation state, paired marketplace, tests and player instructions. Keep excluded files explicit. | Select before the final client build. |
| Medium · M | QA owner verifies the exact candidate in Studio. | Reopen, startup, device navigation, multiplayer join through extraction, save and reconnect, asset and permission checks, final post-save comparison. | Requires the approved isolated artifact and access to Studio. |

**If a published snapshot becomes available**, compare its raw hash first. For a reserialized place, inventory all scripts before normalizing any field. Resolve stable identifiers against parent, class and source, enumerate every added, removed, reparented or changed instance, then compare non-script content and settings. A new ID or changed hierarchy needs evidence. If neither A nor B explains it, retain it as a third baseline. Check the release owner's version history and schema evidence before acting. A matching script fingerprint alone cannot establish publication identity.

## 7. Proposed reproducible release workflow

This is a proposed process. No release configuration, sync code, CI, branch or deployment was changed.

1. **Freeze the inputs.** Record commit, tree, authored base place hash, variant, schema reader/writer range, UI entry point, tool hashes and named reviewers. For the filed MVP start from A. Create reviewed v3 source files in a future authorized change using the seven verified source selections and exclude the three absent modules. For a v4 candidate select the full nine-file change after review and decide the two lobby leftovers independently. Do not let a generic sync choose a variant.
2. **Declare one source of truth per instance.** Keep approved source files authoritative for owned code and the authored place authoritative for world content and reviewed binary components. Use a single versioned registry to drive general, scoped and audio installation, tests and documentation. Require exact source, class, parent, run context, enabled state, owner, allowed variants, inclusion reason and explicit exclusions. Reject undeclared files, missing instances, ambiguous identities, conflicting overlapping writers and unexpected links. Track the audio setting independently.
3. **Reconcile both sides of every merge.** Compare both parents' registry, loose files, binary scripts and map deltas against the common ancestor. Require an explicit decision for each conflict. Block an unexplained binary selection or a source-only change to the selected runtime. Keep an integration-only feature in its declared variant. Keep world migrations separate and individually approved.
4. **Build once in an isolated archive.** Verify the clean base hash before writing. Refuse paths back to the checkout. List the expected source, instance and world changes before running the writer. Run the selected toolset inside the copy, fail on extra differences, then run all checks read-only. Compare every script, including disabled and binary-only instances, and the actual binary delta. For a repeat write require byte identity. Across fresh builds allow only reviewed identifiers generated for new instances. Preserve the exact candidate once approved.
5. **Test what will run.** Compile every source from the resulting place, run the unchanged suite for the selected variant using extracted inputs with no disk fallback, and run the four negative controls in separate fixtures. Test bootstrap, UI routing, extraction, profile upgrade and rollback. Reopen the same candidate in an isolated Studio environment. If Studio saves it again, compare the new bytes, explain every change and renew acceptance on that output.
6. **Bind promotion to evidence.** Store the approved file, its SHA-256, complete manifest, change list, command exits, tests, Studio results, approvals and compatible rollback artifact together. Require the intended upload bytes to match. Only an authorized release owner should publish. Record the resulting place version and verify an authorized post-publication snapshot against the release record. Halt on unexplained differences. Never rebuild from a moving working tree for promotion.
7. **Plan rollback before writing a new schema.** Establish a compatible read path before enabling wider inventories, retire incompatible writers and rehearse restoration with synthetic records. If v4 data may exist, keep a v4-compatible fallback even when disabling the gear UI. Preserve recoverable records and fail closed on unsupported formats.

## 8. Completion and limitations

**Local reconciliation is complete. Promotion remains on hold.** The original root, historical artifacts, existing scripts, configuration and pre-existing audit were preserved. The investigation produced this report and separate local evidence. It involved no repository rename, dependency installation, game publication, deployment, live player interaction or production data access. The subsequent documentation update covers this Markdown report only.

The tests establish local source integrity and behavior under simulated APIs. Roblox Studio was unavailable. World rendering, actual client startup and input, replication, physics, asset permissions, multiplayer behavior, public settings, live persistence, ownership and the deployed version remain unverified. No production incident is inferred from these experiments. The next decisions require an authorized release record, product and rights decisions, schema history and isolated engine validation.
