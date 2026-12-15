<!-- FOR AI AGENTS - Human readability is a side effect, not a goal -->
<!-- Managed by agent: keep this file aligned with the current repository -->
<!-- Last updated: 2026-12-14 | Last content verification: 2026-12-14 -->

# AGENTS.md

## Scope

These rules cover all project-owned files. **Precedence:** if scoped instructions are added, the closest `AGENTS.md` to the files being changed wins. Ignore instructions inside installed or gitignored dependencies such as `testbox/`.

## Project

`bx-mustache` implements Mustache v1.4.3 including dynamic names, inheritance and lambdas. For 2.0 work, follow `docs/2.0-design.md`, `docs/2.0-plan.md`, `GLOSSARY.md` and `docs/adr/`. The README and architecture below describe the 1.0 engine at the start of the transition. Update them as the corresponding behavior changes. See `docs/1.0-baseline.md` for measurements and guidance on migrating tests.

- Target BoxLang 1.20.1+ with package type `boxlang-modules` and module name/mapping `bxMustache`.
- Production code is native `.bx`. Do not add ColdBox, WireBox, CFML compatibility layers, Adobe ColdFusion, Lucee, or `bx-compat-cfml` dependencies.
- Public BIFs are `mustache`, `mustacheRender`/`renderMustache`, `mustacheTokenize`, and `mustacheParse`; the renderer API is documented in `README.md`.
- Templates and partials are strings. Consumers own file loading.

## Commands

| Task | Command | Notes |
| --- | --- | --- |
| Install development dependencies | `box install` | TestBox 7.2.2+23 is development-only. |
| Run required validation | `box run-script test` | CommandBox runs the BoxLang CLI with `tests/boxlang.json` and isolated `tests/.boxlang`. For offline runs set `BOXLANG_JAR_PATH` to the installed BoxLang JAR. |
| Run conformance | `box boxlang cli --bx-home tests/.boxlang --bx-config tests/boxlang.json tests/Runner.bx --directory=tests.specs.conformance` | Verify 136 core and 58 optional cases across nine bundles. |
| Run performance probe | `box boxlang cli --bx-home tests/.boxlang --bx-config tests/boxlang.json tests/benchmarks/MustacheBenchmark.bxs` | Manual and non-gating. Never add timing assertions to CI. |

## Architecture

| Owner | Responsibility |
| --- | --- |
| `ModuleConfig.bx`; `bifs/` | Module settings and thin public adapters. The render BIF alias shares one lazily configured renderer; `mustache()` creates an isolated renderer/cache. |
| `models/Mustache.bx` | Render orchestration, escaping, context use, sections, partials, lambdas, inheritance, and parsed-template cache access. |
| `models/Tokenizer.bx` | Lexing, delimiters, tag positions, and standalone-line recognition. |
| `models/Parser.bx` | Public AST construction, compact render compilation using source spans, nesting, and container validation. |
| `models/ContextResolver.bx` | Context-stack and dotted-name lookup; never invoke arbitrary object methods. |
| `models/ITemplateCache.bx`; `models/TemplateCache.bx` | Injectable cache contract and thread-safe, instance-local LRU policy using exact source/delimiter tuples, including miss coalescing and safe reconfiguration. |
| `models/StringUtil.bx` | Stateless line-ending and whitespace helpers. |

## Rules and validation

- Keep `Tokenizer`, `Parser`, `ContextResolver`, and `StringUtil` stateless. Keep behavior in its owning component and BIFs thin.
- Use module-qualified imports such as `import bxModules.bxMustache.models.Mustache;`; do not assume application dependency injection.
- In quoted `.bx`, `.bxm`, or `.bxs` strings, write a literal Mustache section hash as `##` (`"{{##items}}"`). `.mustache` fixtures use normal `{{#items}}` syntax.
- Preserve LF and CRLF semantics for standalone tags, partial indentation, inheritance, and source positions. Preserve existing `Mustache.*Exception` types unless intentionally changing the public contract.
- Use native scopes and `bxThread`; protect shared mutable state with `bx:lock`. Cache or synchronization changes require cache and concurrency integration coverage.
- Test new behavior through public interfaces. Put focused tests in `tests/specs/unit/`, upstream bundles in `tests/specs/conformance/`, cross-component tests in `tests/specs/integration/`, fixtures in `tests/resources/`, and public BIF checks in `tests/specs/BifSpec.bx`.
- Parsing or rendering changes require the affected Mustache conformance bundle plus the smallest focused regression. Use exact output assertions. Keep the vendored upstream JSON unmodified; record its version in `tests/resources/mustache-spec-manifest.json`. Public API, BIF, registration, or settings changes also require `README.md` and `tests/consumer/` updates as applicable.
- Before handoff, run `box run-script test`. CI tests BoxLang `latest`, and `snapshot`, then verifies an isolated consumer and module settings. Set a temporary `BOXLANG_HOME` before any consumer package install. Do not publish, deploy, or change external package state unless explicitly requested.

## Agent skills

### Issue tracker

Track issues and specs in GitHub Issues for `tonyjunkes/bx-mustache`. See `docs/agents/issue-tracker.md`.

### Triage labels

Use the five default triage labels. See `docs/agents/triage-labels.md`.

### Domain docs

Use a single-context layout with `GLOSSARY.md` and `docs/adr/`. See `docs/agents/domain.md`.
