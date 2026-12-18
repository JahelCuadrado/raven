# .claude/skills/ — connection map

- If you rename the "Security sharp edges" heading of a stack skill, also update `.claude/skills/security-pass/SKILL.md`, because it reads that exact heading.
- If you change the section format of stack profiles, change the template in `.claude/skills/stack-new/SKILL.md` and every existing stack-* profile together, because they all follow that template.
- If you rename or remove `ui-design`, update `.claude/skills/stack-web-frontend/SKILL.md`, because it tells Claude to load it for UI work.
- If you edit a skill listed in `skills-lock.json` (mattpocock/skills), its computedHash no longer matches upstream and updates stop being clean; adapt from outside instead. `handoff` stays unmodified on purpose: `scripts/claude-context-size-on-stop.sh` redirects its output to the tracking files.
- If you rename the "Device preflight" line of the stack skills, also update the Testing Budget in `CLAUDE.md` and the «Presupuesto de pruebas» in `.claude/commands/worktree.md`, because both point to it by that name.
