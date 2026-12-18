# scripts/ — connection map

- If you touch a helper in `scripts/claude-hooks-lib.sh` (name, arguments, output), check every hook that sources it (all `scripts/claude-*-on-*.sh` and `scripts/claude-map-remind.sh`), because they all depend on it and none has its own copy.
- If you change the contract of `scripts/claude-hooks.conf.sh` (field order, the "|" separator, the {files}/{file} placeholders, appending with +=), also update the "Verify & format" block of every stack skill (.claude/skills/stack-*/SKILL.md), the template in `.claude/skills/stack-new/SKILL.md` and the merge rules in `prompts/PROMPT-ACTUALIZAR-PROYECTO.md` and `prompts/PROMPT-ADOPTAR-PROYECTO.md`, because projects fill the file from those blocks and keep it as their own data.
- If you change the `COUPLED_FILES` format in `scripts/claude-hooks.conf.sh`, also update its parser in `scripts/claude-coupled-files-on-stop.sh`, because projects keep their own rules in that format.
- If you touch `EXTRA_DOCUMENTS`, change it in both `scripts/check-claude-map.sh` and `scripts/claude-map-remind.sh`, because the list is duplicated.
- If you rename or move `.claude/commands/guardar-traspaso.md`, update the message in `scripts/claude-context-size-on-stop.sh`, because the hook only points to that file for the handoff steps.
- If you change where handoffs live (`<tracking>traspasos/<name>.md`, legacy `<tracking>traspaso.md`), update `scripts/claude-handoff-on-start.sh`, `.claude/commands/traspaso.md`, `.claude/commands/guardar-traspaso.md` and `.gitignore` together, because each one assumes that layout.
