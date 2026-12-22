---
name: bx-mustache
description: "Use when writing, reviewing or debugging Mustache templates in BoxLang with bx-mustache. Covers mustacheRender(), mustacheCompile(), mustache(), data lookup, HTML escaping, partials, layout inheritance, dynamic names, lambdas and caching."
---

# Render Mustache templates in BoxLang

## Installation and entry points

Requires BoxLang 1.20.1+. Install with `install-bx-module bx-mustache` or `box install bx-mustache`. BoxLang registers the functions at startup under module `bxMustache`. No imports are needed.

| Task | Call |
| --- | --- |
| Render once | `mustacheRender( template, data = {}, partials = {} )` |
| Reuse a template across requests | `view = mustacheCompile( template )` then `view.render( data, partials )` |
| Isolate settings or cache | `renderer = mustache( cacheEnabled = true, cacheMaxEntries = 200, maxExpansionDepth = 64 )` then `renderer.render( template, data, partials )` or `renderer.compile( template )` |

## Build a view

Pass source text, using `fileRead()` in application code for files. Supply changing values as data. A compiled template is thread-safe and takes fresh data and partials on every render.

```boxlang
roster = mustacheCompile( "{{##guests}}{{>badge}}{{/guests}}{{^guests}}Nobody{{/guests}}" );
badges = { badge: "<b>{{name}}</b>" };
writeOutput( roster.render( { guests: [ { name: "R&D" } ] }, badges ) );
```

```text
<b>R&amp;D</b>
```

- Write `{{##guests}}` inside quoted BoxLang strings and `{{#guests}}` in template files. Close both with `{{/guests}}`. Match case exactly.
- Use `{{name}}` for HTML text. Use `{{{name}}}` or `{{& name}}` only for trusted markup. Ordinary strings containing tags stay literal.
- Pass structs of display values. BoxLang public fields and zero-parameter public getters are accessible. Avoid exposing objects with getters that have side effects. Convert query rows to an array of structs and format dates before rendering when ISO 8601 is unsuitable.

## Compose templates

- Map `{{>badge}}` to a literal key in `partials`. Supply source text or a zero-argument provider called on each inclusion. A standalone tag indents each source line.
- For a layout, put `{{$body}}Default{{/body}}` in the parent and override it with `{{<layout}}{{$body}}Hello{{/body}}{{/layout}}`. Pass the layout in the same partials struct.
- Use `{{>*choice}}` to select a key from data. Keep the available templates in an explicit map. For a dynamic parent, close `{{<*layout}}` with `{{/*layout}}`.
- An interpolation lambda takes no arguments and returns source using default delimiters. A section lambda takes only the unrendered body and returns source using the section's opening delimiters. Inverted sections skip functions without calling them.

## Diagnose unexpected output

| Symptom | Check |
| --- | --- |
| Blank value | Use `{{.}}` for the current scalar and one-based array indexes. Only the first dotted segment searches outer contexts. Null hides outer values. Select a field on a struct instead of interpolating the whole struct. |
| Unexpected section | Missing, null, false, numeric zero, empty strings and empty arrays are falsey. Strings like `"false"` and `"0"` are truthy. |
| Blank partial | Check key spelling, case sensitivity and null provider results. Invalid source types raise `Mustache.PartialException`. |
| Syntax error during render | `mustacheCompile()` validates the root. Render representative data to exercise nested templates. Read the one-based line and column in `Mustache.SyntaxException`. |
| Expansion limit reached | Check recursive data and partial cycles. Give leaves an explicit empty children array so lookup stops. Partials, parents and lambdas share the depth limit. |
| Frequent cache misses | Keep template source stable. Inspect `renderer.getCacheStats()`. The shared functions use `modules.bxMustache.settings` in `boxlang.json`. Each `mustache()` starts with independent defaults. |

See the [API and migration guide](https://github.com/tonyjunkes/bx-mustache#public-api) and [layout example](https://github.com/tonyjunkes/bx-mustache/blob/main/docs/layouts.md).
