# bx-mustache

Render Mustache templates in native BoxLang. This branch contains the **2.0 development API** for BoxLang 1.20.1 or newer. It supports [Mustache v1.4.3](https://github.com/mustache/spec/tree/v1.4.3), including dynamic names, inheritance and lambdas. For the released engine and its API, see [1.0.0](https://github.com/tonyjunkes/bx-mustache/tree/1.0.0).

## Installation

From a consumer project, install this checkout with CommandBox using its absolute path. Use a separate `BOXLANG_HOME` when trying the development version.

```sh
box install /absolute/path/to/bx-mustache --production --save=false
```

BoxLang loads the module as `bxMustache`. The ForgeBox command `box install bx-mustache` installs the published release.

## Render a greeting

```boxlang
writeOutput( mustacheRender( template = "Hello {{name}}!", data = { name: "Ada" } ) );
// Hello Ada!
```

Compile once when the same source will be used repeatedly. Each render gets its own input and output, including when multiple threads share a compiled template.

```boxlang
greeting = mustacheCompile( "Hello {{name}}!" );
writeOutput( greeting.render( { name: "Ada" } ) );   // Hello Ada!
writeOutput( greeting.render( { name: "Grace" } ) ); // Hello Grace!
```

## Public API

| Built-in function | Result |
| --- | --- |
| `mustacheRender( template, data = {}, partials = {} )` | Rendered text |
| `mustacheCompile( template )` | An immutable compiled template with `render( data = {}, partials = {} )` |
| `mustache( cacheEnabled = true, cacheMaxEntries = 200, maxExpansionDepth = 64 )` | An independent renderer with `render( template, data = {}, partials = {} )` and `compile( template )` |

The global render and compile functions share one renderer created when the module loads. The factory creates a separate renderer each time.

```boxlang
renderer = mustache();
writeOutput( renderer.render( "Hello {{name}}!", { name: "A&B" } ) ); // Hello A&amp;B!
writeOutput( renderer.compile( "{{{name}}}|{{& name}}" ).render( { name: "<Ada>" } ) );
// <Ada>|<Ada>
```

Templates are strings. Your application owns file loading and can pass the result of `fileRead()` as the template.

## Looking up data

Use `{{.}}` for the current context and dotted names for nested values. Each struct controls its own key case sensitivity. Array positions start at one.

```boxlang
writeOutput( mustacheRender( "{{ users.2.name }}", { users: [ { name: "Ada" }, { name: "Grace" } ] } ) );
// Grace
```

Strings and numbers render as text. Booleans render as `true` or `false`. Missing values, null, out-of-range positions and direct interpolation of arrays, structs or objects produce empty text. Values containing Mustache syntax stay literal.

On native BoxLang objects, lookup reads public fields first, including null fields. For a missing field, it tries public `getName()` and then `isName()` accessors with no declared parameters, including generated and inherited getters. Getters can run application code and their errors propagate. Private state, direct method names and Java bean access are excluded. Supply a struct to expose selected values from Java objects.

Ordinary interpolation escapes `&`, `<`, `>`, `"`, `'` and `/` as `&amp;`, `&lt;`, `&gt;`, `&quot;`, `&#x27;` and `&#x2f;`. Use triple braces or an ampersand tag only for content you intend to insert verbatim.

## Sections and inverted sections

Use `{{#names}}` to repeat a section for each array item. Inside the section, `{{.}}` refers to the current item. Use `{{^names}}` to render a fallback once in the enclosing context. In quoted BoxLang strings, double the opening section hash.

```boxlang
roster = mustacheCompile( "{{##names}}[{{.}}]{{/names}}{{^names}}Nobody{{/names}}" );
writeOutput( roster.render( { names: [ "Ada", "Grace" ] } ) ); // [Ada][Grace]
writeOutput( roster.render( { names: [] } ) );                 // Nobody
```

Missing names, null, false, numeric zero, empty strings and empty arrays select the inverted section. Other non-array values render the ordinary section once with that value as the current context. This includes empty structs and nonempty strings such as `"false"`, `"no"` and `"0"`.

Lookup searches from the current context outward. A present null hides an outer value of the same name. Only the first part of a dotted name searches enclosing contexts. Closing the section restores the previous context.

## Partials

Supply named templates in the `partials` struct on each render. A tag such as `{{>label}}` looks up a literal key using the struct's case sensitivity. Missing keys produce empty text. A provider runs with no arguments each time the tag renders, even when its returned source is cached. Provider errors propagate to the caller.

```boxlang
card = mustacheCompile( "Hello {{>label}}!" );
writeOutput( card.render( { user: "Ada" }, { label: "{{user}}" } ) );                // Hello Ada!
writeOutput( card.render( { user: "Grace" }, { label: () => "<b>{{user}}</b>" } ) ); // Hello <b>Grace</b>!
```

Each partial starts with the default `{{` and `}}` delimiters and uses the surrounding context stack. A standalone partial tag indents each source line with the tag's leading spaces and tabs. Newlines inside interpolated values keep their original whitespace. Invalid partial syntax raises `Mustache.SyntaxException` at render time with the partial name and its original line and column.

Partials and parents can include themselves to render finite trees. The root starts at depth zero. Each active partial, parent or lambda consumes one level until it returns. Siblings and section iterations reuse those levels. Exceeding `maxExpansionDepth` raises `Mustache.ExpansionDepthException` before the next provider or lambda runs.

## Inheritance

Use `{{<layout}}...{{/layout}}` to include a parent from the same `partials` struct. Each `{{$body}}...{{/body}}` block supplies default content in the layout or overrides that content in the caller.

```boxlang
page = mustacheCompile( "{{<layout}}{{$body}}Hello {{name}}{{/body}}{{/layout}}" );
layouts = { layout: "<main>{{$body}}Welcome{{/body}}</main>" };
writeOutput( page.render( { name: "Ada" }, layouts ) ); // <main>Hello Ada</main>
writeOutput( mustacheRender( "{{>layout}}", {}, layouts ) ); // <main>Welcome</main>
```

Block names are case-sensitive. Only direct blocks in the parent tag supply overrides. The outermost caller wins across multiple layouts, and each block renders in the context where the layout uses it. A missing parent produces empty text.

Parents follow the same provider, delimiter and indentation rules as partials. An override keeps the delimiters in effect where it was defined. Multiline overrides lose their common leading whitespace and take the indentation of the block they replace.

## Dynamic names

Use `{{>*choice}}` to select a partial from data or `{{<*layout}}...{{/*layout}}` to select a parent. Match the selector and its case in the closing tag. Padding around `*` is optional.

```boxlang
dynamicPage = mustacheCompile( "{{< * layout }}{{$body}}{{>*choice}}{{/body}}{{/*layout}}" );
writeOutput( dynamicPage.render(
    { layout: () => "main", choice: () => "card", name: "Ada" },
    { main: "<main>{{$body}}{{/body}}</main>", card: "{{name}}" }
) ); // <main>Ada</main>
```

Each occurrence resolves the selector against the current context stack, including dotted names and `.`. A selector lambda runs once with no arguments. Its result renders with the default delimiters. The resulting text is a literal key in `partials`, without HTML escaping or another dereference. Missing selectors and missing templates produce empty text.

## Lambdas

Supply a BoxLang function as data to generate Mustache source. Each occurrence calls the function again, even in a cached template. The result renders against the current context stack.

```boxlang
message = mustacheCompile( "{{greeting}} {{##wrap}}{{name}}{{/wrap}}" );
writeOutput( message.render( {
    name: "Ada",
    greeting: () => "Hello",
    wrap: ( text ) => "<b>" & text & "</b>"
} ) ); // Hello <b>Ada</b>
```

An interpolation lambda receives no arguments. Its result uses the default `{{ }}` delimiters. Ordinary interpolation then escapes the rendered text. Triple braces and ampersand tags skip that final escaping step.

A section lambda receives only the exact text between the tags, including whitespace and line endings. Its result uses the delimiters active when the section opened. Inverted sections treat a function as truthy and skip it without calling it.

Lambdas can run application code. Their errors propagate, and invalid returned templates raise `Mustache.SyntaxException` during rendering.

## Renderer settings and caching

To configure `mustacheRender()` and `mustacheCompile()`, set the module options in your BoxLang configuration before startup. Include `enabled: true` on the module. This example limits the shared cache to 50 entries.

```json
{
  "modules": {
    "bxMustache": {
      "enabled": true,
      "settings": {
        "cacheEnabled": true,
        "cacheMaxEntries": 50,
        "maxExpansionDepth": 64
      }
    }
  }
}
```

Each call to `mustache()` starts with the defaults below, regardless of module overrides. Settings are fixed at creation. Invalid settings raise `Mustache.ConfigurationException` with the setting name. Use JSON booleans and numbers without quotes.

| Setting | Default | Meaning |
| --- | --- | --- |
| `cacheEnabled` | `true` | Boolean. Set to `false` to bypass automatic caching. Explicit compiled templates remain reusable. |
| `cacheMaxEntries` | `200` | Positive integer. The renderer evicts the least recently used entry when a new compilation would exceed this limit. |
| `maxExpansionDepth` | `64` | Positive integer. Maximum number of simultaneously active partial, parent and lambda expansions per render. |

Rendering and compiling share the same cache within a renderer. Keys include the exact source and both starting delimiters, preserving case and line endings. Concurrent requests for the same uncached source share one successful compilation. The cache stores only compiled syntax. Data, partials and output belong to each render.

```boxlang
renderer = mustache( cacheMaxEntries = 2 );
greeting = renderer.compile( "Hi {{name}}" );
writeOutput( renderer.render( "Hi {{name}}", { name: "Ada" } ) ); // Hi Ada
stats = renderer.getCacheStats(); // 1 entry, 1 miss, 1 hit
renderer.clearCache();
writeOutput( greeting.render( { name: "Grace" } ) ); // Hi Grace
```

`getCacheStats()` returns a snapshot with `enabled`, `maxEntries`, `currentEntries`, `hits`, `misses` and `evictions`. A failed compilation counts as a miss and leaves existing entries intact. Disabled caches count no lookups. Rendering an explicitly compiled template skips the root lookup. `clearCache()` removes entries and resets counters for this renderer only. Templates already returned remain usable after clearing or eviction.

## Comments and delimiters

Use `{{! ... }}` for comments, including multiline comments. A tag such as `{{=<% %>=}}` sets the opening and closing delimiters for the rest of that template or until the next change. Supply two nonempty strings separated by whitespace. You can keep the same closing delimiter.

```boxlang
writeOutput( mustacheRender( "{{! Greeting }}Hello {{=<< }}=}}<<name}}!", { name: "Ada" } ) );
// Hello Ada!
```

When a comment, delimiter change or opening or closing section tag occupies a line by itself, rendering removes its surrounding spaces and tabs and one following LF or CRLF. Inline tags leave the surrounding text and whitespace intact.

## Syntax errors

Compilation checks tag closure, names and nesting before rendering. Names allow outer padding, Unicode and punctuation. Empty names, embedded whitespace, explicit calls and empty path segments such as `{{user..name}}` are invalid. A `Mustache.SyntaxException` reports one-based lines and columns for LF and CRLF input. A mismatched closing tag also identifies the expected name and opening location. Matching is case-sensitive.

In quoted BoxLang source, double a literal section hash. For example, `mustacheCompile( "{{##items}}{{/Items}}" )` fails because `Items` differs from `items`. In a template file use `{{#items}}` for the opening tag.

## Migrating from 1.0

- Replace `renderMustache()` with `mustacheRender()` and the named argument `view` with `data`.
- Use `mustacheCompile()` for syntax checks. Tokenization, parsing and syntax tree inspection are private.
- Create renderers through `mustache()`. Collaborator injection and runtime cache reconfiguration have been removed.
- Close sections with `{{/items}}`. The old `{{/#items}}` shorthand is invalid.
- Remove the extra context and render callback parameters from lambdas. Return template source for Mustache to render.

## Contributing

Use BoxLang 1.20.1+ and CommandBox. Install the pinned TestBox 7.2.2+23 development dependency and run the suite from the repository root.

```bash
box install
box run-script test
```

CommandBox runs the BoxLang CLI with an isolated home under `tests/.boxlang`. For offline runs after installation, set `BOXLANG_JAR_PATH` to the absolute path of your installed BoxLang JAR so CommandBox skips its runtime version lookup. The runner returns a nonzero exit code for failures, errors, empty suites or incomplete conformance runs.

Add focused regression tests for parsing and rendering changes. The [nine conformance bundles](tests/specs/conformance/) run 136 core and 58 optional examples from the [unmodified upstream JSON](tests/resources/mustache-spec/) with exact case and line endings. [MustacheConformance.bx](tests/resources/MustacheConformance.bx) supplies the BoxLang lambda adapters. The runner checks discovered categories and passing counts against the [pinned manifest](tests/resources/mustache-spec-manifest.json). Update the corpus, manifest and adapters together when advancing the specification.

Run the conformance suite separately with the command below. The [1.0.0 performance baseline](docs/1.0-baseline.md) requires a baseline checkout.

```bash
box boxlang cli --bx-home tests/.boxlang --bx-config tests/boxlang.json tests/Runner.bx --directory=tests.specs.conformance
```

## Acknowledgments

`bx-mustache` was heavily based and inspired by the [vast Mustache ecosystem](https://mustache.github.io/) and the many developers who have made it all possible. Thanks!
