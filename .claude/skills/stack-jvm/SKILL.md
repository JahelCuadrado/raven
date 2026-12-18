---
name: stack-jvm
description: JVM server (Java/Kotlin, Spring Boot, Gradle/Maven) rules and checks. Use when writing, reviewing or configuring JVM code (.java, .kt, .kts, build.gradle(.kts), settings.gradle(.kts), gradle/libs.versions.toml, pom.xml, application.yml/.properties).
---

# Stack: JVM (Java/Kotlin server)

## Verify & format

Paste into `scripts/claude-hooks.conf.sh`. Fields are split on `|`, so regexes and commands must not contain it: keep one line per language (mixed projects keep both; Gradle's up-to-date checks make the second run near-instant).

```bash
VERIFY_CHECKS+=(
  "gradle check (java)|.|\.java$|./gradlew --quiet --offline check"
  "gradle check (kotlin)|.|\.kts?$|./gradlew --quiet --offline check"
)
FORMAT_RULES+=(
  "java|google-java-format --replace {file}"
  "kt kts|ktlint --format --log-level=error {file}"
)
VERIFY_RUNTIME_VERSION_FILE=".java-version"
```

`check` = compile + tests + configured linters (Error Prone/NullAway, detekt, Spotless check), incremental and build-cached. Maven: `./mvnw --quiet --offline verify`. If formatting runs through Spotless only, drop `FORMAT_RULES` (a Gradle call per edit is too slow) and rely on `spotlessCheck` inside `check`.

## Worktree dependencies

- Nothing to link: `~/.gradle/caches` (dependencies, wrapper distributions) and `~/.m2/repository` are shared by every checkout; the Gradle daemon is reused per version.
- Enable the local build cache (`org.gradle.caching=true` in `gradle.properties`): a fresh worktree then reuses compiled outputs from the main repo instead of recompiling.
- Use `--offline` in worktrees; dependencies are already cached.
- Never symlink `build/`, `.gradle/` (project-level) or `target/` — they hold absolute paths and per-checkout state.

## Rules by impact

### CRITICAL

- JPA N+1: every to-one association `fetch = LAZY` (JPA defaults `@ManyToOne` to EAGER); load what a use case needs with fetch joins, `@EntityGraph` or DTO projections; set `hibernate.default_batch_fetch_size` — assert query counts in tests.
- `spring.jpa.open-in-view=false` — open-in-view keeps a DB connection for the whole request and hides lazy-loading N+1 in the view layer.
- `@Transactional` only works through the proxy: self-invocation and `private` methods bypass it; use `readOnly = true` for reads (skips dirty checking, can route to replicas).
- Never block inside reactive (WebFlux/coroutines) code; with blocking stacks prefer virtual threads (`spring.threads.virtual.enabled=true`) over large platform thread pools.
- Every outbound call (RestClient/WebClient/JDBC) has connect and read timeouts — defaults are infinite or very long.
- Size the Hikari pool small (cores × 2 is a good start) and measure — oversized pools increase DB contention and latency.
- Null-safety: Kotlin with no `!!` in production code; Java with JSpecify annotations (`@NullMarked` packages) + NullAway — NPEs are the top JVM runtime failure.

### HIGH

- Startup and cold start: use the AOT cache (`-XX:AOTCacheOutput` training run, then `-XX:AOTCache`) on recent JDKs, or CDS on older ones, with the extracted jar layout; GraalVM native image when cold start dominates (serverless).
- Avoid `spring.main.lazy-initialization=true` in production — it moves startup cost and wiring errors to the first requests.
- Constructor injection only (final fields / Kotlin `val`); no field injection — testable, immutable, fails fast at startup.
- DTOs as Java `record`s / Kotlin `data class`es; never expose JPA entities in APIs (lazy-loading during serialization, accidental data leaks).
- Kotlin + JPA: use the `kotlin-jpa`/`all-open` plugins; never `data class` for entities (`equals`/`hashCode` over lazy collections).
- Pagination on every collection endpoint (`Pageable` with a max size); stream large exports (`Stream`/`ScrollableResults`) inside a transaction.
- Cache explicitly with bounded caches (Caffeine with max size + TTL) on idempotent reads; never unbounded `ConcurrentHashMap` caches.
- No exceptions for control flow in hot paths — stack trace capture is expensive.
- Batch writes: `hibernate.jdbc.batch_size` + `order_inserts`/`order_updates`; avoid `IDENTITY` generation if you need insert batching (use sequences).
- Logging: SLF4J parameterized (`log.info("x={}", x)`), never string concatenation; structured JSON logs in production.
- Coroutines: structured concurrency (`coroutineScope`), `Dispatchers.IO` for blocking calls, never `GlobalScope` or `runBlocking` in request paths.

### MEDIUM

- Prefer `final`/`sealed` classes and immutable collections (`List.of`, Kotlin read-only types); `sealed` interfaces + `switch` pattern matching / `when` for closed hierarchies.
- Keep Spring config typed: `@ConfigurationProperties` records with validation, not scattered `@Value` strings.
- Use `Optional` only as a return type, never for fields or parameters.
- Avoid streams in very hot tight loops when profiling shows overhead; prefer primitive streams/arrays over boxed collections for numeric work.
- Version catalogs (`gradle/libs.versions.toml`) for all dependency versions; dependency locking for reproducible builds.
- Gradle: enable configuration cache (`org.gradle.configuration-cache=true`) and parallel builds; avoid work at configuration time in build scripts.
- Profile with JFR (`-XX:StartFlightRecording`) and async-profiler before tuning; tune GC only with evidence.

## Security sharp edges

- Java deserialization (`ObjectInputStream`) of untrusted data — avoid; if unavoidable, set an `ObjectInputFilter` allowlist.
- Jackson `activateDefaultTyping` / `@JsonTypeInfo(use = CLASS)` — gadget-chain RCE; use `NAME` with explicit subtypes.
- XML parsers (`DocumentBuilderFactory`, `SAXParserFactory`, `XMLInputFactory`) — disable DTDs/external entities (XXE).
- String-built JPQL/SQL or `nativeQuery` with concatenation — use named/positional parameters; allowlist sort fields.
- SpEL evaluated on user input (`SpelExpressionParser`) — code execution; never parse user strings.
- `Runtime.exec`/`ProcessBuilder` with a shell — pass an argument list, no `sh -c`.
- `Paths.get(base, input)` — normalize and check `startsWith(base)` after `toRealPath()`.
- `java.util.Random` for tokens — use `SecureRandom`; compare secrets with `MessageDigest.isEqual`.
- Actuator: expose only `health`/`info` publicly (`management.endpoints.web.exposure.include`); never expose `env`, `heapdump`, `beans` without auth.
- Spring Security: disable CSRF only for stateless token APIs; method security (`@PreAuthorize`) on service methods, not only URL rules.
- Run dependency checks (OWASP Dependency-Check or GitHub dependency review) and enable Gradle dependency verification.

## Bootstrap

- Scaffold: start.spring.io (or `spring init` CLI) / `gradle init`; commit the Gradle wrapper (`gradlew`, `gradle/wrapper/`). Check the current stable version on the web.
- Pin the JDK: Gradle toolchains (`java { toolchain { languageVersion = JavaLanguageVersion.of(N) } }`) plus `.java-version` (or `.sdkmanrc`) for local tools.
- Strictness: Java `-Xlint:all -Werror` with Error Prone + NullAway; Kotlin `allWarningsAsErrors = true`, explicit API mode for libraries, detekt; Spotless for formatting.
- Supply chain: dependency versions only in the version catalog; Gradle dependency verification (`--write-verification-metadata sha256`); review new versions before bumping, preferring releases at least a day old.
- `.claude/settings.json` allow list: `Bash(./gradlew *)`, `Bash(./mvnw *)`, `Bash(java *)`, `Bash(ktlint *)`, `Bash(google-java-format *)`, and twins `PowerShell(.\gradlew.bat *)`, `PowerShell(.\mvnw.cmd *)`, `PowerShell(java *)`, `PowerShell(ktlint *)`, `PowerShell(google-java-format *)`.
- `.gitignore`: `build/`, `.gradle/`, `.kotlin/`, `target/`, `out/`, `*.class`, `*.log`, `*.hprof`, `*.jfr`, `*.aot`, `*.jsa`, `.idea/` local files.

Sources: docs.spring.io (Spring Boot efficient deployments, AOT cache/CDS, virtual threads, Actuator), Hibernate ORM user guide (fetching, batching), docs.gradle.org (build cache, configuration cache, toolchains, dependency verification), JSpecify/NullAway docs, OWASP cheat sheets (deserialization, XXE); own wording.
