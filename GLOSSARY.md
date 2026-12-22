# Mustache rendering

Mustache combines a template with data to produce text.

## Language

**Template**

Text containing literal content and Mustache **tags**.

**Renderer**

The part of Mustache that combines a **template** with data and any **partials** to produce text.

**Compiled template**

A reusable **template** whose syntax has been checked and whose data and **partials** are supplied each time it renders.

**Tag**

A Mustache expression enclosed by the active delimiters, such as `{{name}}`.

**Context**

A value against which a **tag** can look up a name. The current context is the innermost one.

**Context stack**

The ordered **contexts** available during rendering. Lookup starts in the current context and works outward.

**Dotted name**

A name such as `user.profile.name`. Only the first part searches the **context stack**. Each subsequent part is resolved against the preceding result.

**Interpolation**

The insertion of a value into the output. Ordinary interpolation escapes HTML, while triple braces and ampersand **tags** request unescaped text.

**Section**

A region of a **template** enclosed by matching opening and closing **tags**. Its value determines whether and how often the region renders.

**Falsey value**

A value for which an ordinary **section** has no items to render. Missing names, null, false, numeric zero, empty strings and empty lists are falsey. Nonempty strings such as `"false"` and `"0"` are truthy.

**Inverted section**

A **section** that renders once when its corresponding ordinary **section** would have no values to render.

**Partial**

A named **template** included at the position of a partial **tag**, using the surrounding **context stack**.

**Partial provider**

A callable that takes no arguments and supplies the source of a **partial** or **parent** each time it is included.

**Expansion depth**

The number of **partial**, **parent** and **lambda** expansions still active inside a render. Sibling expansions and successive items in a **section** do not accumulate depth.

**Parent**

A named **template** included through inheritance. The calling **template** can override its **blocks**.

**Block**

A named region of a **template** with default content that an inheritance override can replace.

**Dynamic name**

A reference such as `*layout` that takes the name of a **partial** or **parent** from the **context stack**.

**Lambda**

A callable value supplied as data for an **interpolation** or **section**. Its result can contain Mustache markup.

**Interpolation lambda**

A **lambda** called without arguments. Its result is a **template** interpreted with the default delimiters before **interpolation**.

**Section lambda**

A **lambda** that receives the original, unrendered text between a **section**'s opening and closing **tags**. Its result is a **template** interpreted with the delimiters in effect when the section opened.
