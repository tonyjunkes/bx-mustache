<!-- FOR AI AGENTS - Human readability is a side effect, not a goal -->
<!-- Managed by agent: keep this file aligned with the current repository -->
<!-- Last updated: 2026-12-15 | Last content verification: 2026-12-15 -->

# AGENTS.md

## Scope

These rules cover all project-owned files. **Precedence:** if scoped instructions are added, the closest `AGENTS.md` to the files being changed wins. Ignore instructions inside installed or gitignored dependencies such as `testbox/`.

## Project

`bx-mustache` targets Mustache v1.4.3 including dynamic names, inheritance and lambdas. For 2.0 work, follow `docs/2.0-design.md`, `docs/2.0-plan.md`, `GLOSSARY.md` and `docs/adr/`. Keep the README and architecture aligned with implemented behavior. See `docs/1.0-baseline.md` for measurements and guidance on migrating tests.

- Target BoxLang 1.20.1+ with package type `boxlang-modules` and module name/mapping `bxMustache`.
- Production code is native `.bx`. Do not add ColdBox, WireBox, CFML compatibility layers, Adobe ColdFusion, Lucee, or `bx-compat-cfml` dependencies.
- Public BIFs are `mustache`, `mustacheRender` and `mustacheCompile`. The renderer API is documented in `README.md`.
- Consumers own file loading. Templates are strings. Partials and parents accept strings or zero-argument providers.

## Commands

| Task | Command | Notes |
| --- | --- | --- |
| Install development dependencies | `box install` | TestBox 7.3.0 is development-only. |
| Run required validation | `box run-script test` | CommandBox runs the BoxLang CLI with `tests/boxlang.json` and isolated `tests/.boxlang`. For offline runs set `BOXLANG_JAR_PATH` to the installed BoxLang JAR. |
| Report line coverage | `box run-script coverage` | Covers `bifs/` and `models/`. Writes HTML, LCOV, Cobertura and `summary.md` to `tests/results/coverage`. No threshold. |
| Run conformance | `box boxlang cli --bx-home tests/.boxlang --bx-config tests/boxlang.json tests/Runner.bx --directory=tests.specs.conformance` | Verify 136 core and 58 optional cases across nine bundles. |
| Check the installed module | `bash tests/consumer/check.sh` | Creates a fresh directory and sets a temporary `BOXLANG_HOME` before installing. Runs Smoke, Readme and all three settings checks. |
| Compare performance | Follow `docs/2.0-performance.md` for isolated 1.0 and 2.0 runs. | Manual and non-gating. Never add timing assertions to CI. |

## Architecture

| Owner | Responsibility |
| --- | --- |
| `ModuleConfig.bx` and `bifs/` | One module-owned renderer for render and compile, independent creation through `mustache()`. |
| `models/Renderer.bx` | Settings validation, compile and render operations, per-call contexts, output buffer and HTML escaping. |
| `models/TemplateCache.bx` | Per-renderer synchronized LRU for compiled roots, cache statistics and clearing. |
| `models/CompiledTemplate.bx` | Reusable render operation with a private compiled root. |
| `models/Scanner.bx` | Tag recognition, source offsets, lines and columns. |
| `models/Compiler.bx` | Name checks, container matching, source spans and private compiled structure. |
| `models/ContextResolver.bx` | Data lookup. Never invoke arbitrary object methods. |

## Rules and validation

- Keep `Scanner`, `Compiler` and `ContextResolver` stateless across calls. Keep behavior in its owning component and BIFs thin.
- Use module-qualified imports such as `import bxModules.bxMustache.models.Renderer;`. Do not assume application dependency injection.
- In quoted `.bx`, `.bxm`, or `.bxs` strings, write a literal Mustache section hash as `##` (`"{{##items}}"`). `.mustache` fixtures use normal `{{#items}}` syntax.
- Preserve LF and CRLF semantics for standalone tags, partial indentation, inheritance, and source positions. Preserve existing `Mustache.*Exception` types unless intentionally changing the public contract.
- Use native scopes and `bxThread`; protect shared mutable state with `bx:lock`. Cache or synchronization changes require cache and concurrency integration coverage.
- Test new behavior through public interfaces. Put focused tests in `tests/specs/unit/`, upstream bundles in `tests/specs/conformance/`, cross-component tests in `tests/specs/integration/`, fixtures in `tests/resources/`, and public BIF checks in `tests/specs/BifSpec.bx`.
- Parsing or rendering changes require the affected Mustache conformance bundle plus the smallest focused regression. Use exact output assertions. Keep the vendored upstream JSON unmodified; record its version in `tests/resources/mustache-spec-manifest.json`. Public API, BIF, registration, or settings changes also require `README.md` and `tests/consumer/` updates as applicable.
- Before handoff, run `box run-script test` from the repository root. The runner loads and verifies this checkout directly. Keep sibling worktrees out of module discovery. CI invokes the selected BoxLang CLI directly on `1.20.1`, `latest` and `snapshot` for both the suite and installed consumer.
- Keep versions in `box.json` and `ModuleConfig.bx` aligned. Ship only the module, package metadata, README and license. Do not tag, publish, deploy or change external package state unless explicitly requested.

## Agent skills

### Issue tracker

Track issues and specs in GitHub Issues for `tonyjunkes/bx-mustache`. See `docs/agents/issue-tracker.md`.

### Triage labels

Use the five default triage labels. See `docs/agents/triage-labels.md`.

### Domain docs

Use a single-context layout with `GLOSSARY.md` and `docs/adr/`. See `docs/agents/domain.md`.
