---
name: stack-python
description: Python (services, CLIs, data, Django/FastAPI/Flask) rules and checks. Use when writing, reviewing or configuring Python code (.py, .pyi, pyproject.toml, uv.lock, .python-version, requirements*.txt).
---

# Stack: Python

## Verify & format

Paste into `scripts/claude-hooks.conf.sh`. Fields are split on `|`, so regexes and commands must not contain it.

```bash
VERIFY_CHECKS+=(
  "ruff lint|src tests|\.pyi?$|.venv/bin/ruff check --no-fix {files}"
  "ruff format|src tests|\.pyi?$|.venv/bin/ruff format --check {files}"
  "pyright|src tests|\.pyi?$|.venv/bin/pyright {files}"
  "pytest|src tests|\.py$|.venv/bin/pytest -q -x --no-header"
)
FORMAT_RULES+=(
  "py pyi|.venv/bin/ruff format --quiet {file}"
)
VERIFY_RUNTIME_VERSION_FILE=".python-version"
```

Using mypy instead of pyright: `"mypy|src tests|\.pyi?$|.venv/bin/mypy {files}"` (strict settings live in `pyproject.toml`). pytest runs the whole suite (fast with `-x`); there is no standard related-tests mode.

## Worktree dependencies

- Do not symlink `.venv`: the project is installed in editable mode, so the main repo's venv imports the main repo's code, not the worktree's.
- Run `uv sync --frozen` in the worktree instead: uv links packages from its global cache (clone on macOS/Linux, hardlink on Windows), so it takes about a second and downloads nothing. Keep the cache on the same filesystem as the worktree.
- Without uv: `python -m venv .venv && .venv/bin/pip install --no-index --find-links <wheelhouse> -e .` from a shared wheel directory.
- Never share `__pycache__`, `.pytest_cache`, `.ruff_cache` or local DB files between worktrees.

## Rules by impact

### CRITICAL

- No N+1 queries: Django `select_related`/`prefetch_related`, SQLAlchemy `selectinload`/`joinedload`, or one batched `IN` query — test with a query-count assertion on list endpoints.
- Never call blocking I/O inside `async def` (`requests`, `time.sleep`, sync DB drivers, file reads of size) — it blocks the whole event loop. Use async clients (`httpx.AsyncClient`, asyncpg) or `asyncio.to_thread`.
- Reuse clients and pools (`httpx.Client`, DB engine, boto3 client) for the process lifetime — creating them per call redoes TLS and connection setup.
- Keep a reference to every task: `asyncio.TaskGroup` (preferred) or a set of tasks — `asyncio.create_task` results that nobody holds can be garbage-collected mid-flight.
- Validate external data at the edge (Pydantic, msgspec, attrs + cattrs) and pass typed objects inward — `dict[str, Any]` spreading through the code removes all checking.
- Strict typing: pyright `strict` (or mypy `strict`), no implicit `Any`, no bare `# type: ignore` (always with the rule code and a reason).

### HIGH

- Startup time: no heavy work or network at import time; import heavy optional modules inside the function that needs them (or explicit lazy imports where the runtime supports them); measure with `python -X importtime`.
- Process data lazily: generators, `itertools`, streaming reads (`iter_lines`, chunked file reads) instead of building whole lists in memory.
- Vectorize numeric work (NumPy, Polars) instead of Python loops; prefer Polars/DuckDB over pandas for large tabular data.
- `set`/`dict` for membership and lookups in loops, not lists — O(1) vs O(n).
- Build strings with `"".join(...)` or f-strings, never `+=` in loops.
- `@dataclass(slots=True, frozen=True)` (or `NamedTuple`) for value objects — less memory, faster attribute access, immutability.
- Never use mutable default arguments (`def f(x=[])`) — shared across calls; use `None` and create inside.
- Cache pure expensive functions with `functools.cache`/`lru_cache(maxsize=...)`; never on methods holding `self` (leaks instances) — use `cached_property` there.
- Use `Protocol` for dependencies (ports) and `TypedDict`/dataclasses for data; `Final` for constants; `Literal`/`Enum` instead of magic strings.
- Catch specific exceptions; never bare `except:` or `except Exception: pass` — bare `except` also swallows `KeyboardInterrupt`/`SystemExit`, and silent handlers hide real failures.
- CPU-bound parallelism: `ProcessPoolExecutor` (or a free-threaded build when all dependencies support it); threads only help I/O on the default GIL build.

### MEDIUM

- `pathlib.Path` over `os.path`; `datetime` always timezone-aware (`datetime.now(tz=UTC)`).
- `logging` with lazy formatting (`logger.info("x=%s", x)`), never f-strings in log calls on hot paths and never `print` in library code.
- Type modern: `list[int]`, `X | None`, `type Alias = ...` (PEP 695), `Self`, `@override`.
- Use `__all__` / leading underscores for module boundaries; avoid `from x import *`.
- Profile before optimizing: `cProfile`, `py-spy` (sampling, production-safe), `scalene` for memory.
- Ruff rule families worth enabling: `E`, `F`, `I`, `B`, `UP`, `SIM`, `PERF`, `RUF`, `ASYNC`, `S`, `PT`, `ANN`, `TC`, `PL` (tune per project).

## Security sharp edges

- `pickle`, `shelve`, `marshal`, `joblib.load` on untrusted data — arbitrary code execution; use JSON/msgspec.
- `yaml.load` — use `yaml.safe_load`.
- `subprocess` with `shell=True` or `os.system` — pass an argument list, `shell=False`.
- `eval`/`exec`/`compile` on input — use `ast.literal_eval` for literals or a real parser.
- SQL via f-strings or `%` — use driver placeholders / ORM params; `text()` only with bound parameters.
- `tarfile.extractall`/`zipfile` on untrusted archives — use `filter="data"` (tarfile) and check member paths.
- XML parsing of untrusted input (`xml.etree`, `lxml`) — use `defusedxml`.
- `tempfile.mktemp` — race-prone; use `NamedTemporaryFile`/`mkstemp`.
- `random` for tokens — use `secrets`; compare secrets with `hmac.compare_digest`.
- `assert` for validation/authorization — removed under `-O`; raise explicit exceptions.
- `requests`/`httpx` with `verify=False` or no `timeout` — keep TLS verification, always set timeouts.
- Templates: keep Jinja2 `autoescape=True`; Django `mark_safe`/`|safe` only on sanitized content; `DEBUG=False` and `SECRET_KEY` from env in production.

## Bootstrap

- Tooling: uv (project, venv, lockfile, Python install). Scaffold with `uv init --package` (library/app with `src/` layout) or the framework CLI (`django-admin startproject`). Check the current stable version on the web.
- Pin the interpreter: `uv python pin <version>` writes `.python-version`; set `requires-python` in `pyproject.toml`; commit `uv.lock`.
- Supply chain, in `pyproject.toml`: `[tool.uv] exclude-newer = "1 day"` (refuse releases younger than a day). When a fresh release is blocked, pin the newest version published ≥ 1 day ago instead of exempting the package.
- Dev deps: `uv add --dev ruff pyright pytest` (plus `pytest-asyncio` or `anyio` for async tests).
- `pyproject.toml`: `[tool.ruff] line-length`, `target-version` matching the pin, `[tool.ruff.lint] select` from the families above; `[tool.pyright] typeCheckingMode = "strict"`, `venvPath = "."`, `venv = ".venv"`; `[tool.pytest.ini_options] addopts = "--strict-markers --strict-config"`, `xfail_strict = true`.
- `.claude/settings.json` allow list: `Bash(uv *)`, `Bash(.venv/bin/*)`, `Bash(python -m *)`, and twins `PowerShell(uv *)`, `PowerShell(.venv/Scripts/*)`, `PowerShell(python -m *)`. On Windows the venv binaries live in `.venv/Scripts/`: adjust the hook commands.
- `.gitignore`: `.venv/`, `__pycache__/`, `*.py[cod]`, `.pytest_cache/`, `.ruff_cache/`, `.mypy_cache/`, `.coverage`, `htmlcov/`, `dist/`, `build/`, `*.egg-info/`.

Sources: PEP 8, PEP 484/695 and typing.python.org docs, docs.astral.sh (ruff rules, uv cache and settings), pyright configuration docs, Python `asyncio` docs (task references), Bandit/ruff `S` rules; own wording.
