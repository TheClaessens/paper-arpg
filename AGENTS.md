## Agent skills

### Issue tracker

Issues live as local markdown files under `.scratch/<feature>/`. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`), recorded as a `Status:` line in each issue file. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: root `GLOSSARY.md` + `docs/adr/`. See `docs/agents/domain.md`.

## Working agreement

The prototype is built one README step at a time, and each step is **perfected before the next begins**: the developer must understand every line of shipped code. Stay inside the current step, explain the code you write, and start the next step only when the developer says so. When a design or grilling session settles what to build, write it to `.scratch/<feature>/spec.md` before writing code, and commit the spec with the `GLOSSARY.md` changes it settled on that feature's branch. UI work gets a design pass in an artifact first (a sketch, a design canvas, then a clickable prototype) so the developer reacts to it before the spec. When the spec leaves a rule's edge cases open, list them and settle them with the developer, with an artifact if it helps, before writing the code. Explain in the glossary's words: propose a new term as a glossary entry first, or use plain words instead. A rename finishes with a search for the old word across code, tests and docs. Each step gets its own branch off `master` and lands through a PR merged with a merge commit; run `/code-review` on the branch before opening its PR. Once a PR for an in-game change is open on GitHub, show the developer the screenshots of what changed, at most three, in the coding agent itself (Claude Code or Codex): as files sent in the desktop app, or as full paths in the terminal.

### Token efficiency (Codex only)

- Work independently by default. Delegate when a workflow requires it or when authorised parallel work has a clear benefit.
- Start each worker with fresh context (`fork_turns="none"`). Give it one bounded task, relevant file paths and acceptance criteria. Ask for a concise report of changes, checks and open questions.
- Choose the worker model and reasoning effort explicitly.
  - `gpt-6.2-sol` at medium for routine implementation and review.
  - `gpt-6.1-terra` at medium for visual inspection.
  - `gpt-6-luna` at low for mechanical tasks.
  - `gpt-6.3-astra` at high for complex reasoning. Reserve extra high for exceptionally difficult problems.
- Read relevant sections and reuse unchanged context. Summarise passing checks and inspect failures in detail.
- At a natural milestone in a long session, leave a short handoff with decisions, relevant paths, verification and remaining work. Recommend a fresh session for the next objective.
- Preserve all design approvals, testing, independent reviews and code quality requirements.

### Where code lives

Game code is in `autoloads/ characters/ skills/ ui/ scenes/ props/ loot/ rendering/`, tests in `tests/`, scripts in `tools/`. `assets/` and `addons/` are vendored: leave them out of searches. The exceptions are `addons/skill_tree_editor/`, the editor's Skill tree tab, and `addons/level_editor/`, its Level panel, which are ours: Godot finds editor plugins only under `addons/`.

### Godot conventions

Composition, call-down/signal-up, editor-built scenes, static typing, autoloads, tests and `tools/check.sh`: read `docs/agents/godot-conventions.md` before writing or reviewing any Godot code.
