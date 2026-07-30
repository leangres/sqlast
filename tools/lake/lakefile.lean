import Lake
open Lake DSL

-- Minimal Lake workspace: pins the Lean toolchain this module type-checks under.
--
-- Dep-free. `Polyglot.Sql.Ast` imports nothing at all, and Render + SqlSmoke
-- import only it, so Lean core is the whole dependency set. rules_lean >= 0.5.1
-- accepts a zero-package workspace, so there is no nominal `require` here.
--
-- The toolchain version must match every repo that consumes this module's
-- oleans. `.olean` is neither Lean-version- nor architecture-portable (it is a
-- compacted heap image), so a mismatch is a hard failure at use, not a warning.
package «sqlast» where
