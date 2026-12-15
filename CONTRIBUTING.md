# Contributing to bx-mustache

## Set up a checkout

Use CommandBox and BoxLang 1.20.1 or newer. From the repository root, install the pinned TestBox 7.2.2+23 development dependency and run the suite.

```sh
box install
box run-script test
```

The test script runs the BoxLang CLI with [tests/boxlang.json](tests/boxlang.json) and a separate home in `tests/.boxlang`. For offline runs after installation, set `BOXLANG_JAR_PATH` to the absolute path of the installed BoxLang JAR.

The default configuration scans the parent directory for modules. If you have sibling worktrees, use a checkout under a dedicated parent or temporarily point `modulesDirectory` at a directory containing only a link to your checkout. Check `getModuleInfo( "bxMustache" ).physicalPath` if you suspect another copy loaded. Restore any local configuration changes before committing.

## Make a change

Read the [2.0 design](docs/2.0-design.md), [plan](docs/2.0-plan.md), [glossary](GLOSSARY.md) and [decisions](docs/adr/). Keep production code in native BoxLang and use module-qualified imports.

1. Reproduce the behavior through a public entry point. Put focused regressions in [unit](tests/specs/unit/), cross-component scenarios in [integration](tests/specs/integration/) and built-in function checks in [BifSpec.bx](tests/specs/BifSpec.bx).
2. Assert exact output, including case, whitespace and line endings. Cover the affected conformance bundle for parsing or rendering changes. Exercise cache and concurrency changes with integration tests.
3. Update the [user guide](README.md) and [installed consumer](tests/consumer/) when behavior, registration or settings change. Pair each runnable `boxlang` fence with a `text` fence containing the exact output. The file example takes its input from the preceding `mustache` fence.
4. Run `box run-script test` before submitting. The runner fails on errors, failures, an empty suite or incomplete conformance coverage in a full or conformance run.

## Check the installed module

Use a fresh directory and set a temporary `BOXLANG_HOME` **before** installing the production package. Run this Bash block from the repository root with the BoxLang CLI on your path.

```bash
(
  set -e
  checkout="$PWD"
  consumer="$(mktemp -d)"
  export BOXLANG_HOME="$consumer/.boxlang"
  cp tests/consumer/*.bx tests/consumer/*.json "$consumer/"
  cd "$consumer"
  box install "$checkout" --production --save=false
  boxlang --bx-config boxlang.json Smoke.bx
  boxlang --bx-config boxlang.json Readme.bx
  boxlang --bx-config boxlang.json Settings.bx
  MUSTACHE_EXPECT_CACHE_ENABLED=true MUSTACHE_EXPECT_CACHE_MAX_ENTRIES=2 \
    boxlang --bx-config cache-enabled.json Settings.bx
  MUSTACHE_EXPECT_CACHE_ENABLED=false MUSTACHE_EXPECT_CACHE_MAX_ENTRIES=3 \
    boxlang --bx-config cache-disabled.json Settings.bx
)
```

[Readme.bx](tests/consumer/Readme.bx) reads the README from the loaded module, runs its BoxLang examples and compares the captured output with the displayed results. Check the reported path to confirm the temporary installation loaded. Each settings check starts a new process so BoxLang applies the configuration at startup. Repeat the install in a fresh directory after editing the package.

## Maintain the Mustache corpus

Run all nine [conformance bundles](tests/specs/conformance/) separately with the following command.

```sh
box boxlang cli --bx-home tests/.boxlang --bx-config tests/boxlang.json tests/Runner.bx --directory=tests.specs.conformance
```

[Mustache v1.4.3](https://github.com/mustache/spec/tree/v1.4.3) supplies 136 core and 58 optional examples. To update the corpus, copy the upstream JSON and license unchanged into [tests/resources/mustache-spec](tests/resources/mustache-spec/). Keep the `~` prefix on optional filenames. Record the tag, commit, category counts and total in the [manifest](tests/resources/mustache-spec-manifest.json). Update the bundles and [BoxLang lambda adapters](tests/resources/MustacheConformance.bx) as needed. Run conformance and the full suite. Keep local regressions separate from upstream expectations.

## Measure performance

Use the [1.0 baseline](docs/1.0-baseline.md) on the matching checkout. Run each revision's [benchmark](tests/benchmarks/MustacheBenchmark.bxs) from its repository root on the same machine, JVM and BoxLang version.

```sh
box boxlang cli --bx-home tests/.boxlang --bx-config tests/boxlang.json tests/benchmarks/MustacheBenchmark.bxs
```

Verify equivalent output before comparing timings. Record the environment, workloads, warm-up and sample counts. Report cold compilation, cached rendering and direct compiled rendering separately where available. Keep timing thresholds out of CI.

## Prepare a release

1. Match the version in [box.json](box.json) and [ModuleConfig.bx](ModuleConfig.bx). Check the runtime minimum, module name and package contents. Keep development dependencies, tests and contributor material out of production installs.
2. Verify the full suite, consumer checks and examples on the minimum and latest stable BoxLang versions. Review snapshot results and benchmark changes. Update installation and migration guidance for the release.
3. Obtain release approval before merging to `main`. A push to `main` triggers the [release workflow](.github/workflows/release.yml). It runs tests, checks the version and `FORGEBOX_TOKEN`, tags the release commit, publishes to ForgeBox and creates a GitHub release. Confirm the intended tag is unused or points to the release commit before triggering it.
