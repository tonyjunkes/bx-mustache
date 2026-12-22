# Restrict object lookup to the BoxLang data model

Version 1.0 can treat a public method as a lambda when a template names the method directly. Version 2.0 allows public BoxLang properties, recognized zero-argument accessors and explicitly supplied lambdas, and excludes arbitrary methods, private state, runtime internals and reflective Java bean lookup. Applications using Java objects must expose the intended data themselves so that template names cannot select arbitrary behavior.
