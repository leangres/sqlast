/-
`Polyglot.Sql.Render` — pretty-print a `Polyglot.Sql.Ast.Module` (DDL
banner + statements) to SQL DDL source.

Kernel renderer (dep-free, Lean-core only — imports only
`Polyglot.Sql.Ast`, no Lir). The engine-side `Polyglot.Sql.OfLir`
lowers a semantic `Lir.Module` into a `Sql.Ast.Module`; this module
turns that AST into the final SQL string. Sibling to
`Polyglot.Java.Render` / `Polyglot.Typescript.Render`.

This is the second stage of the SQL two-stage renderer, matching the
Java/TypeScript shape: `OfLir.lower : Lir.Module → Sql.Ast.Module`
then `Render.render : Sql.Ast.Module → String`.
-/

import Polyglot.Sql.Ast

namespace Polyglot.Sql.Render

open Polyglot.Sql.Ast

/-! ## Comments

    SQL's line comment is `-- text`; a block is adjacent `-- lines`;
    a doc block uses `/* ... */`, mirroring the JSDoc visual style
    minus the second `*` so the comment can't accidentally close as a
    nested comment. -/

def renderComment : Comment → String
  | .line t      => "-- " ++ t
  | .block []    => ""
  | .block ls    => String.intercalate "\n" (ls.map (fun l => "-- " ++ l))
  | .docBlock [] => ""
  | .docBlock ls =>
      let body := String.intercalate "\n" (ls.map (fun l =>
        if l.isEmpty then " *" else " * " ++ l))
      "/*\n" ++ body ++ "\n */"

/-! ## DDL statements -/

def renderStmt : Stmt → String
  | .createDomain name typeSql =>
      s!"CREATE DOMAIN {name} AS {typeSql};"
  | .createComposite name cols =>
      let colSql := cols.map (fun (n, ty) => s!"{n} {ty}")
      s!"CREATE TYPE {name} AS (" ++ String.intercalate ", " colSql ++ ");"
  | .createEnum name values =>
      let vals := String.intercalate ", " (values.map (fun v => s!"'{v}'"))
      s!"CREATE TYPE {name} AS ENUM ({vals});"
  | .comment c => renderComment c
  | .raw text  => text

/-! ## Module → String

    A blank-line-separated banner of comments, then a blank-line-
    separated body of statements, joined by a blank line and
    terminated with a trailing newline. Empty sections are dropped so
    no stray blank lines appear. -/

def render (m : Module) : String :=
  let bannerLines := m.comments.map renderComment
  let declLines := m.stmts.map renderStmt
  let banner := String.intercalate "\n" bannerLines
  let body := String.intercalate "\n\n" declLines
  let parts := (if banner.isEmpty then [] else [banner]) ++
               (if body.isEmpty then [] else [body])
  String.intercalate "\n\n" parts ++ "\n"

end Polyglot.Sql.Render
