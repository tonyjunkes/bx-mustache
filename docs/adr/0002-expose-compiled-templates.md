# Expose compiled templates and keep parsing private

Version 1.0 ties inspection tools and injected parsers to a public syntax tree that copies raw section bodies, while rendering uses a compact representation. Version 2.0 exposes compilation through an immutable, thread-safe template that accepts fresh data and partials on each render. Applications can validate source and reuse work while the engine remains free to change its internal representation.
