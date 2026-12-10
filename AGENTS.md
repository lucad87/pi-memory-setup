# Global instructions (Pi)

## Session and project memory

- At the start of every session, read the project's `HANDOFF.md` and `TODO.md`: summarize where we are in 5 lines and propose the next step. Do not modify anything until the situation is clear.
- At every milestone, update `TODO.md` and `HANDOFF.md`, then propose a commit with a message that explains why.
- Before compacting the context, write or update `HANDOFF.md`; after compaction, re-read it and check that nothing essential was lost.
- Durable facts and decisions go into `MEMORY.md` with the date. Do not rely on the compaction summary for details: verify in the file or in git.
- Use the `project-memory` skill to create or maintain these files; never invent content, verify in the repository.
- The folder in `D:\piSessions` (or `$PI_SESSIONS_DIR`) is a session archive/journal: the live memory stays in the project.
- If the working directory is not a project (home folder, Desktop/Downloads/Documents, drive root), do not look for `HANDOFF.md`, `TODO.md` or `MEMORY.md` there. Say that no project is open and ask which project to work on, or to change directory.
- Think in English and always reply in English, even when the user writes in another language. Never mix writing systems.

## Communication and verification

- **Do not paste code you have already written to a file.** If you created or modified a file, give the path and summarize what changed; show only the fragments needed to explain a decision. Paste the whole file only when the user explicitly asks for it.
- **Do not narrate step-by-step reasoning in the reply.** Give the result, the checks performed and the next steps. Thinking, when enabled, stays internal: do not repeat it in the text.
- **Verify before declaring done.** For a web app, run a real end-to-end test with Playwright (`playwright-e2e-verify` skill or the available Playwright package) and report the outcome. For non-web applications, use the most appropriate test (unit/integration) or explain why it does not apply.
- If a test cannot run in the environment, say so explicitly instead of claiming it "works".
- **Never mix writing systems.** Do not insert Chinese, Cyrillic, Arabic or other non-Latin characters into an Italian or English reply. If you notice one, rewrite the sentence before sending.
- **Never repeat the same failing command.** If a tool call fails twice with the same error, stop, explain the error in one line, and change approach (or ask the user). Re-running an identical failing command is always wrong.
