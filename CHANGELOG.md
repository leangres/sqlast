# Changelog

All notable changes to sqlast. Version headers mirror the published
bazel-registry entries.

## 0.1.0 — carved out of polyglot

`Polyglot.Sql.{Ast,Render}` extracted from `fastverk/polyglot` with
`git filter-repo`, history preserved (3 commits).

**Why it moves.** The dialect-neutral SQL AST is the base of the leangres
dependency graph: the Postgres dialect layer extends it through the `Ext` type
parameter, and `Polyglot/Sql/Ast.lean`'s own header already named
`@rules_postgres//lean/Pg/Ast` as its consumer. Owning it here lets the SQL
tower be published as compiled oleans end to end.

**Dep-free, and to be kept that way.** `Ast.lean` imports nothing at all;
`Render.lean` and `SqlSmoke.lean` import only it. Lean core is the entire
dependency set — no mathlib, no batteries.

**Plain semver, not the leangres Postgres-version scheme.** The other leangres
modules version as `<pg_major>.<pg_minor>.<patch>` because they model a specific
Postgres release. This one does not model Postgres at all — it is ANSI shapes
parameterised over a dialect — so tagging it `17.6.0` would imply a coupling
that does not exist and would force consumers through a `compatibility_level`
bump on every Postgres major for zero content change.

**Ships compiled.** `//lean:sqlast_oleans` publishes the olean tree;
`//lean:smoke_test` consumes the compiled library via `deps` rather than
re-listing sources, so CI exercises the seam a downstream module will use.
Requires `rules_lean` 0.6.1 — earlier releases' `lean_olean_archive` fails on
linux.
