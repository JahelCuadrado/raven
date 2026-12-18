# Prompt para traer novedades de la plantilla a un proyecto

Abre el proyecto (no la plantilla) en VS Code, activa el **modo plan** de Claude
Code y pega todo lo que hay debajo de la línea.

---

La plantilla APT (https://github.com/JahelCuadrado/APT), de la que partió este proyecto, se ha actualizado. Revisa qué hay nuevo y propón cómo traerlo a este proyecto sin perder nada de lo que es propio de él.

## Reglas de trabajo
- Chat en español; código, comentarios y documentación interna en inglés.
- No supongas nada. Explica en lenguaje sencillo y, si un término técnico es imprescindible, explícalo en una frase.
- Las fases 1-4 son solo de lectura (modo plan). No crees ni modifiques ningún archivo del proyecto hasta que apruebe el plan con ExitPlanMode. La única escritura permitida antes es el clon de APT de la fase 2, fuera del proyecto.
- Jamás hagas commit ni push sin que te lo pida en ese momento, y nunca contra el repo APT. Nunca te añadas como coautor.
- Si algo falla (clonar, una comprobación), para y pregúntame antes de cambiar de plan.

## Fase 1 — Contexto del proyecto
1. Lee `CLAUDE.md`, `seguimiento/seguimiento.md`, `docs/decisions.md` y `.claude/apt-version` (el commit de APT del que parte el proyecto).
2. Lista `.claude/skills/` y `scripts/`, y anota qué skills `stack-*` usa el proyecto.
3. Revisa `git log` en busca de cosas de la plantilla que el proyecto quitó a propósito.

## Fase 2 — Obtener la versión nueva de APT
1. Clona APT en una carpeta temporal nueva fuera del proyecto (`mktemp -d`), nunca dentro: `gh repo clone JahelCuadrado/APT <carpeta>` o `git clone https://github.com/JahelCuadrado/APT <carpeta>`.
2. Ese clon es solo de lectura: ni commits ni push.

## Fase 3 — Qué ha cambiado
1. En el clon: `git diff <apt-version>..HEAD --stat` y después el diff de cada archivo. Si no hay `.claude/apt-version`, compara el contenido de los archivos del proyecto con los de APT y avísame de que la comparación es menos precisa.
2. Agrupa los cambios:
   - hooks y scripts (`scripts/`);
   - `.claude/settings.json` (permisos, hooks y mods en `enabledPlugins`). Los mods se instalan desde el marketplace `apt`, no se copian; aquí solo cuentan los mods nuevos de `.claude-plugin/marketplace.json` y los que cambiaron de nombre;
   - reglas de `CLAUDE.md`;
   - skills nuevas o cambiadas: de las `stack-*`, solo las de los stacks del proyecto, más cualquier `stack-*` nueva que ahora encaje con él;
   - comandos (`.claude/commands/`);
   - documentos de seguimiento (`seguimiento/seguimiento.md`, `seguimiento/probado.md`, backlogs, `docs/`). Si el proyecto usa el formato antiguo de `seguimiento/seguimiento.md` (secciones «Hecho», «Registro», «Limitaciones»), propón migrarlo: lo confirmado a `seguimiento/probado.md`, las limitaciones a `docs/decisions.md` y el registro se descarta (está en `git log`);
   - prompts (ahora en `prompts/`).
   - Ubicación: si el proyecto tiene `seguimiento.md`, `probado.md`, `backlog.md`, `backlog-pendiente.md` o `backlog/` en la raíz, propón moverlos con `git mv` a `seguimiento/`, y los `PROMPT-*.md` a `prompts/`. Los mods y hooks siguen leyendo la raíz si no existe `seguimiento/seguimiento.md`, así que no corre prisa, pero no mezcles las dos ubicaciones.
3. Detecta qué archivos personalizó el proyecto: compara su copia con la versión antigua de APT (`git show <apt-version>:<ruta>` en el clon). Igual = sin tocar; distinta = personalizado. En las skills de `skills-lock.json`, un `computedHash` distinto entre versiones indica que la skill cambió en su origen.

## Fase 4 — Propuesta
1. Una tabla con una fila por cambio: cambio, ¿aplica a este proyecto?, cómo se integra (copiar o fusionar a mano), riesgo.
2. Las dudas, con AskUserQuestion en bloques de 3 a 5, opciones con pros y contras y la recomendada primero.
3. Pide aprobación con ExitPlanMode.

## Fase 5 — Ejecución (solo después de aprobar)
1. Archivos genéricos que el proyecto no ha tocado: se copian de APT tal cual.
2. Archivos personalizados o propios del proyecto: se fusionan a mano, nunca se sobrescriben. Entre ellos:
   - `CLAUDE.md`: conservar los marcadores ya rellenados y las reglas propias; añadir las reglas nuevas y aplicar también las que APT quitó, juntó o reescribió, salvo en las líneas que el proyecto personalizó (esas, pregúntame).
   - `scripts/claude-hooks.conf.sh`: conservar la configuración del proyecto; si cambió el formato (orden de campos, separador "|", marcadores), adaptarla. Si falta `COUPLED_FILES`, añadirlo vacío; las reglas de APT no se copian.
   - `.claude/settings.json`: fusionar `allow`, `deny`, `hooks`, `extraKnownMarketplaces` y `enabledPlugins` sin perder entradas del proyecto (ni reactivar un mod que el proyecto desactivó).
   - `.gitignore`: conservar lo del proyecto y añadir las entradas nuevas de APT y quitar las que APT ya no usa.
   - `docs/decisions.md`, `docs/vision.md`, `seguimiento/seguimiento.md`, `seguimiento/probado.md`, `seguimiento/backlog.md`, `seguimiento/backlog-pendiente.md`, los `CLAUDE.md` por carpeta y las skills personalizadas.
3. Respeta las decisiones del proyecto: no vuelvas a añadir lo que quitó a propósito (míralo en `docs/decisions.md` y en `git log`).
4. Mods, en la máquina:
   - Ejecuta `claude plugin list` y anota en qué ámbitos aparece cada mod `@apt` (project, local…).
   - `claude plugin marketplace update apt` y, por cada mod y cada ámbito en que aparezca, `claude plugin update <mod>@apt --scope <ámbito>`. Un mod `@apt` que ya no esté en el marketplace (como `apt-status` y `apt-tracking`, retirados) se desinstala con `claude plugin uninstall <mod>@apt --scope <ámbito>` y se quita de `enabledPlugins` en `.claude/settings.json`. Si está instalada la extensión antigua de VS Code de APT (`code --list-extensions | grep -i apt`), desinstálala con `code --uninstall-extension jahelcuadrado.apt-status-bar`. Vuelve a ejecutar `claude plugin list` y enséñame las versiones.
   - Al terminar, pídeme que recargue la ventana de VS Code.
5. Actualiza `.claude/apt-version` con el commit nuevo de APT (`git rev-parse HEAD` en el clon).
6. Borra el clon temporal.

## Fase 6 — Verificación y resumen
1. `bash -n` sobre cada script cambiado, `jq . .claude/settings.json` y `scripts/check-claude-map.sh`.
2. Simula cada hook cambiado pasándole un JSON de ejemplo por la entrada estándar y enséñame la salida.
3. Ejecuta las comprobaciones del proyecto (typecheck, lint, tests, build) y enséñame la salida real.
4. Resumen: qué ha cambiado, qué se copió, qué se fusionó y qué debo probar yo.
5. Propón un mensaje de commit (Conventional Commits). No lo ejecutes sin mi confirmación.
