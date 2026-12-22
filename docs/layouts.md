# Build a guest list from template files

Use a layout for the page, a block for the part that changes and a partial for each guest. The application reads the files once. Each render supplies its own guests and chooses how to display them.

## Create the templates

Save these three files in the same directory. Use a single `#` for sections in a Mustache file. BoxLang only needs the doubled `##` inside quoted BoxLang strings.

**layout.mustache**

```mustache
<main>
  <h1>{{title}}</h1>
  {{$body}}Welcome{{/body}}
</main>
```

**guests.mustache**

```mustache
{{<layout}}
  {{$body}}
    <ul>
      {{#guests}}
      {{>*row}}
      {{/guests}}
      {{^guests}}
      <li>No guests yet</li>
      {{/guests}}
    </ul>
  {{/body}}
{{/layout}}
```

**guest.mustache**

```mustache
<li>{{name}} at {{title}}</li>
```

The parent tag `{{<layout}}` looks up the literal key `layout` in the partials struct. Its direct child block `body` replaces the layout's default greeting. Inside the list, `{{>*row}}` looks up the value of `row` in the data and uses that value as a partial key. Each guest supplies `name`. Both `title` and `row` come from the surrounding page data.

## Render two pages

Save this script as `render.bxs` beside the templates and run `boxlang render.bxs` from that directory. The script trims the outer whitespace from the files and supplies one line ending per row.

```boxlang
page = mustacheCompile( trim( fileRead( "guests.mustache" ) ) );
templates = {
    layout: trim( fileRead( "layout.mustache" ) ),
    guest: trim( fileRead( "guest.mustache" ) ) & char( 10 ),
    compact: "<li>{{name}}</li>" & char( 10 )
};
event = { title: "BoxCon", row: "guest", guests: [ { name: "Ada & Grace" } ] };
writeOutput( page.render( event, templates ) );
writeOutput( char( 10 ) );
writeOutput( page.render( { title: "Meetup", guests: [] }, templates ) );
```

```text
<main>
  <h1>BoxCon</h1>
  <ul>
    <li>Ada &amp; Grace at BoxCon</li>
  </ul>
</main>
<main>
  <h1>Meetup</h1>
  <ul>
    <li>No guests yet</li>
  </ul>
</main>
```

Change `row` to `"compact"` to get `<li>Ada &amp; Grace</li>` without recompiling the page. Keep the available templates in the map so a selector can only choose among those keys. If the key is missing, the partial produces empty text. The fallback depends on the guest list, so a missing row template can leave an empty `<ul>` even when guests exist.

## Choose when to read files

For templates that change only at deployment, keep the compiled page and the source strings together. To read a file on each inclusion, supply a provider such as `layout: () => fileRead( "layout.mustache" )`. A provider for a row runs once per guest, even on a cache hit. Read the row once before rendering if all guests use the same file.

Compilation checks the page itself. Render with at least one guest for each row format to catch syntax errors in those partials. Also render an empty list to check the fallback. See [errors and recursion](../README.md#errors-and-recursion) for exception types and [settings and caching](../README.md#settings-and-caching) for cache behavior.
