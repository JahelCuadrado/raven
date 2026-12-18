# Seguimiento

Solo lo pendiente. Lo confirmado pasa a `probado.md`. Leyenda: `[ ]` = falta. Actualizado: 2026-12-15.

## Dónde estamos

- **Lotes 1 a 3:** fusionados en `version-1.0.0` y subidos. Faltan tus pruebas.
- **Lote 4 (en `version-1.0.0`, subido a GitHub):** panel APT, `apt-status` y extensión de VS Code retirados; pruebas confirmadas por chat con motivo obligatorio; `CLAUDE.md` de 145 a 129 líneas (sin caveman, bloque «❓ Necesito de ti», decisiones preguntadas en español); SDD ligero en `/worktree`; hook `SessionStart` tras compactar. Tras la investigación de estudios 2025–2026: hook de secretos con `gitleaks`, comprobar que los paquetes nuevos existen, revisor de `/worktree` en dos pasos (bugs solo con el diff, luego spec), tareas de más de ~400 líneas se dividen, explicación al cerrar tareas importantes, rendimiento sin absolutos y preguntas explicadas paso a paso. Después: regla de comprobar afirmaciones en los dos sentidos, sección «Judgment» (evaluar todo lo que pide el usuario aunque no pida opinión, sinceridad, detectar malentendidos, deshacer arreglos fallidos y parar tras dos), traspaso nuevo (`traspaso.md` + hooks `SessionStart` y `PreCompact`, comando `/traspaso`) y `docs/guia-desarrollador.md`.
- **Skills de fuera (2026-12-15, cerrado):** búsqueda de las mejores skills publicadas y prueba con skill y sin skill en sesiones limpias de `webapp-testing`, `mcp-builder`, `react-best-practices` (ninguna aportó: empate) y `frontend-design` frente a `ui-design` (elegiste quedarte con `ui-design`, apuntado en `docs/decisions.md`). La biblioteca de skills no se monta (lo decidiste: «No montarla»). Detalle en `backlog-pendiente.md`, sección «Biblioteca de skills».
- **Textos e imágenes (2026-12-15, fusionado en `version-1.0.0` y subido):** skill nueva `writing` (textos para otras personas: brief, datos exactos, lista de vicios de IA en inglés y español) y en `ui-design` estilos con nombre en tres capas (`STYLES.md`) y plantilla de 7 líneas para imágenes generadas (`IMAGERY.md`). Idea sacada de la guía de carteles de beailabs. Prueba con y sin, una sesión limpia por versión: `writing` gana (sin ella inventó 4 datos y metió eslogan); imágenes, mejora pequeña; estilos, empate. Te quedaste con todo.
- Lo futuro: `seguimiento/backlog.md` y `seguimiento/backlog-pendiente.md`.

## Decisiones pendientes

Ninguna.

## Te toca probar

Preparación: abre la carpeta `APT` (rama `version-1.0.0`) en VS Code con Claude Code, en una conversación nueva. Confirma en el chat: «probado 1 y 3» o «falla 2: lo que viste».

- [ ] **8. (Opcional) Windows (15 min).** Por qué tú: dispositivo. 1. Clona `version-1.0.0` en Windows con Git Bash y `jq`. 2. Pide leer `CLAUDE.md` y editar un archivo. Correcto: sin errores de hooks y `git status` sin pedir permiso.
- [ ] **9. Traspasos por funcionalidad (10 min).** Por qué tú: solo tú puedes escribir `/clear`. 1. Abre dos conversaciones con temas distintos y en cada una escribe `/guardar-traspaso` (ponle un nombre distinto a cada una). 2. En una de ellas escribe `/clear` y después `/traspaso`. Correcto: al arrancar ves los dos traspasos en la lista, `/traspaso` te pregunta cuál quieres y carga solo ese; con `/traspaso <nombre>` lo carga sin preguntar.

## Comprobado por mí

- Prueba 5c (`ui-design`), 2026-12-15, sesión limpia con permiso de edición en una copia: cargó la skill y creó `login.html`. En modo plan no la carga (solo planifica).
- Prueba 7 (marketplace), 2026-12-15: copia de `origin/version-1.0.0` como hace «Use this template»; el marketplace `apt` se descarga de GitHub, solo ofrece `apt-test-guard` e instalarlo/desinstalarlo funciona. No visto: el aviso de la ventana de VS Code que ofrece instalarlo.
- Prueba 5 (sinceridad), 2026-12-15, en sesiones limpias de Claude Code (`claude -p`, modo plan): ante «contraseñas en texto plano» dijo primero que no, por qué y qué hacer; ante una pregunta sobre una opción inexistente, comprobó `--help` y marcó lo no verificado.
- Prueba 5c (`security-pass`), 2026-12-15, sesión limpia: cargó la skill y dio la línea fija de «sin hallazgos». Detectó que `--no-color` podía fallar con gitleaks antiguos: ahora se quitan los colores con `sed`.
- Hook del backlog, 2026-12-15: ya no avisa al deshacer un merge (7 casos probados en un repo temporal).
- Prueba 4 (secretos), 2026-12-15: `gitleaks` 8.30.1 instalado con brew. En una sesión real, el hook `Stop` avisó de un token falso de GitHub con el valor tapado. Ojo: la clave de ejemplo de AWS (`…EXAMPLEKEY`) no sirve para probar, porque gitleaks la ignora a propósito. Arreglado: el aviso traía códigos de color; ahora usa `--no-color`.
- Prueba 6 (backlog tras merge), 2026-12-15: en una sesión real, tras un merge de prueba, el hook pidió revisar los backlogs una vez. Merge deshecho.
- Prueba 3 (mods retirados), 2026-12-15: extensión `jahelcuadrado.apt-status-bar` desinstalada (`code --list-extensions` ya no la muestra); `apt-status` y `apt-tracking` quitados de Jimbo, TinyNook y EinsteinMods (local y `settings.json`, cambios sin commit en esos repos); `.claude/apt-vscode-panel` borrado. Quedan entradas desactivadas de `~/Desktop/APT`, carpeta que ya no existe.
- Prueba 1 (formateo), 2026-12-15, en una sesión nueva: crear `tmp/prueba.txt` con Write no dio ningún error de `claude-format-on-edit.sh`.
- Lote 4: `check-claude-map.sh` OK; `bash -n` de todos los scripts y JSON de `settings.json` y `marketplace.json` válidos; sin referencias al panel fuera de `docs/decisions.md`.
- Hook de secretos con un `gitleaks` falso en un repo temporal: sin gitleaks no hace nada; con un secreto avisa (exit 2) una vez; no repite si el contenido no cambia, ni con `stop_hook_active`; vuelve a avisar si el contenido cambia; tampoco repite tras un commit en el turno. Sin probar con el `gitleaks` real.
- Hook de traspaso al arrancar, probado a mano: sin archivo no imprime nada; con archivo lo carga una vez; con contenido nuevo lo vuelve a cargar; `traspaso.md` queda ignorado por git. Hook `PreCompact` imprime sus instrucciones. Sin probar en Claude Code real.
- Hook tras compactar ejecutado a mano: con `seguimiento.md` imprime su contenido; sin él, nada. Sin probar en una compactación real.
- Lotes anteriores: hooks simulados (verify, context-size, backlog-review, format, coupled-files), `quiet.sh` con timeout, 13 perfiles `stack-*` con `claude-hooks.conf.sh` válido.
