# Define 2.0 compatibility around Mustache rendering

Version 1.0 exposed tokens, syntax trees and injectable collaborators. That made internal parser changes affect application code. Version 2.0 preserves Mustache conformance, the `bx-mustache` package and the `bxMustache` module name. Applications use the public rendering and compilation functions described in the [migration guide](../../README.md#migrate-from-10).
