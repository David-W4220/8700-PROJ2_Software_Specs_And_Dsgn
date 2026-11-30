# SDD Project Reflection – Space Station Inventory and Resupply

Nov 30, 2026 · Ayden Riddle

## 1. How my spec changed

The spec nearly tripled, from our \~280-line team spec to \~810 lines, and it stopped changing on Nov 2 even though the build later exposed more gaps.

**First draft (Oct 26).** We switched projects late, and our first team spec (David's `spec.md`) turned out to be too broad and vague. I had Claude analyze it in three ways: what an implementer would have to guess, which edge cases it ignored, and where the goals, requirements and acceptance criteria didn't line up. Then I had it draft `spec_ayden.md` from that analysis (\~650 lines). The new draft:

- cut scope to a single station
- condensed the goals to five, adding one for authorization and traceability
- added the missing domain objects, plus a mission lifecycle with explicit transitions
- rewrote the requirements as user stories grouped by subsystem
- gave every FR a matching Gherkin acceptance criterion

**Nonfunctional requirements (Nov 2).** The draft had no NFRs, so I added eight, ranked by priority. They cover durability and offline operation, security and offline identity, sync resumability, clock drift, append-only history, performance and Earth availability. Each one traces back to the FRs it supports.

**Architecture-driven revision (Nov 2).** This was the biggest change. Writing the architecture produced a list of 20 spec issues, and I fixed every one in the spec:

- **Security and data loss:**
  - The spec deleted updates once Earth acknowledged them. Now updates are never deleted.
  - It allowed a device credential to sign updates. Now each update must be signed with the recorder's own key.
  - It didn't say who `recordedBy` is. Now it's the key's owner, not whoever is signed in when the batch syncs.
- **Clarifications:** I defined `baseVersion`, what a "fully completed" sync means, receipts as one sync unit (`receiptId`), how Rejected updates show and lose their effect, E-prefixed IDs for Earth updates, how history ties are broken, and which records count as "recent activity."
- **Non-goals:** I added the section, including moving user and key administration out of scope.

**After Nov 2 the spec stopped changing, but it shouldn't have.** The contracts and test stages needed no spec edits. The build stage, though, exposed many small gaps: ID numbering, rounding, tie-breaks, about a dozen validation rules, and six missing contract functions. All of them were logged in `plan.md`, and none were folded back into the spec. The architecture also still lists five open spec issues, such as what a Rejected receipt does to the mission. So the final spec is behind the code.

## 2. Where the AI surprised me

Most surprises came from gaps or ambiguity in my documents, not from the AI ignoring instructions. The exception is code that drifted from my own architecture.

- **It made the whole app online.** In the contracts/tests stage, the client/server instructions led the AI to treat the system as fully online, even though the station is supposed to work offline. I had to remove those instructions to get working code. The cause was ambiguity, not ignored instructions: the spec described a hybrid (offline station, online Earth), and the prompt's client/server framing pulled it toward a typical web app.
- **It quietly bent my architecture.** The dependency table gave the Earth Gateway no way to reach the services. Rather than ask, the AI injected the services into the Gateway at start-up. It kept the listed static dependencies, but the module boundaries changed in a way I hadn't designed. It also added two `__main__` start-up modules that weren't in the module list.
- **It filled spec gaps with its own rules.** None of this contradicted the spec. The spec just never said, and these choices became behavior I never reviewed:
  - **Plurals:** the acceptance criteria said "6 / 10 packs" but the unit is "pack," so it made up a pluralization rule.
  - **"Most recently changed" mission:** it decided this means the latest status change, ignoring manifest saves.
  - **Activity window:** it made the 7-day edge inclusive.
  - **Ties:** it chose how ties are broken when sorting alerts and missions.
- **The code drifted from my own documents.**
  - The Earth Store runs on SQLite with no replica, so architecture rule K5 and NFR-008 aren't met. I suspect the tests' `sqlite:///` paths pushed it that way.
  - Some components use the wall clock instead of the injected one.
  - Read-only screens don't check whether the user is signed in.
- **Pleasant surprises.** The AI didn't fake a signature for test AT03\_6. It skipped the test and asked, because the contracts had no way to create keys. It also flagged a real security hole: one shared permission table would have let a crew token call Earth's correction operation directly and skip signing. I decided crew can only view through the Gateway.

## 3. Time and effort

Active work came to about 6 hours over four sessions. The build took longest (\~2 hours, plus the write-up that night) and the runnable skeleton was quickest (\~20 minutes). Each time runs from the start of the Claude conversation to the last related commit. The three Nov 2 conversations overlapped, so that day was one \~2.5-hour session (2:14–4:42 pm).

| Deliverable | Conversation start → last commit | Time | Longer or shorter than expected? |
| --- | --- | --- | --- |
| Spec | Oct 26, 3:24 pm → spec uploaded 4:12 pm, explanation 4:40 pm | \~1 h 15 min | Shorter: Claude did the gap analysis and the first draft, so most of the time went to reviewing it |
| NFRs | Nov 2, 2:14 pm → committed 3:12 pm | \~1 h | About as expected for eight NFRs, each with targets and traces |
| Architecture | Nov 2, 3:24 pm → full document 4:09 pm | \~45 min | Shorter for the document itself; its real cost was the 20 spec issues it raised |
| Spec tracing (fixing the 20 issues) | Nov 2, 3:45 pm → spec revised 4:10 pm, revision notes 4:23 pm, explanation 4:42 pm | \~1 h | Longer: several issues were security flaws (deleted updates, device keys, key management) |
| Runnable skeleton (contracts + tests) | Nov 10, 3:41 am → uploaded 3:49 am, explanation 3:59 am | \~20 min | Shortest stage: no spec changes were needed. The online-app rerun was the main extra effort |
| Plan + implementation (42 slices) | Nov 16, 4:50 pm → slices uploaded 5:13–6:31 pm, folders fixed by 6:44 pm, PRs merged 6:54 pm, write-up 10:51 pm | \~2 h + write-up | Longer: gap decisions in each slice, plus \~17 commits renaming files uploaded flat through the GitHub web UI |

## 4. Is SDD worth using in future projects, and what I'd change

SDD paid off most before any code existed. The architecture review caught data-loss and identity problems that would have been expensive to fix after the sync protocol was built. The traceability chain (goal → FR → acceptance criterion → test → slice) let me see exactly what was done and what was blocked.

With AI in particular, the spec effectively becomes the prompt. Wherever my spec was precise, the output followed it, and wherever it was vague, the AI made the decision for me.

The costs are documentation volume (an 810-line spec for a class project) and drift once building starts. I'd use SDD for systems with complex rules, offline sync or security requirements, where mistakes are expensive. For a quick prototype or UI exploration, the overhead isn't worth it.

What I'd do differently:

- **Write Non-goals and NFRs in the first draft**, not after the architecture forces them.
- **Use an ambiguity checklist before handing the spec to an AI:** ID formats, rounding, tie-breaks, plurals, whether time windows include their edges, validation rules, and the deployment topology (what runs offline vs. online).
- **Treat the spec as a living document.** At the end of each slice, fold `plan.md` decisions back into the spec and contracts instead of leaving them in a log.
- **Pin technical choices in the architecture:** the database (and whether it can meet the replication rule), the signature algorithm, and test fixtures like key generation, so tests aren't blocked and the AI doesn't default to the easy option.
- **Ask the AI to stop and ask** before changing module boundaries or adding public functions, rather than logging those changes afterward.
- **Commit through git with the right folder structure from the start** instead of uploading through the web UI and renaming afterward.

Source: [G](https://github.com/David-W4220/8700-PROJ2_Software_Specs_And_Dsgn/tree/ayden)[i](https://github.com/David-W4220/8700-PROJ2_Software_Specs_And_Dsgn/tree/ayden)[t](https://github.com/David-W4220/8700-PROJ2_Software_Specs_And_Dsgn/tree/ayden)[H](https://github.com/David-W4220/8700-PROJ2_Software_Specs_And_Dsgn/tree/ayden)[u](https://github.com/David-W4220/8700-PROJ2_Software_Specs_And_Dsgn/tree/ayden)[b](https://github.com/David-W4220/8700-PROJ2_Software_Specs_And_Dsgn/tree/ayden)
