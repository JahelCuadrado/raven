# Prompt inicial para un proyecto nuevo

Abre esta carpeta en VS Code, activa el **modo plan** de Claude Code, rellena
«Mi idea» y pega todo lo que hay debajo de la línea.

---

Vamos a crear un proyecto nuevo partiendo de esta plantilla base. Quiero la mejor base posible para trabajar con IA (Claude Code) a largo plazo: rápida, escalable, fácil de mantener y fácil de navegar para un agente.

## Mi idea
[DESCRIBE AQUÍ LA IDEA EN 2-5 FRASES: qué es, para quién, en qué plataforma (web, móvil, escritorio, API, CLI, juego o mod, plugin…) y qué es lo mínimo que debería hacer la primera versión]

## Qué trae ya la plantilla (léelo antes de nada)
- `CLAUDE.md`: reglas de trabajo con marcadores `[...]` que hay que rellenar.
- `.claude/commands/worktree.md`: comando `/worktree` para tareas en paralelo con spec, aprobación y `rama-pruebas`.
- `.claude/commands/traspaso.md`: comando `/traspaso` para seguir en una conversación nueva desde el traspaso de la anterior; `.claude/commands/guardar-traspaso.md`: comando `/guardar-traspaso` para escribir ese traspaso cuando quieras, sin esperar al aviso (uno por funcionalidad o conversación, en `seguimiento/traspasos/`).
- `.claude/skills/`: generales (caveman, diagnose, grill-me, grill-with-docs, handoff, improve-codebase-architecture, review, tdd; versiones en `skills-lock.json`, no se editan) y propias: release, ui-design (diseño de interfaz), writing (textos para otras personas), security-pass (revisión de seguridad), los perfiles `stack-*` por tecnología (reglas, comprobaciones y formato; se cargan solos al tocar ese código) y `stack-new` (genera un perfil si falta).
- `.claude/settings.json` y los hooks de `scripts/` (scripts que Claude Code ejecuta solo, por ejemplo al terminar cada turno): verificación de los archivos cambiados, formateo al editar, mapa de conexiones, aviso de conversación demasiado larga, limpieza de backlogs tras un merge, aviso de archivos dependientes sin actualizar, búsqueda de secretos en los cambios (con `gitleaks`, si está instalado), traspaso entre conversaciones (`seguimiento/traspasos/<nombre>.md`, listados al abrir la siguiente), instrucciones para el resumen automático y recarga del seguimiento tras compactar la conversación. Son genéricos: lo propio del proyecto va en `scripts/claude-hooks.conf.sh`. Requieren `jq`; `gitleaks` es recomendado.
- `mods/` (marketplace `apt`): mods de Claude Code que se instalan desde `settings.json`. Qué hace cada uno: `README.md`, fila `mods/`.
- `scripts/quiet.sh`: ejecuta comandos ruidosos (tests, builds) mostrando solo el resultado o los errores.
- `docs/decisions.md`, `docs/vision.md`, `seguimiento/seguimiento.md`, `seguimiento/probado.md`, `seguimiento/backlog.md` y `seguimiento/backlog-pendiente.md`: plantillas vacías.

## Reglas de trabajo
- Chat en español; código, comentarios y documentación interna en inglés.
- No supongas nada. Explica en lenguaje sencillo y, si un término técnico es imprescindible, explícalo en una frase.
- Trabaja por fases. Las fases 1-3 son solo de lectura e investigación (modo plan). No crees ni modifiques ningún archivo hasta que apruebe el plan con ExitPlanMode.
- Jamás hagas commit, push ni crees un repo remoto sin que te lo pida en ese momento. Nunca te añadas como coautor.
- Si una instalación o un setup falla, para y pregúntame antes de cambiar de herramienta o de plan.
- Antes de recomendar versiones, librerías o herramientas, comprueba en la web su estado actual (última versión estable, mantenimiento, deprecaciones). Nada de recomendaciones de memoria.

## Fase 0 — Separar el proyecto de la plantilla (antes de nada)
Esta carpeta puede venir de un `git clone` de la plantilla APT. El proyecto nuevo nunca debe usar el repo de la plantilla.
1. Ejecuta `git remote -v` y `git log --oneline -5`.
2. Si algún remoto apunta a `JahelCuadrado/APT`, o el historial es el de la plantilla (commits como `chore: initial AI project template`), es un clon de la plantilla: apunta el commit de APT del que parte (`git rev-parse HEAD`), avísame y, con mi confirmación, borra `.git` y haz `git init` limpio. Quitar solo el remoto no basta, porque el historial seguiría siendo el de APT.
3. Si viene de «Use this template» (remoto propio y sin el historial de APT) o no hay `.git`, sigue sin tocar nada; el commit de APT se obtiene con `gh api repos/JahelCuadrado/APT/commits/HEAD --jq .sha`. Si ninguna de las dos formas funciona, pregúntame.
4. Regla fija: jamás hagas commit, push ni cambios contra el repo APT desde un proyecto. Si quiero el proyecto en GitHub, crea un repo nuevo con su nombre (`gh repo create`), solo con mi confirmación.

## Fase 1 — Descubrimiento (preguntas)
Sigue la fase B («Dudas y propuestas») de `.claude/commands/worktree.md`: preguntas concretas con AskUserQuestion en bloques de 3 a 5, opciones con pros y contras, la recomendada primero y el mismo criterio de recomendación. Además de sus categorías, en un proyecto nuevo cubre siempre:
- **Producto:** usuarios, problema, MVP (qué entra y qué NO entra), lo que vendrá después.
- **Stack:** lenguaje, framework, gestor de paquetes, estilos, estado, routing, backend (si hace falta), base de datos/persistencia, autenticación, hosting/despliegue. Prioriza ecosistemas maduros y bien documentados: cuanto más conocidos, mejor trabaja la IA con ellos.
- **Calidad:** tipado estricto, linter/formatter, framework de tests (unitarios, integración, E2E), CI.
- **Arquitectura:** estructura de carpetas (Clean/Hexagonal si aplica), límites entre capas.
- **Seguridad y privacidad:** secretos, validación de entradas, datos personales.
- **i18n y accesibilidad:** idiomas desde el día 1 o no.
- **Git:** nombre de la rama de versión inicial (convención `version-X.Y.Z`).

## Fase 2 — Spec (en el archivo del modo plan, concisa)
Usa el formato de la fase C («Plan») de `.claude/commands/worktree.md` para el arranque y añade:
1. **Stack elegido**, con versión exacta y motivo de cada pieza; alternativas descartadas y por qué.
2. **Arquitectura:** árbol de carpetas inicial y responsabilidad de cada capa.
3. **Modelo de datos** inicial.
4. **Presupuesto de rendimiento:** objetivos medibles (tiempo de carga, tamaño del paquete o build, etc.) y cómo se miden.
5. **Primer "vertical slice":** la funcionalidad más pequeña que atraviesa todas las capas, para validar el stack.
6. **Tareas del MVP** posteriores al arranque, en el formato de tarea de la fase C (rama, objetivo, alcance, archivos, criterios de aceptación), indicando cuáles pueden ir en paralelo y cuáles se pisan.

## Fase 3 — Plan de arranque
Pasos numerados; al terminar cada uno el proyecto debe compilar. El arranque se hace en secuencia en el checkout principal, sin worktrees: no hay commit del que partir y casi todos los pasos tocan los mismos archivos (manifiesto, lockfile, configuración). Pide aprobación con ExitPlanMode.

## Fase 4 — Ejecución (solo después de aprobar)
1. `git init` si no existe (tras la fase 0) y la rama de versión acordada. Completar `.gitignore` con lo propio del stack, `.env.example` (nunca secretos reales) y fijar la versión del runtime (`.nvmrc`/`engines` o equivalente).
2. Scaffold con el CLI oficial del framework (no a mano), sin pisar los archivos de la plantilla. Tipado estricto al máximo.
3. Linter, formatter y tests configurados, con scripts estándar: `dev`, `build`, `typecheck`, `lint`, `test`, `format`.
4. CI mínima (GitHub Actions) que ejecute `typecheck`, `lint`, `test` y `build`, más el workflow de Semgrep (análisis de seguridad por patrones) de `.claude/skills/security-pass/CI-SEMGREP.md`.
5. **Adaptar la plantilla al proyecto** (lo más importante):
   - `CLAUDE.md`: rellenar todos los `[...]` (nombre, descripción, stack, comandos) y añadir solo las reglas específicas del stack que aporten señal. Sin reglas genéricas que el código ya deje claras.
   - Mapa de conexiones: los `CLAUDE.md` por carpeta solo recogen acoplamientos ocultos ("si tocas X, revisa también Y, porque Z"). Créalos solo donde ya exista un acoplamiento real y actualiza la lista del `CLAUDE.md` raíz.
   - `docs/decisions.md`: las decisiones de esta conversación (decisión, motivo, alternativas descartadas).
   - `docs/vision.md`: las funcionalidades futuras y lo que obligan a hacer ya en el código. Si hay interfaz, crear `docs/design.md` con la skill ui-design.
   - `seguimiento/backlog.md`: las tareas del MVP de la spec (listas para `/worktree`). `seguimiento/backlog-pendiente.md`: el roadmap y lo complejo para más adelante. `seguimiento/seguimiento.md` y `seguimiento/probado.md` traen el estado de la propia plantilla: vaciarlos y dejar en `seguimiento/seguimiento.md` solo el MVP en «Dónde estamos» (formato en «Seguimiento» de `.claude/commands/worktree.md`).
   - Skills `stack-*`: elegir las que encajan con el stack (se pueden combinar varias) o generar la que falte con `stack-new`. Las que no aplican, ver «Skills» abajo.
   - `scripts/claude-hooks.conf.sh`: rellenarlo con los bloques "Verify & format" de esas skills (se suman con `+=`). Los campos se separan con "|", así que no puede haber "|" dentro de una expresión regular ni de un comando; sustituir los marcadores como `[Scheme]`. Cambiar las reglas `COUPLED_FILES` de APT por las del proyecto (o dejarlo vacío si aún no hay ninguna). Los scripts de `scripts/` no se tocan: siguen siendo genéricos.
   - Web: copiar `.claude/skills/stack-web-frontend/scripts/check-bundle-size.mjs` a `scripts/`, añadir el script `check:size` (comprueba el tamaño del paquete tras el build) y anotar el presupuesto de tamaño en `docs/decisions.md`.
   - `.claude/settings.json`: permisos para los comandos de solo lectura y los scripts del proyecto. Los mods del marketplace `apt` vienen activados en `enabledPlugins`: propón desactivar los que no aporten (por ejemplo `apt-test-guard` si el proyecto no usa dispositivos) y pregúntame. Al abrir el proyecto, Claude Code ofrece instalarlos.
   - `.claude/commands/worktree.md`: añadir en "Reglas del proyecto" las reglas propias del stack y la forma de enlazar dependencias.
   - Skills: proponer cuáles sobran para este proyecto (incluidas las `stack-*` que no aplican) y si conviene alguna nueva. No borrar sin preguntar.
   - `.claude/apt-version`: escribir el commit de APT obtenido en la fase 0 (solo el hash), para poder traer actualizaciones de la plantilla más adelante con `prompts/PROMPT-ACTUALIZAR-PROYECTO.md`.
6. Implementar el vertical slice con su test.
7. Verificar: `typecheck`, `lint`, `test` y `build` en verde, y arrancar `dev` para comprobar que funciona. Enséñame la salida real; no des nada por verificado sin evidencia.

## Fase 5 — Resumen final
- Qué se ha creado y por qué (árbol de carpetas resumido).
- Criterios de aceptación: cuáles están verificados y cuáles no (y cómo los pruebo yo).
- Los comandos que voy a usar a diario.
- Propuesta del commit inicial (Conventional Commits) y pregúntame si lo hago: `/worktree` lo necesita para crear ramas. No lo ejecutes sin mi confirmación.
- Primer lote del MVP para `/worktree`: qué tareas van juntas en paralelo y cuáles después, listo para lanzar con `/worktree <tareas>`.
