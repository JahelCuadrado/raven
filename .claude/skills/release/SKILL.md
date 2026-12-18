# /release — Atomic commit + versioned branch + push

Ejecuta el flujo completo de release: commitea todo lo pendiente en commits atómicos,
sube la versión minor, crea la rama versionada y la publica.

---

## Paso 1 — Analizar cambios pendientes

```bash
git status --short
git diff --stat HEAD
```

Lee los diffs completos por grupos de archivos para entender el propósito de cada cambio
antes de escribir ningún mensaje de commit.

---

## Paso 2 — Commits atómicos

Agrupa los archivos por funcionalidad y haz un commit por grupo.
Orden recomendado:

1. **chore(config)** — configuración de herramientas, editor, CI
2. **chore** — lockfiles
3. **chore(deps)** — dependencias y parches
4. **chore(scripts)** — scripts de build/lanzamiento
5. **domain/infra** — entidades, repositorios, value-objects
6. **feat(<área>)** — funcionalidades de producto, una por área
7. **fix(<área>)** — correcciones agrupadas por área
8. **i18n** — todos los ficheros de localización juntos

Reglas:
- Un archivo puede aparecer en **un solo** commit; si mezcla dos features, va al commit del cambio dominante.
- Usa `git add <archivos específicos>` — nunca `git add .` ni `git add -A`.
- Para archivos ignorados que ya están trackeados: `git add -f <archivo>`.
- Mensajes en formato **Conventional Commits**: `tipo(scope): descripción corta`.
- Sin co-author en el mensaje.

---

## Paso 3 — Bump de versión

Lee la versión actual del manifiesto del proyecto (`package.json`, `pyproject.toml`,
`Cargo.toml`… según el stack).

Incrementa la versión **minor** (`0.49.0` → `0.50.0`) y commitea solo ese cambio:

```bash
git commit -m "chore(release): bump version to <nueva>" -- <manifiesto>
```

---

## Paso 4 — Rama versionada y push

```bash
git checkout -b version-<nueva>
git push -u origin version-<nueva>
```

Si existe el CLI `gh`, establece la nueva rama como rama por defecto en GitHub:

```bash
gh api -X PATCH repos/{owner}/{repo} -f default_branch=version-<nueva>
```

---

## Paso 5 — Verificar

```bash
git status --short   # debe estar limpio (solo ?? untracked si los hay)
git log --oneline -5
```

Informa al usuario con la lista de commits creados y la URL de la rama.
