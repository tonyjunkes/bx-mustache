# Contributing to bx-mustache

## Set up a checkout

Use BoxLang 1.20.1 or newer and CommandBox. CI uses the BoxLang-native CommandBox module (`bx-cli`). From the repository root, install the pinned TestBox 7.3.0 development dependency and run the suite.

```sh
box install
box run-script test
```

The test script runs the BoxLang CLI with [tests/boxlang.json](tests/boxlang.json) and a separate home in `tests/.boxlang`. For offline runs after installation, set `BOXLANG_JAR_PATH` to the absolute path of the installed BoxLang JAR.

[Runner.bx](tests/Runner.bx) loads the checkout directly, verifies the module path and prints the runtime and module versions. The test mapping resolves module imports from the repository root without scanning sibling worktrees. The installed consumer separately checks automatic module discovery.

The pull request and release workflows run the suite and installed checks on BoxLang `1.20.1`, `latest` and `snapshot`. To reproduce a job with a specific BoxLang CLI on your path, run `boxlang --bx-home tests/.boxlang --bx-config tests/boxlang.json tests/Runner.bx`. Calling the CLI directly avoids CommandBox selecting its own runtime.

## Measure code coverage

Run the suite with TestBox's line coverage for `bifs/` and `models/`.

```sh
box run-script coverage
```

The runner prints covered and missed lines for each file and writes the same table to `tests/results/coverage/summary.md`. Open `html/index.html` in that directory to browse the source, or load `lcov.info` or `cobertura.xml` into other tools. Pull requests show the table in the job summary and attach the reports as an artifact.

Coverage needs BoxLang's code profiler when each class compiles, so [tests/coverage.json](tests/coverage.json) enables the profiler and keeps those classes apart from the ordinary test classes. Work done before capture starts is not counted. This excludes [ModuleConfig.bx](ModuleConfig.bx), which the installed consumer checks, and marks the `property` lines in two built-in functions as missed. Use missed lines to find untested behavior. Coverage has no required threshold, and an executed line can still lack an assertion.

## Make a change

Check the [public API](README.md#public-api), [glossary](GLOSSARY.md) and [architecture decisions](docs/adr/). Keep production code in native BoxLang and use module-qualified imports.

1. Reproduce the behavior through a public entry point. Put focused regressions in [unit](tests/specs/unit/), cross-component scenarios in [integration](tests/specs/integration/) and built-in function checks in [BifSpec.bx](tests/specs/BifSpec.bx).
2. Assert exact output, including case, whitespace and line endings. Cover the affected conformance bundle for parsing or rendering changes. Exercise cache and concurrency changes with integration tests.
3. Update the [user guide](README.md), [layout guide](docs/layouts.md), [coding assistant skill](SKILL.md) and [installed consumer](tests/consumer/) when behavior, registration or settings change. Pair each runnable `boxlang` fence with a `text` fence containing the exact output. The file example takes its input from the preceding `mustache` fence.
4. Run `box run-script test` before submitting. The runner fails on errors, failures, an empty suite or incomplete conformance coverage in a full or conformance run.

## Check the installed module

Run the [same Bash script as CI](tests/consumer/check.sh) from the repository root with `box` and `boxlang` on your path. The script gives `box install` an explicit destination in a fresh directory so the original BoxLang home can still load `bx-cli`. It then switches `BOXLANG_HOME` for the consumer checks.

```bash
bash tests/consumer/check.sh
```

[Smoke.bx](tests/consumer/Smoke.bx) checks the loaded path under `.boxlang/modules/bx-mustache`, package contents, metadata and all three BIFs. [Readme.bx](tests/consumer/Readme.bx) runs examples from the installed README and compares their exact output. Each [settings check](tests/consumer/Settings.bx) starts a new process to verify defaults, overrides and independent configuration. Repeat the install in a fresh directory after editing the package.

## Maintain the Mustache corpus

Run all nine [conformance bundles](tests/specs/conformance/) separately with the following command.

```sh
box boxlang cli --bx-home tests/.boxlang --bx-config tests/boxlang.json tests/Runner.bx --directory=tests.specs.conformance
```

[Mustache v1.4.3](https://github.com/mustache/spec/tree/v1.4.3) supplies 136 core and 58 optional examples. To update the corpus, copy the upstream JSON and license unchanged into [tests/resources/mustache-spec](tests/resources/mustache-spec/). Keep the `~` prefix on optional filenames. Record the tag, commit, category counts and total in the [manifest](tests/resources/mustache-spec-manifest.json). Update the bundles and [BoxLang lambda adapters](tests/resources/MustacheConformance.bx) as needed. Run conformance and the full suite. Keep local regressions separate from upstream expectations.

## Measure performance

Run the [benchmark](tests/benchmarks/MustacheBenchmark.bxs) against an isolated copy of tag `1.0.0` and your checkout. The script checks exact output before measuring each engine. From the repository root on Windows, set `BOXLANG_JAR_PATH` to your BoxLang JAR and run this in PowerShell 7.

```powershell
$java = (Get-Command java).Source
$jar = $env:BOXLANG_JAR_PATH
$root = Join-Path $env:TEMP ("bx-mustache-" + [guid]::NewGuid())
New-Item -ItemType Directory "$root/legacy/bx-mustache", "$root/current"
git archive --format=tar -o "$root/tag.tar" 1.0.0
tar -xf "$root/tag.tar" -C "$root/legacy/bx-mustache"
New-Item -ItemType Junction -Path "$root/current/bx-mustache" -Target $PWD.Path
foreach ($version in 'legacy', 'current') {
    $config = @{ modulesDirectory = @("$root/$version") }
    $config | ConvertTo-Json -Depth 10 | Set-Content "$root/$version.json"
    & $java -Xms512m -Xmx2048m -jar $jar --bx-home "$root/$version-home" `
        --bx-config "$root/$version.json" tests/benchmarks/MustacheBenchmark.bxs
    if ($LASTEXITCODE -ne 0) { throw "Probe failed for $version" }
}
```

Check the printed module paths before comparing results. Report the JVM, BoxLang version and hardware. Compare cold compilation, cached rendering and direct compiled rendering separately. Allocations per render measure temporary work as well as retained objects.

To check whether compiled templates retain caller data or partials, run `boxlang --bx-home tests/.boxlang --bx-config tests/boxlang.json tests/benchmarks/CompiledRetention.bxs`. Garbage collection and timings vary between runs. Keep both probes out of CI.

## Prepare a release

1. Match the version in [box.json](box.json) and [ModuleConfig.bx](ModuleConfig.bx). Check the runtime minimum, module name and package contents. Keep development dependencies, tests and contributor material out of production installs.
2. Verify the full suite, consumer checks and examples on the minimum and latest stable BoxLang versions. Review snapshot results and benchmark changes. Update installation and migration guidance for the release.
3. Obtain release approval before merging to `main`. A push to `main` triggers the [release workflow](.github/workflows/release.yml). It runs tests, checks the version and `FORGEBOX_TOKEN`, tags the release commit, publishes to ForgeBox and creates a GitHub release. Confirm the intended tag is unused or points to the release commit before triggering it.
