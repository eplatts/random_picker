## Delivery pipeline (every PBI)

1. **Assess risk.** Read the PBI in docs/BACKLOG.md and rate it:
   - **High**: schema or migration changes, repository or data-layer changes,
     deleting or overwriting user data, new dependencies, anything touching
     more than one layer, or anything hard to reverse.
   - **Low**: UI-only, copy, theming, or tests and docs.
   High risk: write a short plan and get approval before coding.
   Low risk: go straight to build.
2. **Branch.** Create `feature/pbi-N-short-name` from an up-to-date `main`.
3. **Build.** Follow ARCHITECTURE.md layering and the ViewModel pattern.
   Write tests alongside the code.
4. **Verify.** `flutter analyze` (zero issues) and `flutter test` (all pass).
   Never skip or weaken tests to get green.
5. **Review (blocking).** Run the `code-reviewer` agent on the changes.
   - No commit while any blocking finding is open.
   - Fix, re-verify (step 4), and re-run the reviewer until the VERDICT passes.
   - High risk PBIs get a second review after the final fix.
6. **Docs.** Update BACKLOG.md, plus ARCHITECTURE.md or DESIGN.md if
   behavior or structure changed.
7. **Commit.** One focused commit per PBI: `feat: <summary> (PBI-N)`.
8. **Merge.** Merge to `main` only if the last review passed on the final
   code. Any change after the review means review again. Ask before pushing.

## Agent rules

- The main session orchestrates. Subagents never spawn agents.
- Delegate only: independent review, broad searches, and parallel work on
  non-overlapping files (each in its own worktree).
- Every agent prompt names the PBI, files in scope, and done criteria.
- Never give shared files to two agents at once.
- Check each agent's output before building on it.
