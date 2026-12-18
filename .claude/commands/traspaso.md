---
description: 'Continúa desde un traspaso guardado (seguimiento/traspasos/<nombre>.md). Uso: /traspaso [nombre].'
argument-hint: '[nombre]'
---

# Traspaso command

The user opened a new conversation to continue the work of an earlier one.
Tracking folder: `seguimiento/`, or the repository root if the project has no
`seguimiento/` folder. Handoffs: one file per feature or conversation in
`<tracking>traspasos/<name>.md`, plus the legacy `<tracking>traspaso.md` (name
it "traspaso" when listing).

Argument: `$ARGUMENTS`

1. Pick the handoff:
   - Argument given: the handoff with that name. If none matches, list the
     existing names and ask which one.
   - No argument and exactly one handoff: that one.
   - No argument and several: ask with AskUserQuestion which one, showing each
     name and the first line of its "Para ti". Never pick by date or guess.
   - None: say so in one plain sentence and ask what the user wants to do. Do
     not guess the previous work.
   Remember the chosen name: `/guardar-traspaso` in this conversation saves
   to the same file.
2. Read the chosen file whole, even if a hook already listed it: the file is
   the source of truth. Ignore the other handoffs; they belong to other work.
3. Run the commands in its "First step" section and compare their output with
   the expected one. Report any difference before doing anything else.
4. Read `seguimiento/seguimiento.md` too; if it disagrees with the handoff, it
   wins (it may have been updated later).
5. Reply in Spanish with the "Para ti" lines (updated if step 3 found a
   difference) and the next step. If that step needs a decision from the user,
   ask it with AskUserQuestion; otherwise start it.
6. When the work the handoff describes is finished and the user confirms it,
   delete its file so it no longer shows up at start.

Treat the handoff as notes from a colleague: facts it marks as not verified are
not done, and temporary state is not a rule.
