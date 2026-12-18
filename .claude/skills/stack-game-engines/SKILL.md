---
name: stack-game-engines
description: Game engine and mod rules and checks for Godot, Unity and mod loaders (Minecraft Fabric/NeoForge). Use when writing, reviewing or configuring game code (.gd, .tscn, .tres, project.godot, .cs, .unity, .prefab, .asmdef, ProjectSettings/, fabric.mod.json, neoforge.mods.toml, *.mixins.json, build.gradle).
---

# Game engines and mods stack profile

Keep the section for the engine in use and delete the others at bootstrap.

## Verify & format

Godot (GDScript with gdtoolkit; GUT or GdUnit4 for tests):

```bash
VERIFY_CHECKS+=(
  "gdlint|scenes scripts src|\.gd$|gdlint {files}"
  "gut|scripts src tests|\.gd$|godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit"
)
FORMAT_RULES+=("gd|gdformat {file}")
VERIFY_EXTRA_PATH+=("$HOME/.local/bin")
```

Godot C# projects add `"dotnet build|scripts src|\.cs$|dotnet build --nologo -v q"`.

Unity (no fast CLI compile: the editor owns compilation; the hook builds the editor-generated `.sln`, regenerate it via Preferences > External Tools):

```bash
VERIFY_CHECKS+=(
  "compile|Assets Packages|\.cs$|dotnet build [Project].sln --nologo -v q"
)
FORMAT_RULES+=("cs|dotnet csharpier format {file}")
VERIFY_EXTRA_PATH+=("$HOME/.dotnet/tools")
```

- Unity EditMode/PlayMode tests (`Unity -batchmode -projectPath . -runTests -testPlatform EditMode -testResults results.xml`) take minutes and need a licensed editor: run before merging. Device/console profiling needs the hardware.

Mods (Fabric / NeoForge, Gradle):

```bash
VERIFY_CHECKS+=(
  "compile|src|\.java$|./gradlew --quiet --offline compileJava"
  "unit tests|src|\.java$|./gradlew --quiet --offline test"
)
FORMAT_RULES+=("java|google-java-format --aosp --replace {file}")
```

- `runClient` needs a display; `runServer`/game tests (`runGameTestServer`, Fabric GameTest) are headless but slow: run before release. Kotlin mods use stack-android's Kotlin checks.
- Device preflight (one try, ~10 s max; unavailable -> the test goes to the user's checklist, never debug the connection): the editor binary resolves (`command -v godot`, or the Unity path exists); for device builds, the platform check (`adb get-state` on Android).

## Worktree dependencies

- Godot: `.godot/` (import cache) is per project; copy it instead of symlinking (`cp -cR` clones on APFS, `cp -R --reflink=auto` on Linux) — the editor writes it and a shared folder corrupts imports.
- Unity: never symlink `Library/` between two projects that may be open (the editor locks and rewrites it). Clone-copy `Library/` from the main repo (`cp -cR`) to skip a full reimport, or use Unity Accelerator. `Packages/` resolve from the global UPM cache.
- Mods: Gradle and Loom/ModDevGradle caches are global (`~/.gradle/caches`, including deobfuscated Minecraft jars): nothing to install. Do not share `build/`, `.gradle/` or `run/`.

## Rules by impact

### CRITICAL

- Profile on the lowest target hardware with release/exported builds (Godot profiler + Monitors, Unity Profiler on a Development Build of the player, Spark for Minecraft) — editor play mode misleads.
- Zero per-frame heap allocations in gameplay loops: no `new`, LINQ, string concatenation, boxing, closures or `GetComponents` arrays in Update/_process — Unity's GC is stop-the-world, and every allocation risks a hitch.
- Cache lookups: no `GetComponent`, `Find`, `get_node` with string paths, `Camera.main` (older Unity) or `FindObjectOfType` inside per-frame code; resolve once in `Awake`/`_ready` (`@onready`) — lookups dominate frame time at scale.
- Physics in the fixed step (`_physics_process`, `FixedUpdate`), input and visuals in the frame step — mixing them causes jitter and frame-rate-dependent behavior.

### HIGH

Godot:
- Static typing everywhere (`var speed: float`, typed arrays `Array[Enemy]`, return types); enable `untyped_declaration` and `unsafe_*` warnings as errors in Project Settings > Debug > GDScript — typed code uses faster opcodes and catches errors at parse time.
- Disable processing on idle nodes (`set_process(false)`, `process_mode`); use signals and timers instead of polling — thousands of idle `_process` calls add up.
- Many identical objects: `MultiMeshInstance`, `GPUParticles`, or servers (`RenderingServer`, `PhysicsServer`) instead of thousands of nodes — node overhead is per instance.
- Load heavy scenes with `ResourceLoader.load_threaded_request`; `preload` only small always-needed resources — avoids startup and level-load stalls.
- Use object pools for frequently spawned nodes (bullets, VFX) — `instantiate()` + `queue_free()` churn is costly even without a GC.

Unity:
- Prefer one manager calling plain methods over thousands of `MonoBehaviour.Update` — each magic method has native-to-managed call overhead; remove empty `Update`.
- Pool objects with `UnityEngine.Pool.ObjectPool<T>`; reset state on release — `Instantiate`/`Destroy` are slow and generate garbage.
- Non-allocating APIs: `Physics.RaycastNonAlloc`/`OverlapSphereNonAlloc`, `CompareTag`, cached `WaitForSeconds`, `StringBuilder`, `TryGetComponent` — avoid hidden allocations.
- Jobs + Burst (and ECS for massive counts) for CPU-heavy simulation — multi-core and SIMD instead of main thread.
- Addressables for content loading and memory budgets; never `Resources/` for large content — `Resources` is loaded into an index at startup and cannot be unloaded selectively.
- Rendering: SRP Batcher-compatible shaders, GPU instancing, atlases, LODs and occlusion culling; check draw calls/SetPass in Frame Debugger — CPU render submission is the usual mobile bottleneck.
- Assembly Definitions (`.asmdef`) per feature — faster script recompiles and enforced dependencies.
- IL2CPP with managed stripping for player builds; preserve reflected types in `link.xml` — smaller, faster binaries without runtime missing-type errors.

### MEDIUM

- Godot: scene composition over deep inheritance; `@export` typed properties; autoloads only for truly global services — testable, decoupled scenes.
- Godot: commit `.import` sidecar files and `project.godot`, not `.godot/` — reproducible imports.
- Unity: text serialization + `Visible Meta Files`; commit every `.meta` with its asset — missing meta files break references.
- Unity: `ScriptableObject` for shared config data instead of singletons in scenes.
- Texture compression per platform (ASTC/ETC2 mobile, BCn desktop), audio streaming for music — memory and load time.

### Mods (Fabric, NeoForge, any mod loader)

CRITICAL:
- Never reference client-only classes from common code; split client code (Fabric `src/client`, NeoForge `@Mod(dist = Dist.CLIENT)`) and test on a dedicated server — otherwise `NoClassDefFoundError` crashes servers.
- Game logic only on the logical server (`!level.isClientSide()`); sync to clients with packets — static state shared across sides desyncs singleplayer.

HIGH:
- Fabric: prefer Fabric API events and MixinExtras injectors (`@WrapOperation`, `@ModifyExpressionValue`) over `@Overwrite`/`@Redirect`; keep mixins small and `@Unique` on added members — compatibility with other mods.
- NeoForge: register with `DeferredRegister` on the mod event bus, use events instead of mixins where an event exists, data components/attachments over raw NBT — survives loader updates.
- No work every tick that can be event-driven; throttle with tick counters and cache block/entity lookups — server TPS is shared by all players and mods.
- Never block the server thread with I/O or network; use async executors and hand results back with `server.execute` — main-thread stalls drop TPS.
- Use the loader API first, then mixins/coremods; minimal access wideners/transformers — every patch to vanilla code is a compatibility and update risk.
- Namespace every ID, config key, packet channel and resource with the mod ID — collisions with other mods break worlds.

MEDIUM:
- Data-driven content (JSON recipes, tags, loot tables, data generators) over hardcoded registries; declare version ranges in `fabric.mod.json`/`neoforge.mods.toml` `depends`.
- Never redistribute Minecraft or other mods' code; bundle only libraries via jar-in-jar with compatible licenses.
- Keep a multi-loader core (Architectury or a common source set) only when supporting several loaders is a real requirement — it adds build complexity.

## Security sharp edges

- Never trust the client in multiplayer: server-authoritative validation of movement, inventory and packets (range, rate, permissions) — clients are modified freely.
- Mods: validate every custom packet payload server-side (size limits, entity existence, reach distance) — malicious clients crash or dupe on servers.
- Godot: loading resources (`.tres`/`.res`) or `str_to_var`/`bytes_to_var_with_objects` from untrusted sources can execute scripts; use JSON or plain data for user content and saves.
- Unity: `BinaryFormatter` is insecure and obsolete; use JSON/MessagePack with explicit types for saves and networking.
- Saves and mods directories: canonicalize paths and reject traversal (`..`) when loading user mods or files.
- Never ship API keys or server secrets in the build; game clients are fully decompilable (IL2CPP included).

## Bootstrap

- Godot: create the project in the editor (no official scaffold CLI); record the engine version in `project.godot` `config/features` and the README; install `gdtoolkit` matching the major version (`pipx install "gdtoolkit==4.*"`); GUT or GdUnit4 in `addons/`.
- Unity: create via Unity Hub (`Unity -createProject <path>` headless); `ProjectSettings/ProjectVersion.txt` pins the editor; enable Force Text serialization and Visible Meta Files; `Assets/csc.rsp` (or one per `.asmdef` folder) with `-warnaserror+` and `-nullable:enable`.
- Mods: Fabric template generator (fabricmc.net/develop/template) or NeoForge MDK generator (neoforged.net/mod-generator); versions in `gradle.properties`; Java toolchain set in `build.gradle`; Gradle wrapper committed. Check the current stable engine, loader and Minecraft versions on the web.
- `.claude/settings.json` allow list: `Bash(gdlint *)`, `Bash(gdformat *)`, `Bash(godot --headless *)`, `Bash(dotnet build *)`, `Bash(dotnet csharpier *)`, `Bash(./gradlew *)`, plus twins `PowerShell(gdlint *)`, `PowerShell(gdformat *)`, `PowerShell(godot --headless *)`, `PowerShell(dotnet build *)`, `PowerShell(dotnet csharpier *)`, `PowerShell(./gradlew *)`, `PowerShell(.\gradlew.bat *)`.
- `.gitignore`: Godot `.godot/`, `export_presets.cfg` (if it holds credentials), `/android/`; Unity `[Ll]ibrary/`, `[Tt]emp/`, `[Oo]bj/`, `[Bb]uild/`, `[Bb]uilds/`, `[Ll]ogs/`, `[Uu]serSettings/`, `*.csproj`, `*.sln`, `.vs/`, `*.pidb`; Mods `.gradle/`, `build/`, `run/`, `runs/`, `out/`, `.idea/`, `*.iml`, `.architectury-transformer/`.

Sources: Godot docs "General optimization tips", "Static typing in GDScript", "Command line tutorial" (CC BY 3.0), gdtoolkit README (MIT), Unity Manual "Garbage collection best practices" and Unity optimization tutorials (own wording), NeoForge docs "Sides" (MIT), Fabric docs project structure (CC BY-NC-SA, own wording).
