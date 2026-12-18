# APT — AI Project Template

Plantilla en blanco para empezar proyectos nuevos con Claude Code.

## Cómo usarla

1. En GitHub, «Use this template» (o clona el repo) con el nombre del proyecto nuevo.
2. Ábrelo en VS Code con Claude Code y activa el modo plan.
3. Pega el contenido de [prompts/PROMPT-NUEVO-PROYECTO.md](prompts/PROMPT-NUEVO-PROYECTO.md) con tu idea.
   Claude te pregunta la tecnología y el alcance, escribe la spec, la aprueba contigo
   y monta el proyecto adaptando esta plantilla.

Requisito: `jq` (herramienta de línea de comandos para leer JSON), que usan los hooks.
Recomendado: `gitleaks`, para que el hook de secretos revise los cambios (sin él, ese hook no hace nada).

## Cuándo usar cada prompt

- [prompts/PROMPT-NUEVO-PROYECTO.md](prompts/PROMPT-NUEVO-PROYECTO.md): para empezar un proyecto nuevo desde esta plantilla.
- [prompts/PROMPT-ACTUALIZAR-PROYECTO.md](prompts/PROMPT-ACTUALIZAR-PROYECTO.md): para traer a un proyecto ya existente
  las novedades de la plantilla. Compara con la versión de la que partió (`.claude/apt-version`)
  y propone qué copiar y qué fusionar a mano sin pisar lo propio del proyecto.
- [prompts/PROMPT-ADOPTAR-PROYECTO.md](prompts/PROMPT-ADOPTAR-PROYECTO.md): para un proyecto que **no** salió de
  esta plantilla. Analiza su stack, comandos e instrucciones para IA y adapta toda la plantilla
  a él sin tocar el código de la aplicación. Después se actualiza con el prompt anterior.

## Qué incluye

Un hook es un script que Claude Code ejecuta solo en ciertos momentos (al terminar cada turno, al editar un archivo…).

| Ruta | Para qué |
| --- | --- |
| `CLAUDE.md` | Reglas de trabajo para la IA (idioma, estilo, guardarraíles, presupuesto de contexto, git, mapa de conexiones). Tiene marcadores `[...]` que se rellenan al arrancar. |
| `scripts/CLAUDE.md`, `.claude/skills/CLAUDE.md` | Mapa de conexiones: qué más hay que cambiar al tocar esa carpeta y por qué. |
| `prompts/PROMPT-NUEVO-PROYECTO.md`, `prompts/PROMPT-ACTUALIZAR-PROYECTO.md`, `prompts/PROMPT-ADOPTAR-PROYECTO.md` | Los tres prompts (ver arriba). |
| `.claude/commands/worktree.md` | `/worktree`: preguntas → spec → aprobación → una rama y un subagente por tarea → fusión en `rama-pruebas` → `seguimiento/seguimiento.md`. |
| `.claude/commands/traspaso.md` | `/traspaso [nombre]`: en una conversación nueva, carga el traspaso elegido de `seguimiento/traspasos/` (si hay varios, pregunta cuál), comprueba el entorno y sigue donde lo dejó la anterior. |
| `.claude/commands/guardar-traspaso.md` | `/guardar-traspaso [nombre]`: escribe ya el traspaso de la conversación actual en `seguimiento/traspasos/<nombre>.md` (uno por funcionalidad o conversación, para que las conversaciones en paralelo no se mezclen), sin esperar al aviso de conversación larga. Después: `/clear` y `/traspaso <nombre>`. |
| `.claude/settings.json` | Permisos de solo lectura, registro de los hooks (`Stop` al terminar el turno, `PostToolUse` tras leer o editar, `PreCompact` antes de compactar y `SessionStart` al abrir una conversación o tras compactar) y los mods activados del marketplace `apt`. |
| `mods/` + `.claude-plugin/marketplace.json` | Mods (plugins de Claude Code) que APT publica como marketplace; cada proyecto los instala desde `settings.json`. `apt-test-guard`: bloquea las pruebas en dispositivo tras 2 fallos de conexión y te las pasa. |
| `scripts/claude-hooks.conf.sh` | Configuración de los hooks propia del proyecto (solo datos): qué comprobaciones y qué formateador usar. Vacía por defecto: sin rellenarla, los hooks no hacen nada. |
| `scripts/claude-hooks-lib.sh` | Funciones comunes que cargan todos los hooks. |
| `scripts/claude-verify-on-stop.sh` | Hook `Stop`: ejecuta las comprobaciones de la configuración (typecheck, lint, tests…) sobre los archivos cambiados. |
| `scripts/claude-format-on-edit.sh` | Hook `PostToolUse`: formatea cada archivo editado según la configuración. Nunca bloquea. |
| `scripts/claude-context-size-on-stop.sh` | Hook `Stop`: si la conversación crece mucho, pide ejecutar los pasos de `/guardar-traspaso` (guardar tus preferencias, actualizar el seguimiento y los backlogs y escribir su traspaso en `seguimiento/traspasos/`) para empezar una conversación nueva. |
| `scripts/claude-backlog-review-on-stop.sh` | Hook `Stop`: tras un merge nuevo, pide quitar de los backlogs lo que ese merge resolvió. |
| `scripts/claude-coupled-files-on-stop.sh` | Hook `Stop`: si cambia un archivo y no los que dependen de él (reglas `COUPLED_FILES` en `scripts/claude-hooks.conf.sh`: documentación, prompts, versiones), pide una vez revisarlos. |
| `scripts/claude-secrets-on-stop.sh` | Hook `Stop`: busca secretos (claves, tokens) con `gitleaks` en los archivos cambiados y pide quitarlos antes de que lleguen a un commit. Sin `gitleaks` instalado no hace nada. |
| `scripts/claude-handoff-on-start.sh` | Hook `SessionStart` (al abrir una conversación o tras `/clear`): enumera los traspasos pendientes de `seguimiento/traspasos/` (y el antiguo `seguimiento/traspaso.md`) sin cargar ninguno: cuál seguir lo eliges con `/traspaso`. |
| `scripts/claude-compact-instructions.sh` | Hook `PreCompact`: indica al resumen automático qué no debe perder (tus instrucciones, decisiones, lo confirmado y lo pendiente). |
| `scripts/claude-tracking-on-compact.sh` | Hook `SessionStart` (tras compactar la conversación): vuelve a cargar `seguimiento/seguimiento.md` en el contexto, porque el resumen de la compactación pierde detalles. |
| `scripts/check-claude-map.sh` | Comprueba que las rutas e identificadores citados en los `CLAUDE.md`, `docs/decisions.md` y `docs/vision.md` siguen existiendo. |
| `scripts/claude-map-check-on-stop.sh` | Hook `Stop`: ejecuta el comprobador del mapa y obliga a corregir entradas obsoletas. |
| `scripts/claude-map-remind.sh` | Hook `PostToolUse`: inyecta las líneas del mapa de otras carpetas que mencionan el archivo tocado, una vez por sesión. |
| `scripts/quiet.sh` | Ejecuta comandos ruidosos (tests, builds, instalaciones) mostrando solo una línea si van bien, o los errores si fallan, para no llenar el contexto de Claude. |
| `.claude/skills/` (generales) | `caveman`, `diagnose`, `grill-me`, `grill-with-docs`, `handoff`, `improve-codebase-architecture`, `review`, `tdd`, de [mattpocock/skills](https://github.com/mattpocock/skills); versiones en `skills-lock.json`. No se editan. |
| `.claude/skills/` (propias) | `release` (commit + rama de versión + push), `ui-design` (diseño de interfaz para cualquier stack, con estilos con nombre y plantilla para imágenes generadas), `writing` (textos para otras personas sin vicios de IA), `security-pass` (revisión de seguridad de los cambios; incluye el workflow de Semgrep para CI). |
| `.claude/skills/stack-*` | Perfiles por tecnología (reglas, comprobaciones y formato): `stack-web-frontend` (incluye `.claude/skills/stack-web-frontend/scripts/check-bundle-size.mjs`, control del tamaño del paquete), `stack-node-backend`, `stack-python`, `stack-go`, `stack-jvm`, `stack-dotnet`, `stack-rust`, `stack-react-native`, `stack-flutter`, `stack-ios`, `stack-android`, `stack-desktop`, `stack-game-engines`. Claude los carga solo cuando toca ese código. `stack-new` genera uno nuevo si tu tecnología no tiene perfil. |
| `docs/decisions.md` | Decisiones de diseño: decisión, motivo, descartadas. |
| `docs/guia-desarrollador.md` | Para ti, no para la IA: cómo pedir, errores comunes, frases a evitar y cómo sacar partido a la plantilla, según estudios de 2025–2026. |
| `docs/vision.md` | Hacia dónde va el proyecto, para que el código de hoy no lo bloquee. |
| `seguimiento/seguimiento.md` | Una pantalla con lo pendiente del lote: dónde estamos, decisiones abiertas y qué debes probar tú. |
| `seguimiento/probado.md` | Lo que ya has probado y confirmado, una línea por prueba. |
| `seguimiento/backlog.md`, `seguimiento/backlog/`, `seguimiento/backlog-pendiente.md` | Entrada de tareas: el plan ordenado (índice y un archivo por lote) y lo complejo o no planificado (para más adelante). |
| `.claude/apt-version` | Se crea al arrancar el proyecto: el commit de APT del que parte, para poder actualizarlo después. |
| `.editorconfig`, `.gitignore` | Base mínima; el resto lo añade el stack. |
