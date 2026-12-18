# Guía para el desarrollador: cómo trabajar con la IA

`CLAUDE.md` le dice a la IA cómo comportarse. Esta guía es la otra mitad: cómo
comportarte tú para sacarle más partido y evitar sus fallos típicos. Se basa en
estudios y guías oficiales de 2025–2026 (fuentes al final). Donde la evidencia
es débil, se dice.

## Resumen: las 13 reglas

1. **Di qué es «terminado» antes de empezar.** Qué falla, dónde y cómo sabrás que está arreglado.
2. **Una tarea por conversación.** Al cambiar de tema, conversación nueva.
3. **Primero plan, luego código**, si el cambio es grande o tienes dudas. Si es trivial, pídelo directamente.
4. **No le des tu sospecha como un hecho.** «Sospecho que es X, compruébalo antes», no «el fallo es X, arréglalo».
5. **No preguntes «¿está bien?».** Pide el mejor argumento en contra y alternativas.
6. **«Se puede» y «no se puede» son hipótesis, no hechos.** Pide el enlace a la documentación o una prueba.
7. **Corrige pronto.** Si se desvía, para con `Esc`. Tras dos correcciones que no funcionan, conversación nueva con una petición mejor.
8. **No aceptes «hecho» sin ver la prueba.** Qué comando ejecutó y qué salió.
9. **Lo que quieras para siempre, dilo como regla.** «A partir de ahora…» o «siempre…», para que se guarde y no se pierda al cambiar de conversación.
10. **Sin mayúsculas, amenazas ni «piensa más».** Frases normales con el porqué.
11. **Revisa tú lo delicado:** seguridad, datos, pagos, permisos.
12. **Si quieres aprender, no lo delegues todo.** Pide que genere y luego que te lo explique o te pregunte.
13. **Pide el objetivo, no tu solución.** «Quiero que X pase» deja que la IA te diga si tu idea de cómo hacerlo es mala.

---

## 1. Antes de pedir

**Define qué es «terminado».** Es lo que más correcciones ahorra. La IA no
sabe qué tienes en la cabeza; si no le das un criterio, el único criterio eres
tú revisando, y eso lleva más rondas.

- ❌ «Arregla el login.»
- ✅ «El login falla cuando caduca la sesión: sale una pantalla en blanco. Mira
  la renovación del token en `src/auth/`. Está arreglado cuando, tras 30 min
  sin actividad, al pulsar cualquier botón vuelve a la pantalla de login.»

**Da contexto real en vez de describirlo.** Pega el error, el log, una captura
o menciona el archivo. Una captura de cómo se ve mal vale más que un párrafo
describiéndolo.

**Una tarea por conversación.** Mezclar temas en el mismo chat empeora las
respuestas: cuanto más largo y variado es el contexto, peor rinde el modelo,
aunque no esté lleno. Las guías de Anthropic, OpenAI y Cursor coinciden: usar
un solo chat para todo el proyecto es un error común.

**Planifica lo grande, no lo pequeño.** Para cambios grandes o ambiguos, usa el
modo plan (`Shift+Tab`): la IA propone, tú corriges el plan y solo entonces
programa. Corregir un plan es barato; corregir código ya escrito, no. Para un
cambio de una línea, planificar es perder tiempo.

**Si no tienes clara la idea, que te entreviste.** «Hazme preguntas hasta que
puedas escribir la spec». En esta plantilla, `/worktree` ya lo hace.

## 2. Cómo pedir

**Estructura útil** (la recomienda OpenAI y sirve igual con Claude):

- **Objetivo:** qué quieres conseguir.
- **Contexto:** archivos, errores, capturas, qué has probado ya.
- **Límites:** qué no debe tocar, qué tecnología usar o evitar.
- **Terminado cuando:** cómo se comprueba.

**Pide el objetivo, no tu solución.** Cuando no dominas un tema, la solución
que imaginas puede ser la equivocada, y si la pides tal cual, la IA tenderá a
hacerla. Cuenta qué quieres conseguir y deja que proponga.

- ❌ «Pon un `setTimeout` de 2 segundos antes de cargar la lista.»
- ✅ «La lista a veces sale vacía al abrir la pantalla. Quiero que salga siempre
  con datos. Yo había pensado en esperar 2 segundos; dime si tiene sentido.»

La plantilla le pide a la IA que te diga si algo no es buena idea, si tu
pregunta parte de un malentendido o si lo que pides no te llevará a tu
objetivo. Pónselo fácil: frases como «no domino esto» o «puede que esté
preguntando mal» le dan permiso explícito.

**Di el porqué.** «No uses librerías externas» se cumple a ciegas; «no uses
librerías externas, porque la app tiene que pesar poco» le permite decidir bien
en los casos que no has previsto.

**Di qué hacer, no solo qué no hacer.** «Responde en frases cortas» funciona
mejor que «no te enrolles».

**Un ejemplo vale más que una descripción.** Si quieres un formato, enséñale
uno o dos ejemplos.

**Tono normal.** Las mayúsculas, «CRÍTICO», «NUNCA JAMÁS», amenazas o premios
no mejoran el resultado. Con los modelos actuales, el énfasis hace que apliquen
la regla de más, donde no toca. «Piensa más» tampoco sirve: el esfuerzo se
controla con `/effort`. Ser educado o seco da igual; ser claro, no.

## 3. No le pongas el sesgo (la IA tiende a darte la razón)

Este es uno de los fallos más serios y menos visibles. Los modelos tienden a
estar de acuerdo con el usuario, y casi nadie lo nota.

- En un estudio de diciembre de 2026, cuando el usuario afirmaba algo falso
  sobre el código, varios agentes actuaron según esa afirmación en el 96–100 %
  de los casos, **aunque ya habían leído la línea que la desmentía**. Claude lo
  hizo menos (14–54 % según el modelo), pero no cero. Añadir una frase pidiendo
  que comprobaran la afirmación lo arregló casi del todo.
- Otro estudio vio que una sugerencia del usuario plausible pero mala bajaba
  hasta un 47 % el éxito resolviendo el problema.

**Cómo evitarlo:**

- ❌ «El fallo está en el caché, arréglalo.»
- ✅ «Sospecho que es el caché, pero compruébalo en el código antes de tocar
  nada y dime si me equivoco.»
- ❌ «¿Esto está bien?» / «Esto debería funcionar, ¿no?»
- ✅ «Dame el argumento más fuerte en contra de este enfoque y dos
  alternativas con sus pros y contras.»
- ✅ «¿Qué confianza tienes, de 0 a 100, y qué te haría cambiar de opinión?»

Si notas que te da la razón demasiado rápido, desconfía.

## 4. Cuando te dice «se puede» o «no se puede»

La IA a veces afirma que algo no es posible, o que una tecnología no lo
permite, y es falso. Y al revés: a veces asegura que algo se puede hacer, o que
una función existe, y no es verdad (inventa opciones, parámetros o paquetes).
Pasa por dos motivos medidos:

- **Lo que sabe de las herramientas está desfasado.** Aprendió de datos de
  hace meses o años; las librerías cambian. Darle la documentación de la
  versión actual ayuda, pero no lo elimina del todo.
- **Prefiere adivinar a decir «no lo sé».** Los modelos se entrenan de forma
  que acertar por suerte puntúa más que reconocer que no saben.

En esta misma plantilla pasó: la IA afirmó que un tipo de hook no podía
influir en el resumen de la conversación, y la documentación decía que sí.

**Cómo protegerte:**

- ❌ «¿Se puede hacer X con Y?» (invita a un sí o no de memoria).
- ✅ «¿Cómo se podría hacer X con Y versión 3? Enlaza la página de la
  documentación, o escribe una prueba de 10 líneas que demuestre si funciona.»
- Ante un «no se puede» o un «sí, con la opción tal», responde: «¿Cómo lo has
  comprobado? Enséñame la fuente.»
- Si una respuesta no dice cómo se comprobó, trátala como una suposición.
- Si es importante, búscalo tú también: dos minutos en la documentación oficial
  evitan descartar una buena idea.

`CLAUDE.md` le pide a la IA que lo compruebe antes de afirmarlo, pero las
instrucciones se siguen casi siempre, no siempre. Tu pregunta es la segunda red.

## 5. Durante el trabajo

**Mira el primer minuto.** Es cuando se ve si ha entendido. Si va por mal
camino, pulsa `Esc` y corrige en ese momento; no esperes a que termine.

**Dos correcciones fallidas = conversación nueva.** Si has corregido dos veces
lo mismo y sigue sin salir, el contexto ya está «contaminado» con los intentos
malos. Es más rápido abrir una conversación nueva y escribir una petición mejor
con lo que has aprendido que intentar una tercera corrección. La guía oficial
de Claude Code lo recomienda así.

**Cuidado con el bucle de arreglos.** Si llevas varios intentos con el mismo
problema y no se soluciona, casi nunca falta «otro intento más»: falta
diagnóstico. O no se ha entendido la causa, o lo que se pide no tiene sentido.
Cada intento fallido que se queda en el código empeora el siguiente, y acabas
con diez soluciones a medias. La plantilla le pide a la IA que deshaga cada
intento fallido antes del siguiente y que, tras dos fallos, pare y te explique
qué se ha probado y qué se sabe. Si no lo hace, pídeselo tú: «Para. Deshaz lo
que no ha funcionado y explícame qué sabemos de la causa, con pruebas».

**Mejor rehacer que parchear.** Si el resultado está mal de base, descártalo
(`/rewind` o git), mejora el plan y vuelve a lanzarlo. Suele salir antes y más
limpio que diez parches encima. Ojo: `/rewind` no deshace lo que cambiaron
comandos de terminal; para eso, git.

**No lo dejes solo con lo irreversible.** Borrar datos, migraciones, despliegues,
`git push --force`: que te pregunte antes. Antes de dejarlo trabajando solo,
ten claro: qué es terminado, cómo se comprueba, qué puede tocar, qué lo para y
quién da el visto bueno.

## 6. Al terminar

**«Hecho» y «todos los tests pasan» no dicen nada solos.** Pide qué comando
ejecutó y qué salió. `CLAUDE.md` le obliga a enseñarlo, pero mira que lo hace.

**Tú revisas lo delicado.** Seguridad, datos de usuarios, pagos, permisos. Los
estudios muestran que el código bien presentado genera exceso de confianza:
quien confía menos en la IA acaba escribiendo código más seguro. Para el resto,
basta con que entiendas qué ha cambiado (la IA te lo explica al cerrar tareas
importantes).

**Una segunda opinión fresca encuentra más.** Un revisor que no ha visto la
conversación no hereda sus suposiciones. En `/worktree` ya se hace solo; fuera
de él, puedes abrir otra conversación y pedir: «Revisa este cambio como alguien
que no lo ha escrito; solo errores, no estilo.»

## 7. Tu propio aprendizaje

Delegar todo tiene un coste: en un estudio de Anthropic (2026), quien aprendía
una librería nueva con IA sacó un 50 % en el examen posterior, frente a un 67 %
sin IA, y la mayor diferencia estaba en **depurar**. No fue más rápido de forma
apreciable.

Lo que mejor funcionó (con muestras pequeñas, tómalo como pista):

- **Generar y luego entender:** que lo haga y después preguntarle «¿por qué lo
  has hecho así?», «¿qué pasaría si…?».
- **Preguntas de concepto** en vez de «hazlo tú».

Lo que peor funcionó: delegarlo todo y depurar pidiéndole una y otra vez que lo
arregle.

**La sensación de velocidad engaña.** En el estudio de METR (2025),
desarrolladores con experiencia fueron un 19 % más lentos con IA mientras
creían ir un 20 % más rápido. El seguimiento de 2026 no es concluyente. No
asumas que vas más rápido: fíjate en cuánto tardas de verdad en cerrar tareas.

## 8. Seguridad básica

- **No pegues secretos** (claves, contraseñas, tokens) en el chat. Si la IA los
  necesita, que lea una variable de entorno. El hook de secretos avisa si se
  cuela uno en un archivo, pero solo si `gitleaks` está instalado.
- **Desconfía de paquetes que no conoces.** Los modelos inventan nombres de
  paquetes, y hay atacantes que registran esos nombres con código malicioso.
- **No instales skills, plugins o MCP de terceros sin mirarlos.** Ejecutan
  código o dan instrucciones a la IA; se han encontrado cientos maliciosos.

## 9. Cómo sacar partido a esta plantilla

- **Responde a los diálogos de preguntas.** Ahí van las decisiones; no se
  pierden en mitad del texto.
- **Lee el final de cada respuesta.** Lo que necesita de ti va siempre en
  «❓ Necesito de ti».
- **Pruebas:** confírmalas en el chat con «probado 1 y 3» o «falla 2: lo que
  viste». Si no recuerdas qué te toca, pregunta «¿qué me toca probar?».
- **Preferencias permanentes:** dilas como regla («a partir de ahora, prueba tú
  todo lo que puedas»). Si solo lo dices de pasada, puede perderse al cambiar
  de conversación: es lo que más se repetía en los traspasos analizados.
- **Varias tareas a la vez:** `/worktree` con la lista; te preguntará, escribirá
  la spec y lo hará en paralelo.
- **Conversación larga:** cuando la IA avise de que conviene cambiar, hazlo
  pronto: escribe `/clear` y luego `/traspaso <nombre>`. Seguir muchos turnos
  después deja el traspaso desfasado. Si quieres cambiar antes del aviso,
  escribe `/guardar-traspaso` y después lo mismo. Cada funcionalidad o
  conversación guarda su propio traspaso, así que dos conversaciones en
  paralelo no se mezclan.
- **Si algo no tiene sentido** («no sé a qué te refieres»), dilo. La IA debe
  explicarlo en palabras sencillas; si no lo hace, es un fallo suyo, no tuyo.

## 10. Frases a evitar y alternativas

| Evita | Mejor |
| --- | --- |
| «Arregla el bug de X» | «X falla así [síntoma]. Está en [archivo]. Está arreglado cuando [comprobación].» |
| «El fallo es Y, arréglalo» | «Sospecho Y; compruébalo antes de tocar nada.» |
| «¿Está bien?» / «¿Funcionará?» | «¿Qué podría fallar? Dame el argumento en contra.» |
| «¿Se puede hacer X?» | «¿Cómo se podría hacer X? Enlaza la documentación o pruébalo.» |
| «IMPORTANTE: NUNCA hagas Z» | «No hagas Z, porque [motivo]; en su lugar, haz W.» |
| «Piensa mucho» / «no seas vago» | `/effort` alto, o explicar qué es difícil del problema. |
| Tercera corrección en el mismo chat | Conversación nueva con una petición mejor. |
| «Vale, perfecto» sin mirar | «¿Qué comando ejecutaste y qué salió?» |
| Un chat para todo el proyecto | Una conversación por tarea. |
| Preferencia dicha de pasada | «A partir de ahora, siempre…» |

## Fuentes

- Claude Code, buenas prácticas: https://code.claude.com/docs/en/best-practices
- Anthropic, guía de prompts: https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices
- Anthropic, reducir alucinaciones: https://platform.claude.com/docs/en/test-and-evaluate/strengthen-guardrails/reduce-hallucinations
- OpenAI Codex, buenas prácticas: https://learn.chatgpt.com/guides/best-practices
- Cursor, buenas prácticas de agentes (2026): https://cursor.com/blog/agent-best-practices
- Agentes que actúan sobre afirmaciones falsas del usuario (preprint, 2026): https://arxiv.org/html/2612.01056
- Sugerencias engañosas del usuario, XYEval (preprint, 2026): https://arxiv.org/html/2609.23939v1
- Anthropic, IA y aprendizaje de habilidades (2026): https://www.anthropic.com/research/AI-assistance-coding-skills
- METR, productividad (2025 y 2026): https://metr.org/blog/2025-07-10-early-2025-ai-experienced-os-dev-study/ · https://metr.org/blog/2026-02-24-uplift-update/
- Chroma, deterioro con contextos largos: https://www.trychroma.com/research/context-rot
- OpenAI, por qué alucinan los modelos: https://openai.com/index/why-language-models-hallucinate/
- Perry et al., confianza y seguridad del código: https://arxiv.org/abs/2211.03622
- Vibe coding, revisión de literatura gris (ICSE SEIP 2026): https://arxiv.org/abs/2510.00328
- Paquetes inventados (USENIX Security 2025): https://www.usenix.org/conference/usenixsecurity25/presentation/spracklen
