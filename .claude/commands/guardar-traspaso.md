---
description: 'Guarda ya el traspaso de esta conversación (seguimiento/traspasos/<nombre>.md) para seguir en una nueva con /clear. Uso: /guardar-traspaso [nombre].'
argument-hint: '[nombre]'
---

# Guardar traspaso command

The user wants to continue in a fresh conversation now. Write the handoff the
next conversation will load. Tracking folder: `seguimiento/`, or the repository
root if the project has no `seguimiento/` folder.

Each feature or conversation has its own handoff:
`<tracking>traspasos/<name>.md`, so parallel conversations never mix. Pick the
name before step 1:

- Argument given (`$ARGUMENTS`): that name.
- This conversation started from a handoff (`/traspaso`): the same name, so
  that file is updated.
- Otherwise: propose a short name for the feature or topic of this
  conversation and confirm it with AskUserQuestion, listing the existing
  names in `traspasos/` so the user does not reuse another conversation's.

Names: lower case, letters, digits and hyphens only (`exportar-pdf`). Never
write another conversation's file. If the legacy `<tracking>traspaso.md`
belongs to this conversation, move its content to the new file and delete it.

1. Wait for running subagents and background tasks to finish, or list them as
   lost. The handoff must be complete, never a patch of an earlier one.
2. Re-read every user message in this conversation. Each instruction about how
   to work (who tests, language, style, references, anything "always"/"never")
   must be saved durably now: in your memory, or in `CLAUDE.md` /
   `docs/decisions.md` after asking with AskUserQuestion. Never rely on the
   handoff to carry a preference.
3. Update `seguimiento.md` (where we are, decisions, what the user must test)
   and the backlogs (`backlog.md`, `backlog-pendiente.md`, `backlog/`) with
   anything still open, following the content rules of the `handoff` skill
   (`.claude/skills/handoff/SKILL.md`) but in these repository files.
4. Write `<tracking>traspasos/<name>.md`, replacing that file whole (the folder
   is git-ignored; a SessionStart hook lists it in the next conversation).
   Sections:
   - "Para ti": 3-5 lines in plain Spanish for the user: where we are, what
     comes next, what they must do. No hashes, paths or jargon.
   - Next step: the exact next task and how to tell it is done.
   - Confirmed by the user vs done by Claude but NOT confirmed by the user.
     Never present the second group as done.
   - Decisions taken in this conversation: what, why, what was rejected.
   - User questions not answered yet.
   - Temporary state (device in use, data being edited, a branch waiting):
     state it as a dated fact, never as a rule. Only the user's own
     instructions are rules; quote their words.
   - Environment outside the repo: what is installed, enabled or configured on
     this machine (plugins/mods, marketplaces, tools, env vars) and how it was
     verified. Mark anything that exists only in this session (hot-reloaded dev
     folders, session-scoped paths, background processes, temporary files) as
     lost: say what must be set up again.
   - A first step: one or two short commands that check that environment
     (e.g. `claude plugin list`, `git status`), with their actual output copied
     as the expected result (run them right before writing, never from memory).
     List every scope a plugin appears in.
   - Name only files you checked exist now; for untracked or leftover files,
     say what each one is and whether to keep or delete it.
   - Verified vs assumed: which facts you checked in this session and which you
     did not.
   - Self-contained: repo paths, exact commands, no "as above" or references to
     this chat.
5. Do not commit.
6. End your reply with the "Para ti" lines and, under "❓ Necesito de ti", tell
   the user to type `/clear` and then `/traspaso <name>`.
