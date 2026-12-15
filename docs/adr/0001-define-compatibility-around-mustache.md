# Define 2.0 compatibility around Mustache rendering

Version 1.0 exposes tokens, syntax trees and injectable collaborators, which ties internal changes to several public contracts. For 2.0 we will keep the `bx-mustache` package, the `bxMustache` module identity and Mustache conformance while allowing breaking changes to the BoxLang API, settings and extensions. This gives the rewrite room to simplify the engine for application developers, with migration guidance for affected callers.
