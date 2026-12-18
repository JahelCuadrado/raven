---
name: stack-dotnet
description: C#/.NET (ASP.NET Core, workers, libraries, EF Core) rules and checks. Use when writing, reviewing or configuring .NET code (.cs, .csproj, .sln, .slnx, Directory.Build.props, Directory.Packages.props, global.json, appsettings*.json, .editorconfig).
---

# Stack: C# / .NET

## Verify & format

Paste into `scripts/claude-hooks.conf.sh`. Fields are split on `|`, so regexes and commands must not contain it.

```bash
VERIFY_CHECKS+=(
  "dotnet build|.|\.cs(proj)?$|dotnet build --no-restore --nologo --verbosity quiet -warnaserror"
  "dotnet format|.|\.cs$|dotnet format --no-restore --verify-no-changes --include {files}"
  "dotnet test|.|\.cs$|dotnet test --no-build --nologo --verbosity quiet"
)
FORMAT_RULES+=(
  "cs|dotnet format whitespace --folder --include {file}"
)
VERIFY_EXTRA_PATH+=("$HOME/.dotnet/tools")
VERIFY_RUNTIME_VERSION_FILE="global.json"
```

`dotnet format whitespace --folder` does not load the project, so it is fast enough per edit; style/analyzer fixes run in the verify step. If CSharpier is the formatter, use `dotnet csharpier format {file}` instead. With several solutions in the root, append the `.sln`/`.slnx` path to each command.

## Worktree dependencies

- Nothing to link: packages live in the shared global folder (`~/.nuget/packages`, or `NUGET_PACKAGES`).
- Run `dotnet restore --locked-mode` once in the worktree: with a warm global folder it only writes `obj/project.assets.json` and takes seconds, offline.
- Never symlink or copy `bin/` or `obj/` — they contain absolute paths of the original checkout.

## Rules by impact

### CRITICAL

- Async all the way: never `.Result`, `.Wait()` or `GetAwaiter().GetResult()` on tasks, and never `Task.Run` + immediate `await` in request code — sync-over-async starves the thread pool.
- No `async void` (except UI event handlers) — exceptions crash the process and the request completes before the work.
- EF Core: `AsNoTracking()` for reads, project with `Select` to DTOs, filter/aggregate in the query (no client evaluation), `AsSplitQuery()` for multiple collection includes (cartesian explosion), batch loads instead of per-item queries (N+1).
- Use `IHttpClientFactory` (typed/named clients) — never `new HttpClient()` per call (socket exhaustion) nor a static one that ignores DNS changes.
- Pass `CancellationToken` through every async API (`HttpContext.RequestAborted` in endpoints) — abandoned requests otherwise keep consuming DB and CPU.
- Nullable reference types enabled and warnings as errors — no `!` null-forgiving operator except with a comment proving the invariant.
- Never store `HttpContext` in fields or use it after the request or from parallel tasks — it is pooled and not thread-safe; copy the values you need.

### HIGH

- Paginate collection endpoints; return `IAsyncEnumerable<T>` or materialize with `ToListAsync` — returning `IEnumerable<T>` makes the serializer enumerate synchronously.
- Stream bodies (`JsonSerializer.DeserializeAsync(Request.Body)`, `ReadFormAsync`) instead of reading them into one `string`/`byte[]` — objects ≥ 85 KB land on the LOH and force gen-2 GCs.
- Pool buffers with `ArrayPool<T>` / `MemoryPool<T>`; use `Span<T>`/`ReadOnlySpan<char>` and `stackalloc` for parsing — removes allocations in hot paths.
- Source generators over reflection: `JsonSerializerContext` for System.Text.Json, `[LoggerMessage]` for logging, `[GeneratedRegex]` for regexes — faster startup, fewer allocations, Native AOT compatible.
- Startup: ReadyToRun or Native AOT for cold-start-sensitive services (verify trimming warnings are zero); keep `Program.cs` free of blocking I/O.
- Caching: `HybridCache` (stampede protection, L1+L2) or `IMemoryCache` with size limits and expirations; Output Caching for idempotent GETs.
- `FrozenDictionary`/`FrozenSet` for read-mostly lookup tables built at startup.
- Use DbContext pooling (`AddDbContextPool`) and compiled queries only where measured; keep DbContext scoped, never singleton.
- Background work in `BackgroundService`/hosted services with a new `IServiceScopeFactory` scope — never capture request-scoped services in fire-and-forget tasks.
- Don't use exceptions for control flow; return result types or `TypedResults` for expected failures.
- Enable response compression and set headers before the body starts (`Response.OnStarting`), never after `next()` wrote output.

### MEDIUM

- `sealed` classes by default, `record`/`record struct` for DTOs and value objects, `required`/`init` members for immutability.
- Minimal APIs with `TypedResults` for new HTTP endpoints — less overhead and typed OpenAPI metadata.
- `ValueTask` only for hot paths that usually complete synchronously; await it exactly once.
- `ConfigureAwait(false)` in library code (no effect in ASP.NET Core app code).
- Options pattern (`IOptions<T>` + `ValidateDataAnnotations().ValidateOnStart()`) instead of reading `IConfiguration` strings.
- `string.Create`/interpolated string handlers and `StringBuilder` for building strings; `StringComparison.Ordinal` for non-linguistic comparisons.
- `HttpRequest.ContentLength` can be `null` (unknown, not zero) — size checks must handle it.
- Measure with BenchmarkDotNet (micro), `dotnet-counters`/`dotnet-trace` (process) before optimizing.

## Security sharp edges

- `BinaryFormatter` (removed), Newtonsoft `TypeNameHandling` other than `None` — deserialization RCE; use System.Text.Json with known types.
- EF `FromSqlRaw`/`ExecuteSqlRaw` with interpolation or concatenation — use `FromSql`/`ExecuteSql` (interpolation becomes parameters) or explicit `DbParameter`s.
- `Path.Combine(base, input)` returns `input` unchanged if it is rooted — resolve with `Path.GetFullPath` and check it starts with the base directory.
- `Process.Start` with `UseShellExecute = true` or `cmd /c` + input — use `ProcessStartInfo.ArgumentList`.
- `XmlDocument`/`XmlReader` on untrusted XML — keep `DtdProcessing.Prohibit` and `XmlResolver = null`.
- `System.Random` for tokens — use `RandomNumberGenerator`; compare secrets with `CryptographicOperations.FixedTimeEquals`.
- Authorization: set a fallback policy requiring authenticated users; `[AllowAnonymous]` only deliberately.
- Razor: never `Html.Raw`/`MarkupString` on user content; keep antiforgery on cookie-authenticated form posts.
- `UseDeveloperExceptionPage` only in Development; production uses `UseExceptionHandler` + ProblemDetails without stack traces.
- Secrets: user-secrets locally, a vault/environment in production; never in `appsettings.json`.

## Bootstrap

- Scaffold: `dotnet new sln`, `dotnet new webapi` / `worker` / `classlib`, `dotnet new xunit` (or MSTest/NUnit); `dotnet new gitignore`, `dotnet new editorconfig`, `dotnet new globaljson`. Check the current stable version on the web.
- Pin the SDK in `global.json` (`"rollForward": "latestFeature"`).
- `Directory.Build.props`: `<Nullable>enable</Nullable>`, `<TreatWarningsAsErrors>true</TreatWarningsAsErrors>`, `<AnalysisLevel>latest-recommended</AnalysisLevel>`, `<EnforceCodeStyleInBuild>true</EnforceCodeStyleInBuild>`, `<ImplicitUsings>enable</ImplicitUsings>`, `<RestorePackagesWithLockFile>true</RestorePackagesWithLockFile>`.
- Central Package Management: `Directory.Packages.props` with `<ManagePackageVersionsCentrally>true</ManagePackageVersionsCentrally>`; enable NuGet audit (`<NuGetAudit>true</NuGetAudit>`, `<NuGetAuditMode>all</NuGetAuditMode>`); prefer package versions published at least a day ago.
- `.claude/settings.json` allow list: `Bash(dotnet *)`, and twin `PowerShell(dotnet *)`.
- `.gitignore`: generated by `dotnet new gitignore` (covers `bin/`, `obj/`, `.vs/`, `*.user`, `TestResults/`); also `artifacts/` if `UseArtifactsOutput` is on.

Sources: learn.microsoft.com (ASP.NET Core best practices, EF Core performance, HybridCache, Native AOT, System.Text.Json source generation, code analysis, global.json, Central Package Management, NuGet audit), OWASP .NET security cheat sheet; own wording.
