# bx-mustache

Render [Mustache v1.4.3](https://github.com/mustache/spec/tree/v1.4.3) templates in native BoxLang, including dynamic names, inheritance and lambdas.

Requires **BoxLang 1.20.1 or newer**. Upgrading from 1.0? See the [migration guide](#migrate-from-10).

## Install and render

Install [bx-mustache from ForgeBox](https://forgebox.io/view/bx-mustache) with the BoxLang module installer.

```sh
install-bx-module bx-mustache
```

If you use CommandBox, run `box install bx-mustache` instead. BoxLang loads the module as `bxMustache` at startup. Restart your runtime if it’s already running.

Save this example as `hello.bxs` and run `boxlang hello.bxs`.

```boxlang
writeOutput( mustacheRender( template = "Hello, {{name}}!", data = { name: "Ada" } ) );
```

```text
Hello, Ada!
```

Each example runs as a separate script.

- [Choose a rendering function](#public-api) or [configure the cache](#settings-and-caching).
- [Render lists](#list-guests-or-show-a-fallback), [look up data](#look-up-data) and [escape HTML](#escape-html).
- [Build a page from template files](https://github.com/tonyjunkes/bx-mustache/blob/main/docs/layouts.md) using a layout and reusable partials.
- [Generate template source with lambdas](#generate-template-source-with-lambdas) or [diagnose rendering errors](#errors-and-recursion).

## Compile once and reuse

Use `mustacheRender()` for a single result. When you send the same invitation to many people, compile the source once. A compiled template is immutable and safe to share across threads. Each call to `render()` takes fresh data and partials.

```boxlang
invite = mustacheCompile( "Welcome, {{name}}!" );
writeOutput( invite.render( { name: "Ada" } ) & " " & invite.render( { name: "Grace" } ) );
```

```text
Welcome, Ada! Welcome, Grace!
```

## Public API

| Call | Result |
| --- | --- |
| `mustacheRender( template, data = {}, partials = {} )` | Rendered text |
| `mustacheCompile( template )` | A compiled template with `render( data = {}, partials = {} )` |
| `mustache( cacheEnabled = true, cacheMaxEntries = 200, maxExpansionDepth = 64 )` | An independent renderer with its own [settings and cache](#settings-and-caching) |

The first two functions share the module's renderer. An independent renderer exposes `render( template, data = {}, partials = {} )`, `compile( template )`, `getCacheStats()` and `clearCache()`.

## List guests or show a fallback

A section repeats for each array item. Inside it, `{{.}}` means the current item. An inverted section (`{{^guests}}`) supplies a fallback when the list is empty.

In a **quoted BoxLang string**, write `{{##guests}}` so BoxLang passes a single hash to Mustache. Close both kinds of section with `{{/guests}}`.

```boxlang
roster = mustacheCompile( "{{##guests}}[{{.}}]{{/guests}}{{^guests}}No guests{{/guests}}" );
writeOutput( roster.render( { guests: [ "Ada", "Grace" ] } ) );
writeOutput( " / " & roster.render( { guests: [] } ) );
```

```text
[Ada][Grace] / No guests
```

Missing names, null, boolean `false`, numeric zero of any type, empty strings and empty arrays select the inverted section. A truthy scalar or struct renders the ordinary section once with that value as the current context. Even `{}`, `"false"`, `"no"` and `"0"` are truthy. Closing the section restores the previous context.

## Load a template from a file

Your application reads files and passes strings to the renderer. Save this as `guests.mustache` in the application directory. A template file uses a **single hash**.

```mustache
{{#guests}}<li>{{name}}</li>{{/guests}}
```

Run the script from that directory. Here `trim()` removes any whitespace around the list, including a final newline added by your editor.

```boxlang
source = trim( fileRead( "guests.mustache" ) );
writeOutput( mustacheRender( source, { guests: [ { name: "Ada" }, { name: "Grace" } ] } ) );
```

```text
<li>Ada</li><li>Grace</li>
```

## Look up data

Dotted names follow nested values. Arrays start at one. In a section, lookup starts with the current item and searches outward, so each guest can use the event title from the surrounding data.

```boxlang
event = { title: "BoxCon", guests: [ { name: "Ada" }, { name: "Grace" } ] };
writeOutput( mustacheRender( "{{##guests.2}}{{name}} at {{title}}{{/guests.2}}", event ) );
```

```text
Grace at BoxCon
```

Only the first part of `{{guest.address.city}}` searches the context stack. Once Mustache finds `guest`, it looks for `address` only on that value. A present null hides an outer value. Structs respect their own key case sensitivity.

| Value | Output from `{{value}}` |
| --- | --- |
| String or number | Its text, with HTML escaping. Mustache tags inside a string stay literal. |
| Boolean | `true` or `false` |
| Missing name, null, broken path or out-of-range index | Empty text |
| Array, struct or object | Empty text, even with raw tags. Use a section, select a field or format the value first. |
| Date | ISO 8601 text such as `2026-12-21T09:05:00-05:00`. Use `dateTimeFormat()` first for display. `java.time` values keep their own precision, so a `LocalDate` gives `2026-12-21`. |
| Java UUID | Its standard text |
| Query | Empty text. Convert the rows to an array of structs first. |

On native BoxLang objects, `{{guest.name}}` reads a public field first. If absent, it tries public `getName()` and then `isName()` with no declared parameters, including generated and inherited getters. Private state, arbitrary methods and Java bean lookup are excluded. Getters, lambdas and partial providers can run application code. Pass a struct of selected scalar values to limit what a template can access.

## Escape HTML

Use `{{name}}` for HTML text. Reserve `{{{name}}}` and `{{& name}}` for trusted content you want to insert verbatim.

```boxlang
badge = { label: "<b>R&D</b>" };
writeOutput( mustacheRender( "{{label}} | {{{label}}} | {{& label}}", badge ) );
```

```text
&lt;b&gt;R&amp;D&lt;&#x2f;b&gt; | <b>R&D</b> | <b>R&D</b>
```

The six escaped characters are `&`, `<`, `>`, `"`, `'` and `/`. They become `&amp;`, `&lt;`, `&gt;`, `&quot;`, `&#x27;` and `&#x2f;`, respectively.

## Reuse markup with partials

A partial such as `{{>badge}}` looks up a literal key in the `partials` struct. Supply a template string or a function that returns one. You can change the badge on each render without recompiling the ticket.

```boxlang
ticket = mustacheCompile( "Guest: {{>badge}}" );
writeOutput( ticket.render( { name: "Ada" }, { badge: "{{name}}" } ) );
writeOutput( " / " & ticket.render( { name: "Grace" }, { badge: () => "<b>{{name}}</b>" } ) );
```

```text
Guest: Ada / Guest: <b>Grace</b>
```

Partials inherit the surrounding context stack and start with the default `{{` and `}}` delimiters. Lookup respects the struct's case sensitivity. A missing or null entry yields empty text, as does a provider that returns null. A provider receives no arguments and runs on every inclusion, even if the returned source is cached. If you pass a BoxLang class instance as `partials`, method names count as missing. Explicit closure and lambda fields still work as providers.

A standalone partial tag adds its leading spaces and tabs to each line of the partial source. Newlines inside interpolated values keep their original indentation.

### Inherit a layout

A parent tag such as `{{<layout}}` loads a template from the same `partials` struct. A block such as `{{$body}}` defines default content in the layout. Override it in the caller to customize the page.

```boxlang
layouts = { layout: "<main>{{$body}}Welcome{{/body}}</main>" };
page = mustacheCompile( "{{<layout}}{{$body}}Hello, {{name}}!{{/body}}{{/layout}}" );
writeOutput( mustacheRender( "{{>layout}}", {}, layouts ) );
writeOutput( " " & page.render( { name: "Ada" }, layouts ) );
```

```text
<main>Welcome</main> <main>Hello, Ada!</main>
```

Parents follow the same lookup, provider, delimiter and indentation rules as partials. Only direct child blocks of a parent tag supply overrides. Block names are case-sensitive. When a layout extends another layout, the outermost caller wins. An override applies to the layout it was passed to. If its content uses another parent, that parent takes its own arguments. Each override uses the context at the block's location and the delimiters at its definition. Multiline overrides replace their common indentation with the layout block's indentation.

### Select templates with dynamic names

Prefix a selector with `*` to take a partial or parent name from data. Match the selector, including the star and letter case, in the closing parent tag.

```boxlang
panel = "{{<*layout}}{{$body}}{{>*choice}}{{/body}}{{/*layout}}";
templates = { sidebar: "<aside>{{$body}}{{/body}}</aside>", badge: "{{name}}" };
writeOutput( mustacheRender( panel, { layout: "sidebar", choice: () => "badge", name: "Ada" }, templates ) );
```

```text
<aside>Ada</aside>
```

Selectors support dotted names, `.` and padding around `*`. Each occurrence resolves once. A selector function receives no arguments and its result renders with default delimiters. Mustache uses the resulting text directly as a key without HTML escaping or another lookup in data. Missing selectors and missing templates produce empty text.

## Generate template source with lambdas

A function supplied as data can return Mustache source. Each occurrence runs the function again and renders the result in the current context.

```boxlang
message = "{{hello}} {{##emphasize}}{{title}}{{/emphasize}}";
writeOutput( mustacheRender( message, {
    name: "Ada",
    title: "BoxCon",
    hello: () => "Hello, {{name}}!",
    emphasize: ( body ) => "<strong>" & body & "</strong>"
} ) );
```

```text
Hello, Ada! <strong>BoxCon</strong>
```

- An **interpolation lambda** receives no arguments. Its result uses the default delimiters. The outer tag then applies HTML escaping unless you use triple braces or an ampersand.
- A **section lambda** receives just the original text between the tags, including whitespace and line endings. In a partial or override moved to a new margin, the text includes the new indentation. Here `body` is the string `{{title}}`. The result uses the delimiters active when the section opened.
- An inverted section treats a function as truthy and skips it without calling it.

## Comments, delimiters and whitespace

Use `{{! ... }}` for comments, including multiline comments. A delimiter tag takes two nonempty strings separated by whitespace. The change lasts until the next change or the end of that template.

```boxlang
writeOutput( mustacheRender( "{{! Badge }}{{=<% %>=}}Welcome, <%name%>!", { name: "Ada" } ) );
```

```text
Welcome, Ada!
```

A standalone comment, delimiter change or opening or closing section tag removes the surrounding spaces and tabs on its line and one following LF or CRLF. Inline tags leave surrounding whitespace intact.

## Settings and caching

Create an independent renderer to choose a cache size or limit recursion for one workload. Clearing its cache leaves compiled templates usable.

```boxlang
renderer = mustache( cacheMaxEntries = 2, maxExpansionDepth = 8 );
badge = renderer.compile( "{{name}}" );
writeOutput( renderer.render( "{{name}}", { name: "Ada" } ) );
writeOutput( " / " & renderer.getCacheStats().hits & " hit / " );
renderer.clearCache();
writeOutput( badge.render( { name: "Grace" } ) );
```

```text
Ada / 1 hit / Grace
```

| Setting | Default | Accepted value |
| --- | --- | --- |
| `cacheEnabled` | `true` | Boolean. Set to `false` to skip automatic caching. You can still reuse a compiled template. |
| `cacheMaxEntries` | `200` | Positive integer. A full cache evicts the least recently used entry. |
| `maxExpansionDepth` | `64` | Positive integer. Limits simultaneous partial, parent and lambda expansions. |

To configure the shared renderer used by `mustacheRender()` and `mustacheCompile()`, set `modules.bxMustache.settings` in `boxlang.json` before startup. Keep `enabled` set to `true` and use JSON booleans and numbers without quotes. This example sets a 50-entry limit.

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

Each call to `mustache()` starts with the defaults above, independent of module settings. Both limits must be whole numbers from 1 through 2,147,483,647. The renderer copies their exact values at creation. Settings stay fixed for the renderer's lifetime. Invalid values raise `Mustache.ConfigurationException` with the setting name.

Rendering and compilation share a thread-safe cache per renderer. Cached templates keep rendering while another source compiles. Keys include the exact source and both starting delimiters, preserving case and line endings. The cache holds compiled syntax only. Data, partials and output belong to each render. Partial source and lambda results containing tags are templates too, so each distinct one takes an entry. Pass changing values as data to keep them out of the source.

`getCacheStats()` returns a snapshot with `enabled`, `maxEntries`, `currentEntries`, `hits`, `misses` and `evictions`. A failed compilation counts as a miss and leaves existing entries intact. Disabled caches count no lookups. A compiled template skips the root lookup when you render it. `clearCache()` removes entries and resets counters for that renderer.

## Errors and recursion

Compile templates early to catch invalid syntax. Names can include Unicode and punctuation, with padding around the name. Empty names, embedded whitespace, empty path segments such as `{{guest..name}}` and explicit calls are invalid. Opening and closing names must match exactly, even with case-insensitive data.

```boxlang
try {
    mustacheCompile( "{{##guests}}{{/Guests}}" );
} catch ( Mustache.SyntaxException error ) {
    writeOutput( error.message );
}
```

```text
Unexpected close 'Guests' at line 1, column 12. Expected 'guests' opened at line 1, column 1
```

`Mustache.SyntaxException` reports one-based lines and columns for both LF and CRLF. Templates supplied by partials, parents or lambdas are checked when encountered during rendering. Partial and parent errors include the template name. A partial or provider result that can't be used as text, such as an array or struct, raises `Mustache.PartialException` with the name. Exceptions from getters, providers and lambdas propagate to the caller.

Recursive partials can render a finite tree. Here each child becomes the current context. Give leaf nodes an empty `children` array so lookup stops there.

```boxlang
tree = { name: "Team", children: [
    { name: "Ada", children: [] },
    { name: "Grace", children: [] }
] };
node = "{{name}}{{##children}}[{{>node}}]{{/children}}";
writeOutput( mustacheRender( "{{>node}}", tree, { node: node } ) );
```

```text
Team[Ada][Grace]
```

The root starts at depth zero. Each active partial, parent or lambda uses one level until it returns. Siblings reuse that level. Ordinary sections and iterations use none. Exceeding `maxExpansionDepth` raises `Mustache.ExpansionDepthException` before the next expansion begins.

## Migrate from 1.0

The package name `bx-mustache` and module name `bxMustache` stay the same. Review callers and template files before upgrading.

| In 1.0 | In 2.0 |
| --- | --- |
| `renderMustache()` or a named `view` argument | Use `mustacheRender()` and rename `view` to `data`. Positional arguments keep their order. |
| `mustacheTokenize()`, `mustacheParse()`, `tokenize()` or `parse()` | Use `mustacheCompile()` to validate and reuse source. Tokens and syntax trees are private. |
| Direct construction or injected tokenizer, parser or cache | Create a renderer with `mustache()`. |
| `configureCache()` | Create a renderer with the desired settings. Pass positive integer limits. Use `clearCache()` to discard entries. |
| `{{/#guests}}` in a template file | Close with `{{/guests}}`. Match the opening name's case. |
| Java bean lookup, implicit method calls or automatic JSON output | Prepare a struct of display values, pass an explicit lambda or serialize complex values yourself. |
| Dates printed as `{ts '2026-12-21 09:05:00'}` | Dates print as ISO 8601, such as `2026-12-21T09:05:00-05:00`. Format display dates with `dateTimeFormat()`. |
| Context argument to an interpolation lambda or render callback in a section lambda | Capture application data in a closure. Take no arguments for interpolation or just the raw body for a section. Return template source. |

## Coding assistant skill

Copy [SKILL.md](https://github.com/tonyjunkes/bx-mustache/blob/main/SKILL.md) from the installed module into your project's skills directory under `bx-mustache/SKILL.md`. For example, Codex uses `.agents/skills/bx-mustache/SKILL.md`. The skill helps your assistant write BoxLang templates, choose a rendering function and troubleshoot unexpected output.

## Contributing

[Report an issue](https://github.com/tonyjunkes/bx-mustache/issues) with the template, sample data, expected output and actual result. See the [contributor guide](https://github.com/tonyjunkes/bx-mustache/blob/main/CONTRIBUTING.md) for development, testing and release instructions.

## Acknowledgments

Thanks to the [Mustache community](https://mustache.github.io/) for the specification, examples and implementations that inspired this module.
