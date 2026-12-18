# Prompt para adoptar la plantilla en un proyecto existente

Para proyectos que **no** se crearon con APT. Abre el proyecto en VS Code, activa
el **modo plan** de Claude Code y pega todo lo que hay debajo de la línea.
Después de adoptarla, las actualizaciones futuras se traen con
`prompts/PROMPT-ACTUALIZAR-PROYECTO.md`.

---

Quiero adoptar en este proyecto la plantilla APT (https://github.com/JahelCuadrado/APT): sus reglas de trabajo con IA, hooks, skills, comandos y documentos de seguimiento. El proyecto ya existe y no salió de la plantilla: adapta APT al proyecto, nunca el proyecto a APT.

## Reglas de trabajo
- Chat en español; código, comentarios y documentación interna en inglés.
- No supongas nada. Explica en lenguaje sencillo y, si un término técnico es imprescindible, explícalo en una frase.
- Las fases 1-4 son solo de lectura (modo plan). No crees ni modifiques ningún archivo del proyecto hasta que apruebe el plan con ExitPlanMode. La única escritura permitida antes es el clon de APT de la fase 2, fuera del proyecto.
- No cambies el código de la aplicación ni su comportamiento. No reformatees ni «arregles» el código existente: los hooks solo actúan sobre lo que se cambie a partir de ahora.
- Lo que ya tenga el proyecto (`CLAUDE.md`, `AGENTS.md`, `.cursorrules`, `.claude/`, linters, CI, convenciones de ramas) se respeta y se fusiona, nunca se sobrescribe.
- Jamás hagas commit ni push sin que te lo pida en ese momento, y nunca contra el repo APT. Nunca te añadas como coautor.
- Antes de recomendar versiones o herramientas, comprueba en la web su estado actual.
- Si algo falla, para y pregúntame antes de cambiar de plan.

## Fase 1 — Conocer el proyecto
1. `git status`, `git remote -v`, `git branch -a` y `git log --oneline -15`. Si hay cambios sin commit, avísame antes de seguir.
2. Detecta el stack: manifiestos y lockfiles (`package.json`, `Cargo.toml`, `pyproject.toml`, `go.mod`, `*.csproj`, `build.gradle*`, `pubspec.yaml`, `project.godot`…), versión del runtime fijada y gestor de paquetes.
3. Detecta los comandos reales de dev, build, typecheck, lint, test y format, y ejecuta los de verificación con la salida recortada (por ejemplo `2>&1 | tail -40`) para saber si hoy pasan. Los fallos que ya existan se anotan; no se arreglan.
4. Lee las instrucciones para IA que ya existan (`CLAUDE.md` en cualquier carpeta, `AGENTS.md`, `.cursorrules`, `.github/copilot-instructions.md`) y `.claude/` (settings, skills, comandos, hooks).
5. Mira la estructura de carpetas, la CI, la documentación y las convenciones de ramas y commits del historial.
6. Busca acoplamientos ocultos para el mapa de conexiones: código generado, lado nativo, copias de seguridad o sincronización, interfaces paralelas, trampas de build. Usa subagentes Explore si el proyecto es grande.

## Fase 2 — Obtener APT
1. Clona APT en una carpeta temporal nueva fuera del proyecto (`mktemp -d`): `gh repo clone JahelCuadrado/APT <carpeta>` o `git clone https://github.com/JahelCuadrado/APT <carpeta>`. Apunta su commit (`git rev-parse HEAD`).
2. Lee su `README.md`, `CLAUDE.md`, `prompts/PROMPT-NUEVO-PROYECTO.md` (fase 4, paso 5: cómo se adapta cada pieza) y las skills `stack-*` que encajen con el stack detectado.

## Fase 3 — Qué entra y cómo
Para cada pieza de APT, decide: adoptar tal cual, adaptar, fusionar con lo existente u omitir (con motivo).
- **`CLAUDE.md`:** si ya existe, fusionar: conservar sus reglas, añadir las de APT que falten sin duplicar y resolver contradicciones preguntándome. Rellenar los `[...]` con lo detectado en la fase 1.
- **Hooks y scripts:** copiar los `scripts/` genéricos y rellenar `scripts/claude-hooks.conf.sh` con los bloques "Verify & format" de las skills `stack-*` del proyecto, ajustados a sus comandos y carpetas reales (campos separados por "|", sin "|" dentro). `COUPLED_FILES` empieza vacío; las reglas de APT no se copian. Si el stack no tiene perfil, generarlo con `stack-new`.
- **`.claude/settings.json`:** fusionar `allow`, `deny` y `hooks` con lo que ya haya, y añadir el marketplace `apt` (`extraKnownMarketplaces`) con los mods que apliquen en `enabledPlugins` (`apt-test-guard` solo si hay dispositivos).
- **Skills y comandos:** las generales y las propias de APT (`ui-design` solo si hay interfaz; `writing`; `security-pass`), solo las `stack-*` que apliquen, `/traspaso` y `/guardar-traspaso` (traspaso entre conversaciones) y `/worktree` con su sección «Reglas del proyecto» adaptada (ramas, dependencias, comandos). Si el proyecto usa otra convención de ramas, pregúntame si se mantiene o se adopta la de APT (`version-X.Y.Z`, `feature/*`, `fix/*`).
- **Documentos:**
  - `docs/decisions.md`: con las decisiones que se ven en el código o en el historial, cada una marcada como «deducida» hasta que la confirme;
  - `docs/vision.md`: lo que te pregunte en la fase 4;
  - `seguimiento/seguimiento.md` (solo lo pendiente), `seguimiento/probado.md` (vacío), `seguimiento/backlog.md`, `seguimiento/backlog-pendiente.md`: con los TODO, issues o pendientes que encuentres.
- **Mapa de conexiones:** un `CLAUDE.md` por carpeta solo donde haya un acoplamiento real encontrado en la fase 1, y su lista en el `CLAUDE.md` raíz.
- **Extras según el stack:** presupuesto de tamaño (web con Vite), workflow de Semgrep si hay GitHub Actions, entradas de `.gitignore` y `.editorconfig` si no chocan con lo que ya hay.
- **`.claude/apt-version`:** el commit de APT de la fase 2.

## Fase 4 — Propuesta
1. Tabla con una fila por pieza: qué es, decisión (adoptar, adaptar, fusionar u omitir), archivos que toca, riesgo.
2. Lista de fallos que ya existían en los checks (no se arreglan en esta adopción; propón llevarlos a `seguimiento/backlog-pendiente.md`).
3. Dudas con AskUserQuestion en bloques de 3 a 5, opciones con pros y contras y la recomendada primero. Incluye siempre: convención de ramas, visión del producto (para `docs/vision.md`) y qué hacer con las instrucciones para IA que ya existan.
4. Pide aprobación con ExitPlanMode.

## Fase 5 — Ejecución (solo después de aprobar)
1. Crea una rama para la adopción (por ejemplo `feature/adopt-apt`) desde la rama principal del proyecto.
2. Aplica las piezas en este orden, comprobando cada una antes de pasar a la siguiente:
   1. scripts y `claude-hooks.conf.sh`;
   2. `settings.json`;
   3. `CLAUDE.md` y mapa;
   4. skills y comandos;
   5. documentos;
   6. extras.
3. No borres nada del proyecto. Si una pieza suya queda sustituida (por ejemplo, un `.cursorrules` cuyo contenido ya está en `CLAUDE.md`), pregúntame antes de quitarla.
4. Borra el clon temporal de APT.

## Fase 6 — Verificación y resumen
1. `bash -n scripts/*.sh`, `jq . .claude/settings.json` y `scripts/check-claude-map.sh`.
2. Simula cada hook con un JSON de ejemplo por la entrada estándar. Para el hook verify, haz un cambio trivial en un archivo de código, comprueba que lanza los checks configurados y deshaz el cambio.
3. Ejecuta los checks del proyecto y compáralos con la fase 1: no debe aparecer ningún fallo nuevo.
4. Resumen: qué se adoptó, qué se adaptó, qué se omitió y por qué; qué debo probar yo (en `seguimiento/seguimiento.md`, sección 2).
5. Propón commits atómicos (Conventional Commits). No los ejecutes sin mi confirmación.
