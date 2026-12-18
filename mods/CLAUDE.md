# mods/ — connection map

- If you add, rename or remove a mod, update `.claude-plugin/marketplace.json` (its `source` path) and `enabledPlugins` in `.claude/settings.json` (`<name>@apt`), because projects install mods only through that marketplace entry and enable them by that id.
- If you change the timeout output of `scripts/quiet.sh` ("fail (124)" / exit 124), also update `ENVIRONMENT_FAILURE_PATTERNS` in `mods/apt-test-guard/hooks/register.ts`, because the guard counts that text as an environment failure.
- If you change the Testing Budget in `CLAUDE.md` (one retry, hand off to the user), keep `mods/apt-test-guard/hooks/register.ts` in line, because it enforces those numbers.
- Mods are developed in a hot-reloaded folder outside the repo and copied here; the types folder the engine writes inside each mod's .claude-plugin is never committed. Bump `version` in a mod's `plugin.json` when it changes, so installed copies update.
- If a mod needs the project root, use the `cwd` of `session.start` (kept as `session.root`), never `$.session.cwd()` later on, because that follows the session shell's `cd` and once made a mod write its files inside its own hooks folder.
