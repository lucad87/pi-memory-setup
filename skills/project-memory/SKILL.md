---
name: project-memory
description: "Creates and maintains a project's durable memory for long sessions with a limited context: AGENTS.md, MEMORY.md, TODO.md, HANDOFF.md. Use when starting a project or session, closing a milestone, before compacting the context, at the end of the day, when the user asks for a handoff or 'where were we', or when decisions, state and next steps must be saved outside the chat."
---

# Durable project memory

The model's context is working memory: it fills up and gets compacted. The memory that survives compaction, restarts and model changes lives in the project files and in git. This skill creates and maintains those files.

## When to use

- Start of a project or a new work session.
- End of a milestone.
- Before a compaction (automatic or `/compact`).
- End of the day.
- The user asks "where were we", "save the context", "make a handoff".

## Procedure

### 1. Find the project root

Use the git root (`git rev-parse --show-toplevel`); if it is not a repository, use the current working directory.

Never create files in `$HOME`, in a system folder, or in a folder that does not contain the project. If the root is unclear, ask before writing.

If the working directory is the home folder, a shell folder (Desktop, Downloads, Documents) or a drive root, it is not a project: do not create memory files there and do not look for existing ones. Tell the user no project is open and ask which project to work on, or to change directory.

### 2. Inventory (always before writing)

- Read existing files before modifying them. If they exist, **merge**; never overwrite unread content.
- If `.git` is missing, do not initialize it without asking.
- If the files already exist, report what you changed instead of rewriting them from scratch.

### 3. Create the missing files

Write these files in the user's language; the templates below show the structure and the fields. Translate headings and placeholders when the user works in another language.

#### `AGENTS.md` — stable rules (max ~80 lines)

Loaded automatically by Pi. Rules only, never a changelog.

```markdown
# AGENTS.md

## Project
<one sentence: what it is and for whom>

## Commands
- build: <command>
- test: <command>
- run: <command>

## Conventions
- <style, structure, naming>

## Do not touch
- <delicate files or areas and why>

## Definition of done
- <tests green, lint, behavior verified>
```

#### `MEMORY.md` — durable facts (append-only, max ~150 lines)

```markdown
# MEMORY

## Decisions
- 2026-12-05 - <decision> - reason: <why>

## Constraints
- <technical or product limit that shapes decisions>

## Pitfalls
- <what already wasted time, and how to avoid it>

## References
- <important paths or links>
```

#### `TODO.md` — state and next steps (max 10 active items)

```markdown
# TODO

## Now
- [ ] <next concrete action>

## Later
- [ ] <...>

## Blocked
- [ ] <...> - reason: <...>
```

#### `HANDOFF.md` — operational checkpoint (rewrite each time, max ~80 lines)

```markdown
# HANDOFF - <date/time>

## Goal
<one sentence>

## State
- Done: <...>
- In progress: <...>
- Blocked: <...>

## Decisions made
- <...> (link to docs/adr if important)

## Files touched
- `path` - <what changed>

## Useful commands
- test: <...>
- run: <...>

## Next steps
1. <...>
2. <...>

## Pitfalls / notes
- <...>

## Open questions
- <...>
```

### 4. Routines

- **Session start**: read `HANDOFF.md` and `TODO.md`, summarize in 5 lines where we are and what the next step is. Do not modify anything until the user confirms.
- **Milestone reached**: update `TODO.md`, add 3 lines to `HANDOFF.md`, propose a commit with a message that explains why.
- **Before compacting**: write a complete `HANDOFF.md`, then compact (use `/compact` with instructions if a decision is delicate).
- **After compaction**: re-read `HANDOFF.md` and check that nothing essential was lost.
- **End of the day**: final `HANDOFF.md`, updated `TODO.md`, commit. Tomorrow starts from there.

### 5. Hygiene rules

- Never store secrets, tokens, passwords or personal data in memory files.
- Never paste huge logs or outputs: save the file and cite the path.
- One fact = one dated line in `MEMORY.md`; no duplicates.
- `TODO.md` stays short: move the rest to a backlog.
- `HANDOFF.md` is an index, not a diary.
- Do not duplicate git: technical details belong in commits and diffs.
- If a file exceeds the limits, prune it and say so explicitly.

## Session archive (D:\piSessions)

The `session-memory` extension creates one folder per **project** session at `D:\piSessions\<project>\<date>_<session-id>`, and only when the first message is sent (not at startup). Sessions opened outside a project (home folder, Desktop, Downloads, drive root) are not archived. The folder contains:

- `SESSION.md` - id, project, cwd, opening and closing
- `AGENTS.md` - reference copy of the rules (the active ones are in `~/.pi/agent/AGENTS.md`)
- `HANDOFF.snapshot.md` - copy of the project handoff
- `PRECOMPACT.md` - notes written before each compaction

This folder is an **archive**: it does not replace the project's live memory. When a session is resumed, the extension reuses the same folder. Useful command: `/memory` (or `/memory open`).

## Expected output

At the end, list the files created or updated and one line of status. If you wrote nothing, explain why.

## Mistakes to avoid

- Creating files in every visited folder instead of the project root.
- A handoff with no paths or no concrete next steps.
- Presenting an old `HANDOFF.md` as if it were current.
- Relying on the compaction summary for details that belong in `MEMORY.md`.
