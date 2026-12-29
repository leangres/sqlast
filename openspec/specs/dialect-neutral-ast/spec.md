# Dialect-neutral SQL AST

## Purpose
Define the SQL shapes that every dialect shares, and the seam through which a dialect adds its own.

## Requirements

### Requirement: Dialect extension by type parameter
Expressions and select sources SHALL take the dialect's own constructors through a type parameter, so that a dialect can extend them without editing this module. Evidence: `lean/Polyglot/Sql/Ast.lean`; pgast instantiates it.

#### Scenario: A dialect adds an operator
- **WHEN** a dialect defines its own expression extension type
- **THEN** it can build expressions that mix generic and dialect constructors, and a different dialect's expressions have a different type

### Requirement: No imports beyond Lean core
The AST SHALL import nothing, and the renderer SHALL import only the AST.

#### Scenario: A consumer takes the module
- **WHEN** a downstream module depends on sqlast
- **THEN** no mathlib, batteries, or Postgres dependency enters its graph

### Requirement: Compiled distribution
The module SHALL ship as compiled oleans that a consumer can build against without listing sources. Evidence: `//lean:smoke_test`, `//lean:sqlast_oleans`.

#### Scenario: Build against the compiled library
- **WHEN** the smoke test takes the library through `deps`
- **THEN** it compiles without re-listing any sqlast source

#### Scenario: Archive contents
- **WHEN** CI inspects the olean archive
- **THEN** it holds one regular-file olean per source and no symlinks

### Requirement: Plain semantic versioning
The module SHALL use plain semver and not a Postgres-release version.

#### Scenario: Postgres releases a new major
- **WHEN** the other modules move to a new Postgres major
- **THEN** sqlast keeps its version unless its own content changed
