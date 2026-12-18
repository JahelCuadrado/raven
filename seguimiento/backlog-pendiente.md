# Backlog pendiente

Lo que no está en el plan de `backlog.md`: tareas que por ahora no se harían (con el motivo) y hallazgos sueltos sin ordenar. Cuando uno merezca hacerse, se mueve a su archivo de `backlog/` (o a uno nuevo) y se quita de aquí.

Regla para todas: medir o reproducir antes y después, y arreglar solo la causa demostrada.

## Hallazgos del lote 1 (2026-11-09)

- **Hook verify y versión de Node:** solo avisa si no coincide con `VERIFY_RUNTIME_VERSION_FILE`; no ejecuta `fnm use`. Opción: cambiar de versión automáticamente si hay fnm. Medir antes cuánto tarda.
- **Hook backlog-review al cambiar de rama:** mira el último merge alcanzable desde HEAD, así que cambiar a una rama con otro merge también pide una revisión. Opción: guardar un conjunto de merges ya vistos.
- **Hook remind:** si `CLAUDE_PROJECT_DIR` no existe, `cd` escribe un error en stderr (termina con 0). Ya pasaba antes del lote.
- **Windows sin probar:** sintaxis `PowerShell(...)` de los permisos, búsqueda de fnm en WinGet y rutas `C:\`. Está en la sección 2 de `seguimiento.md`.
- **Perfiles de stack sin ejecutar:** los comandos de verify/format de cada `stack-*` no se han probado con las herramientas reales (no están instaladas aquí). Probar cada uno en el primer proyecto de ese stack y corregir el perfil.
- **Placeholders en perfiles:** `[Scheme]` (iOS) y `[Project].sln` (Unity) hay que rellenarlos en el bootstrap.
- **Unity:** no hay compilación rápida por línea de comandos; el hook compila el `.sln` que genera el editor.
- **`security-pass`:** `actions/checkout@v6` en el workflow de Semgrep (ya existe v7); fijar acciones por SHA en el bootstrap.
- **Comprobador del mapa:** no revisa las rutas citadas dentro de las skills (solo `CLAUDE.md` y documentos extra). Opción: añadir las skills propias a `EXTRA_DOCUMENTS` si empiezan a citar rutas del proyecto.
- **Disparo de skills:** `ui-design` y `security-pass` se cargaron solas en sesiones limpias (2026-12-15; `ui-design` solo al construir, no en modo plan). Falta comprobar los `stack-*`.
- **Skill `release` sin frontmatter:** `.claude/skills/release/SKILL.md` empieza con `# /release`, sin `name`/`description`. Ya pasaba antes del lote. Añadirlo para que Claude Code la liste bien.
- **`.claude/apt-version` con «Use this template»:** el prompt toma el HEAD actual de APT, que puede ser más nuevo que el commit real de partida. Opción: buscar en APT el commit cuyo árbol coincide con el commit inicial del proyecto.
- **`PRE_MERGE_CHECKS` en `claude-hooks.conf.sh`:** lista de pruebas lentas (E2E, simulador, benchmarks) que `/worktree` ejecutaría siempre en `rama-pruebas`, con su timeout y su preflight, en vez de depender de que la IA se acuerde. Hacer solo si en un proyecto real se olvidan esas pruebas.
- **`apt-test-guard`, falsos positivos:** detecta `adb`, `emulator`… en cualquier parte de la línea (`grep adb log.txt` cuenta como comando de dispositivo). Opción: exigir posición de comando (inicio o tras `;`, `&&`, `|`). Solo molesta con el bloqueo ya activo.
- **Licencia de los mods:** sin `LICENSE` ni `license` en `plugin.json`. Solo hace falta para publicarlos en el directorio oficial o hacer público el repositorio (hoy es privado). 2026-12-15: el usuario eligió «Ahora no»; retomar si quiere publicar.
- **Desarrollo de mods:** se escriben en la carpeta de mods de la sesión (`~/.claude/dev-mods/<sesión>/`) y se copian a `mods/`; al cambiar uno, subir su `version` en `plugin.json` para que los proyectos se actualicen.

## Biblioteca de skills (2026-12-15)

Objetivo del usuario: tener las mejores skills publicadas ya revisadas y que cada proyecto se quede solo con las que necesita. Propuesta: carpeta aparte que Claude no carga sola (p. ej. `skills-biblioteca/`), el arranque de proyecto copia las que encajan, y una skill entra solo si gana a Claude sin ella. Ya existe en `prompts/PROMPT-NUEVO-PROYECTO.md` el paso de proponer qué skills sobran.

- **Evidencia externa:** SWE-Skills-Bench (arXiv 2603.15401): 92 de 98 skills públicas sin efecto significativo; ayudan cuando aportan conocimiento que el modelo no tiene. Auditorías: ~26 % de skills de marketplaces con vulnerabilidades. Coherente con la decisión de reimplementar en vez de instalar.
- **Ya cubiertas por la plantilla:** Superpowers (planificar, depurar, verificar), Karpathy guidelines, Matt Pocock; documentos Word/PDF/Excel/PowerPoint vienen con la cuenta de Claude.
- **Probadas (una sesión por versión, `claude -p` en copias de la plantilla):** licencias Apache 2.0 (Anthropic) y MIT (Vercel); ninguna con código peligroso.
  - `webapp-testing`: no se activó; empate (las dos arreglaron y comprobaron). Repetir solo con una tarea que necesite ver la pantalla (fallo de maquetación). Su `with_server.py` puede colgarse (stdout en PIPE sin leer).
  - `mcp-builder`: no se activó; empate (los dos servidores compilan y `sumar(2,3)=5`). Descartada.
  - `react-best-practices` (Vercel): se activó; empate (9 de 9 problemas sembrados en ambas). Recomienda la librería `better-all`. Descartada.
  - `frontend-design` (Anthropic) frente a `ui-design`: estilos distintos; la de Anthropic costó la mitad (0,64 $ frente a 1,31 $) pero inventó precios, dirección y teléfono y tiene un aviso con poco contraste; `ui-design` dejó huecos marcados y usó fondo crema. Resultado: el usuario prefirió un poco B (`frontend-design`) sin ver una mejora clara; se queda `ui-design` (ver `docs/decisions.md`).
- **Cerrado (2026-12-15):** el usuario eligió «No montarla» y después «Déjalo»: no se crea la carpeta ni se apunta la regla en `docs/decisions.md`. Reabrir solo si lo pide.
- **Cómo repetir una prueba:** copia de la plantilla con `git archive HEAD`, la skill en `.claude/skills/<nombre>/` solo en una de las dos copias, mismo prompt con «No puedo responder preguntas: decide tú lo que falte», `claude -p --dangerously-skip-permissions --output-format stream-json --verbose` en carpetas temporales, y un script propio que puntúe el resultado.
