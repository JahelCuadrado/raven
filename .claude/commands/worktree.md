---
description: 'Ejecuta tareas en paralelo usando worktrees con ramas legibles y las fusiona en una rama de pruebas unificada.'
---

# Worktree command

Tienes las siguientes tareas solicitadas por el usuario:

$ARGUMENTS

Sigue estrictamente este flujo de trabajo.

## Convenciones

- **Rama principal:** la rama actual si coincide con `version-*` (la versión activa). Nunca `main`/`develop`.
- **Ramas:** `feature/<nombre-descriptivo>` o `fix/<nombre-descriptivo>`, semánticas y legibles. Sin códigos aleatorios ni nombres genéricos.
- **Ruta del worktree:** `../<nombre-del-repo>-worktrees/<nombre-descriptivo>`.
- **Dependencias:** seguir la sección "Worktree dependencies" de la skill `stack-*` activa. Por defecto, enlazar al repo principal (en JS: `ln -s <repo-principal>/node_modules <worktree>/node_modules`), solo si la tarea no cambia `package.json` ni el lockfile. Nunca enlazar un `.venv` de Python: con instalación editable importaría el código del repo principal; usar `uv sync --frozen`.
- **Mensaje de merge:** `merge: <rama> into rama-pruebas`.
- **Commits autorizados:** invocar este comando autoriza commits atómicos (Conventional Commits) en cada rama de tarea y los merges sobre `rama-pruebas`. Nada más: sin push, sin tocar la rama principal.

## Reglas del proyecto (pasarlas a cada subagente)

- Las reglas de `CLAUDE.md` y de los `CLAUDE.md` de cada carpeta que toque la tarea (mapa de conexiones).
- Las decisiones de `docs/decisions.md` que afecten a la tarea.
- Prioridad absoluta: rendimiento (lo que aplique al proyecto: arranque o carga, trabajo repetido, uso de memoria, red mínima, local-first) y escalabilidad. Buenas prácticas de experto, cambios quirúrgicos, sin documentación ni archivos innecesarios.

## Comunicación con el usuario

- Explica todo de forma sencilla y paso a paso: dudas, opciones con pros y contras, progreso y resumen final.
- Lenguaje claro, sin jerga innecesaria; si un término técnico es imprescindible, explícalo en una frase.

## Seguimiento (`seguimiento/seguimiento.md` y `seguimiento/probado.md`)

`seguimiento/seguimiento.md` es **una sola pantalla con lo que falta** del lote actual. Nunca guarda lo ya hecho. Se mantiene en cada uso del comando sin que el usuario lo pida. `seguimiento/backlog.md` y `seguimiento/backlog-pendiente.md` son la entrada de tareas; `seguimiento/seguimiento.md`, lo pendiente de cerrar.

**Estructura de `seguimiento/seguimiento.md`** (respetarla; si no existe, crearlo así). Máximo unas 60 líneas: si crece más, el fallo es del archivo y se recorta.

- **Cabecera:** leyenda (`[ ]` = falta) y fecha de última actualización.
- **Dónde estamos:** dos a cuatro líneas: lote y rama (y si está fusionado en la rama principal); qué falta para cerrarlo, en orden; avisos para fusionar ramas (cambios que viven en un commit de fusión), si los hay.
- **Decisiones pendientes:** preguntas abiertas, cada una con su recomendación. Al responderlas se quitan; si la decisión tiene un motivo real, preguntar con `AskUserQuestion` si se guarda en `docs/decisions.md`, explicando en español y con palabras sencillas qué se decidió, por qué, qué se descartó y qué cambia en la práctica (la entrada se escribe en inglés).
- **Te toca probar:** **solo** lo que necesita al usuario (ver «Presupuesto de pruebas»):
  - una línea por prueba, numerada y **ordenada de la más rápida a la más larga**: `- [ ] **N. Título (T min).** Por qué tú: <motivo>.` seguida de sus pasos; el motivo es uno de la lista cerrada del «Presupuesto de pruebas»; la preparación común se dice una vez antes; cada punto indica su rama si hace falta;
  - una checklist redactada como acciones y resultados visibles (❌ "funciona el filtro" → ✅ "al escribir «rojo» en el buscador, la lista muestra solo los 3 elementos rojos");
  - **cada prueba, paso a paso:** dónde ir y qué preparar; pasos numerados con acciones concretas (incluidas recargar, cerrar del todo, perder la conexión…); resultado correcto y qué indicaría un fallo; sin jerga.
    - ❌ "guardar sin conexión funciona" → ✅ "1. Abre un documento de prueba. 2. Desconecta la red. 3. Cambia el título y pulsa Guardar. 4. Vuelve a conectar. Correcto: en menos de 5 s aparece «Guardado» y el título nuevo sigue tras recargar. Fallo: aparece un error o el título vuelve al anterior.";
  - dónde está desplegado o instalado; lo opcional, marcado «(Opcional)»; la limpieza que solo puede hacer el usuario, en una línea aparte.
- **Comprobado por mí:** lo que el agente verificó y espera confirmación, una línea por punto con cómo se comprobó.

**`seguimiento/probado.md`:** lo ya confirmado, lo más nuevo arriba, una línea por prueba: `- AAAA-MM-DD · <rama> · <qué se probó>`. Solo se escribe con confirmación explícita del usuario. No se lee salvo que se pregunte por algo ya probado.

**Lo demás no va en el seguimiento:** limitaciones aceptadas → `docs/decisions.md` (sección «Accepted limitations»); mejoras, causas de fondo y hallazgos → backlogs; historial → `git log`.

**Backlogs** (en `seguimiento/`):

- `seguimiento/backlog.md`: índice corto del plan, en lotes de poca o media duración (sin partir tareas), cada uno en `seguimiento/backlog/<n>-<nombre>.md`; cada tarea dice qué es, por qué va en ese puesto, tiempo aproximado, qué hay que decidir antes y cómo se da por hecha. Al terminar un lote, se quita su archivo y su fila del índice.
- `seguimiento/backlog-pendiente.md`: lo que no está en el plan (con el motivo) y los hallazgos sueltos. Los hallazgos nuevos van aquí; si uno merece entrar en el plan, proponer en qué puesto.
- Cada tarea con detalle suficiente para retomarla en una conversación nueva: contexto, evidencia y mediciones, archivos, opciones y cómo verificarla.

**Cuándo actualizarlo:**

- **Fase A:** leer `seguimiento/seguimiento.md`, `seguimiento/backlog.md` y `seguimiento/backlog-pendiente.md` antes de nada.
- **Al aprobar el plan:** anotar el lote en «Dónde estamos».
- **Tras cada merge en `rama-pruebas`:** lo que solo puede probar el usuario va a «Te toca probar»; lo verificado por el agente, a «Comprobado por mí».
- **Tras cada corrección o arreglo:** reescribir el punto afectado (no duplicarlo) y quitar en el acto lo arreglado de cualquier lista de pendientes.
- **Al instalar o desplegar:** anotar dónde y comprobar que se ejecuta la versión nueva.
- **Las pruebas se confirman por chat:** al añadir pruebas, mostrarlas también en el bloque «❓ Necesito de ti» al final de la respuesta, con cómo responder: «probado 1 y 3» o «falla 2: lo que viste».
- **Cuando el usuario confirme** algo ("probado 1 y 3", "ya está", "tarea X probada"): quitarlo de `seguimiento/seguimiento.md` y añadir su línea a `seguimiento/probado.md`, exactamente lo que confirma. Nunca sin su confirmación explícita. Si algo solo se probó en parte, corregirlo y decirlo. Si dice que falla, la prueba se queda en la lista y se investiga el fallo.
- **Hallazgos de los subagentes:** a `docs/decisions.md` o a los backlogs, según lo anterior. Nunca se pierden en el chat.
- **Cuando pregunte qué falta,** responder desde `seguimiento/seguimiento.md`. Si no queda claro en el archivo, el fallo es del archivo: reorganizarlo.

**Probar antes de pedir:** el agente prueba todo lo que pueda probar él dentro del presupuesto: en el entorno real con datos de prueba, o en uno aislado (base de datos o servidor de prueba, mundo de prueba…) cuando haya que borrar o reemplazar datos. Si una prueba queda bloqueada por algo del usuario, pedirle que lo resuelva él.

**Presupuesto de pruebas** (para no gastar tiempo ni tokens en pruebas que el usuario hace antes):

- **Reparto en el plan:** cada criterio de aceptación dice quién lo prueba y cuánto se tarda. Va al usuario solo con uno de estos motivos (lista cerrada):
  - **dispositivo:** necesita interacción física en un dispositivo, o no está disponible para el agente (preflight fallido);
  - **tu ojo:** necesita su juicio visual, de UX o de sensaciones;
  - **tu cuenta:** necesita una cuenta, credenciales o datos reales que el agente no tiene;
  - **coste:** el agente tardaría más del doble que él (indicar los dos tiempos).
  Si ningún motivo encaja, la prueba es del agente.
- **Comprobación previa:** antes de probar en un dispositivo, simulador, emulador o servicio externo, un solo comando corto que confirme que está disponible (el «Device preflight» de la skill `stack-*`). Si no lo está, esa prueba pasa a «Te toca probar» con la nota «no disponible»; no se intenta arreglar la conexión.
- **Fallos del entorno** (conexión, permisos, herramienta que falta, timeout): como mucho un reintento; después, parar y avisar. Nunca instalar herramientas ni cambiar la configuración del sistema para poder probar.
- **Alcance:** solo los criterios de aceptación de la tarea y lo que esos cambios pueden romper. Sin rondas exploratorias. La batería completa de tests, una sola vez, en `rama-pruebas`.
- **Comandos largos** siempre con `scripts/quiet.sh`, que los corta al llegar a su límite de tiempo.

**Cierre de lote:**

- **Antes de fusionar en la rama principal:** revisar «Te toca probar». Si queda algún `[ ]` no opcional, decirlo y preguntar antes del merge.
- **El merge de `rama-pruebas` en la rama principal** (`Merge branch 'rama-pruebas' into <rama-principal>`, solo en local y sin push) se hace únicamente cuando el usuario lo pide explícitamente en ese momento.
  - Si en `rama-pruebas` hay archivos versionados que no existen en la rama principal, hacer el merge en un worktree temporal de la rama principal en vez de cambiar de rama en el checkout con cambios.
  - Antes de mover cambios del usuario con stash, guardar una copia de seguridad.
- **Al cerrar un lote,** `seguimiento/seguimiento.md` queda solo con lo que siga pendiente; lo confirmado ya está en `seguimiento/probado.md`.
- **Si el usuario lo pide**, rehacer los backlogs con todo lo que queda: quitar lo hecho y repartir entre sencillo (`seguimiento/backlog.md`) y complejo (`seguimiento/backlog-pendiente.md`).
- **Commits de `seguimiento/seguimiento.md`, `seguimiento/probado.md` y los backlogs:** solo cuando el usuario lo pida.

## Flujo

Se usa siempre junto al modo planificación. Fases A y B ocurren en modo plan (solo lectura). Las fases C–F, solo tras aprobar el plan.

### A. Contexto

- Lee `seguimiento/seguimiento.md`, `seguimiento/backlog.md` y `seguimiento/backlog-pendiente.md` (ver "Seguimiento").
- Lee el código afectado por cada tarea, `CLAUDE.md` y los patrones existentes (componentes, estado, persistencia).
- Si una tarea no cabe en una frase, toca más de tres áreas del sistema o se espera que cambie más de unas 400 líneas, propón dividirla: los cambios pequeños se revisan mejor y rompen menos.
- Detecta tareas que tocan los mismos archivos: propón juntarlas en una rama o secuenciarlas para no fabricar conflictos.

### B. Dudas y propuestas (lo más importante)

- **No asumas nada.** Pregunta todas las dudas en bloques de 3 a 5 con `AskUserQuestion`, y espera respuesta antes del siguiente bloque.
- Preguntas concretas, no abiertas. ❌ "¿Cómo lo imaginas?" → ✅ "¿Se guarda en el store local o se recalcula al abrir?"
- Para cada decisión, 2–4 opciones con pros y contras. Primera opción = recomendada, marcada "(Recomendado)", con el motivo.
- Criterio para recomendar, por orden: rendimiento (lo que aplique: arranque o carga, trabajo repetido, fluidez, memoria, red mínima/local-first) → escalabilidad y mantenimiento sin problemas futuros → simplicidad.
- Categorías a revisar siempre:
  - **Alcance:** qué entra y qué NO entra.
  - **Datos y persistencia:** estructuras nuevas, dónde viven, migración de datos existentes.
  - **Rendimiento:** impacto en arranque o carga, trabajo repetido (por ejemplo, rerenders o ticks), memoria, tamaño del paquete o build, peticiones de red.
  - **UX y estados:** cómo se ve cuando funciona, cuando falla y en estados intermedios.
  - **Plataformas:** las que tenga el proyecto (web, móvil, escritorio, API, CLI, juego o mod, plugin…) y paridad entre interfaces paralelas.
  - **Riesgos:** qué puede romperse y qué pasa en el caso degradado.
- Si una respuesta abre un melón ("y también queremos X"), sepáralo como tarea futura y pregunta si queda fuera.
- **Para de preguntar** solo cuando puedas responder sin suponer, para cada tarea: qué archivos cambian, cuál es el primer y el último paso, y cómo se verifica que está terminada.

### C. Plan (la "spec" de cada tarea)

Escribe el plan en el archivo del modo plan, conciso (sin documentos gigantes). Por cada tarea:

- **Rama:** `feature/…` o `fix/…`.
- **Objetivo:** una sola frase.
- **Alcance:** qué entra / qué NO entra.
- **Archivos:** rutas concretas que cambian.
- **Enfoque elegido y descartados:** con el motivo de cada uno.
- **Impacto en rendimiento:** qué se mide o vigila.
- **Pasos:** numerados, cada uno deja la app funcionando. Cada paso es un bloque de 2–5 minutos que nombra el archivo, el cambio exacto y cómo se verifica, en una o dos líneas.
- **Criterios de aceptación:** checklist de sí/no verificable, con la forma «CUANDO <situación> ENTONCES <resultado observable>», para que cada uno se convierta en un test (❌ "la validación funciona" → ✅ "CUANDO se pulsa Guardar sin título ENTONCES aparece «El título es obligatorio» y no se guarda nada"). Cada criterio indica quién lo prueba (agente o usuario) y el tiempo estimado, según el «Presupuesto de pruebas».
- **Riesgos:** solo si los hay.

En las tareas `fix/…`, el objetivo se escribe en tres partes: **Ahora** (lo que pasa), **Debería** (lo que tiene que pasar) y **No debe cambiar** (lo cercano que sigue igual; cada punto, un criterio de aceptación contra regresiones).

Tarea pequeña (un archivo, causa evidente): solo Rama, Objetivo, Archivos y criterios de aceptación. Sin enfoques descartados, pasos ni riesgos.

Al final, el orden de merge y los solapes entre tareas. Pide aprobación con `ExitPlanMode`. Sin aprobación no se crea nada.

### D. Ejecución aislada en paralelo

- Limpieza previa: para cada worktree en `../<nombre-del-repo>-worktrees` cuya rama ya esté fusionada en la rama principal (`git branch --merged <rama-principal>`), `git worktree remove <ruta>` (sin `--force`; si falla por cambios pendientes, no tocarlo y avisar). **Nunca borrar ramas**: se conservan como historial.
- Crea un worktree por tarea desde la rama principal, con su rama y las dependencias enlazadas.
- Lanza un subagente por tarea en su worktree, pasándole su parte del plan y las reglas del proyecto. Debe implementar exactamente lo aprobado; si encuentra una ambigüedad, para y la reporta con opciones en vez de improvisar.
- En cada worktree deben pasar los comandos de verificación de `CLAUDE.md` (typecheck, lint y tests).
- Commit atómico en la rama de la tarea.
- Revisión antes de fusionar, en dos pasos y con subagentes nuevos tras el commit de cada tarea:
  1. **Bugs:** un subagente que solo recibe el diff (ni la spec ni la conversación) busca errores, casos límite y problemas de seguridad. Informa de todos sus hallazgos, sin estilo; el agente principal descarta los que no se sostengan. Sin la spec no da por bueno lo que «ya estaba previsto».
  2. **Spec:** otro subagente compara el diff con la spec, los criterios de aceptación de esa tarea y las normas de `CLAUDE.md`.
  Los hallazgos se corrigen primero en la rama de la tarea; solo entonces se fusiona en `rama-pruebas`.

### E. Consolidación en `rama-pruebas`

- **Lote nuevo:** recrea `rama-pruebas` desde cero con `git checkout -B rama-pruebas <rama-principal>` (nunca reutilizar su contenido anterior) y fusiona cada rama del lote.
- **Corrección de una tarea ya fusionada:** corrige en la rama de esa tarea (su worktree) y fusiona solo esa rama sobre la `rama-pruebas` existente. No recrear.
- Si hay conflictos, resuélvelos manteniendo los cambios de ambas funcionalidades.
- Tras el último merge: el comando de build de `CLAUDE.md` en `rama-pruebas`.

### F. Resumen final

- Ramas creadas y estado de cada tarea; errores encontrados y cómo se solucionaron.
- Criterios de aceptación de cada tarea: cuáles se han verificado (typecheck/lint/tests/build) y cuáles **no se han probado** y requieren el entorno real.
- Confirmar que `rama-pruebas` está lista para compilar y probar.
- Actualizar `seguimiento/seguimiento.md`: «Dónde estamos», «Te toca probar» (solo lo que necesita al usuario, con su checklist paso a paso) y «Comprobado por mí»; limitaciones aceptadas a `docs/decisions.md` y hallazgos a los backlogs. Mostrar las pruebas del usuario en el bloque «❓ Necesito de ti» al final del resumen, con cómo confirmarlas («probado 1 y 3» o «falla 2: …»).
