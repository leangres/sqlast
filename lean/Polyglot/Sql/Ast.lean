/-
`Polyglot.Sql.Ast` — generic SQL AST, parameterized over a dialect
extension hatch.

This is the ANSI-shape baseline. Dialects (Postgres, MySQL, etc.)
extend it via the `Ext` type parameter on `Expr` + `SelectSource`,
which lets each dialect contribute its own constructors without
either modifying this file or losing the type-level distinction
between generic and dialect-specific shapes.

Pattern A in the SQL-split design (`tools-audit-sql-split-design.md`
in the Gnomon rfcs repo): extension via type parameter, mutual
recursion threads sub-Exprs through the `Ext` hatch. Sibling to
`Polyglot.C.Ast` + `Polyglot.Python.Ast` in atlas role, but unlike
those (which are monolithic per-language) this one is shared.

The PG-specific layer lives at `@rules_postgres//lean/Pg/Ast`
which:
  * defines `ExprExt`, `SelectSourceExt`, `BodyStmt`, the
    `Create*Stmt` family, `Identifier`, `PgType`, `Volatility`,
    `FuncParam`, etc.
  * adds `abbrev Expr := Polyglot.Sql.Ast.Expr ExprExt` and
    `abbrev SelectSource := Polyglot.Sql.Ast.SelectSource
      SelectSourceExt ExprExt`

POC proof in `lean/Gnomon/_draft/SqlSplit/` (Gnomon repo); arrives
as part of PgAst extraction Phase 1b, ~2026-06-01. See
`narrative/sql-split-phase-1b-execution-plan.md` in Gnomon.
-/

namespace Polyglot.Sql.Ast

/-! ## Literal constants

    The closed sum of literal values an emitter can produce. Replaces
    a per-emitter string-smuggling escape hatch (Tightening A of the
    Gnomon libpg_query integration). Dialect-specific literals (PG's
    `infinity` timestamp value, MySQL's date literals) belong in the
    dialect's `Ext` constructors, not here. -/
inductive LitConst where
  | int  (n : Int) : LitConst
  | text (s : String) : LitConst
  | bool (b : Bool) : LitConst
  | null : LitConst
deriving DecidableEq, Repr

/-! ## JOIN kinds (ANSI) -/

inductive JoinKind where
  | inner       : JoinKind
  | leftOuter   : JoinKind
  | rightOuter  : JoinKind
  | fullOuter   : JoinKind
  | cross       : JoinKind
deriving DecidableEq, Repr

def JoinKind.toSql : JoinKind → String
  | .inner      => "INNER JOIN"
  | .leftOuter  => "LEFT JOIN"
  | .rightOuter => "RIGHT JOIN"
  | .fullOuter  => "FULL JOIN"
  | .cross      => "CROSS JOIN"

/-! ## DDL-statement structures (ReferentialAction, TriggerTiming /
    Event / Level, ColumnDef, TableConstraint, WithCte, IndexElem,
    CreateIndexStmt, CreateSchemaStmt) live in dialect modules
    (e.g. `Pg.Stmt` in rules_postgres) because the production
    consumers reference dialect-typed fields (PgType, dialect Expr).
    The dialect-independent shapes are minimal enough that
    duplication across dialects is cheap; future consumers
    that want shared shapes can factor by import. -/

/-! ## Expr — generic SQL expression AST, parameterized by `Ext`.

    Sub-Exprs in the extension hatch cycle through `Ext` (which
    will be a dialect-specific inductive whose constructors carry
    `Expr Ext` sub-fields). Pattern A — see the Gnomon design doc. -/

inductive Expr (Ext : Type) where
  -- Leaves
  | var       : String → Expr Ext
  | field     : Expr Ext → String → Expr Ext
  | litConst  : LitConst → Expr Ext
  | countStar : Expr Ext
  -- Boolean / comparison (binary)
  | eq             : Expr Ext → Expr Ext → Expr Ext
  | ge             : Expr Ext → Expr Ext → Expr Ext
  | lt             : Expr Ext → Expr Ext → Expr Ext
  | gt             : Expr Ext → Expr Ext → Expr Ext
  | and_           : Expr Ext → Expr Ext → Expr Ext
  | or_            : Expr Ext → Expr Ext → Expr Ext
  | isDistinctFrom : Expr Ext → Expr Ext → Expr Ext
  -- Unary
  | not_      : Expr Ext → Expr Ext
  | isNull    : Expr Ext → Expr Ext
  | isNotNull : Expr Ext → Expr Ext
  -- Function call (raw String name — for catalog-grounded forms
  -- the dialect adds an Ext constructor carrying its Identifier)
  | call      : String → List (Expr Ext) → Expr Ext
  -- EXISTS subqueries (raw String table — dialect Ext carries
  -- the qualified / builtin / local variants)
  | existsIn          : String → Expr Ext → Expr Ext
  | existsInAliased   : String → String → Expr Ext → Expr Ext
  -- Coalesce + typeCast (generic typeCast carries a String type
  -- label; dialect-typed casts add an Ext constructor)
  | coalesce  : List (Expr Ext) → Expr Ext
  | typeCast  : Expr Ext → String → Expr Ext
  -- Arithmetic
  | plus      : Expr Ext → Expr Ext → Expr Ext
  | minus     : Expr Ext → Expr Ext → Expr Ext
  | multiply  : Expr Ext → Expr Ext → Expr Ext
  | divide    : Expr Ext → Expr Ext → Expr Ext
  -- Pattern + range
  | like      : Expr Ext → Expr Ext → Expr Ext
  | between   : Expr Ext → Expr Ext → Expr Ext → Expr Ext
  -- Aggregates. `aggCallOrdered` takes a single `orderBy` Expr +
  -- direction flag (production needs are all single-column ordering
  -- inside aggregates).
  | aggCallOrdered
      (name : String)
      (args : List (Expr Ext))
      (orderBy : Expr Ext)
      (orderDesc : Bool)
    : Expr Ext
  | aggCallDistinct
      (name : String) (arg : Expr Ext)
    : Expr Ext
  | aggCallFiltered
      (name : String)
      (args : List (Expr Ext))
      (filter : Expr Ext)
    : Expr Ext
  -- Array / row constructors
  | arrayLit  : List (Expr Ext) → Expr Ext
  | arrayIdx  : Expr Ext → Expr Ext → Expr Ext
  | rowExpr   : List (Expr Ext) → Expr Ext
  -- EXTRACT(field FROM expr)
  | extract   : (field : String) → Expr Ext → Expr Ext
  -- CASE — parallel-lists encoding (conds || results) for both
  -- searched-CASE (caseWhen) and simple-CASE (caseSimple). The
  -- two-list shape keeps `printExpr`-style walkers under Lean's
  -- structural-recursion checker (List.map sees the sub-terms;
  -- List (Expr × Expr) does not). Callers ensure same-length lists;
  -- printer truncates to the shorter.
  | caseWhen
      (conds : List (Expr Ext))
      (results : List (Expr Ext))
      (elseExpr : Option (Expr Ext))
    : Expr Ext
  | caseSimple
      (subject : Expr Ext)
      (whenVals : List (Expr Ext))
      (thenResults : List (Expr Ext))
      (elseExpr : Option (Expr Ext))
    : Expr Ext
  -- IN list / concat
  | inList
      (x : Expr Ext)
      (vals : List (Expr Ext))
    : Expr Ext
  | concat    : Expr Ext → Expr Ext → Expr Ext
  -- Scalar subquery — full production shape:
  --   (SELECT <col> FROM <fromTable> [AS <alias>]
  --    [WHERE <whereCond>] [ORDER BY <orderBy> [DESC|ASC]]
  --    [LIMIT <limit>])
  -- The richer SelectQuery shape lives in SelectQuery itself;
  -- this constructor is the inline scalar-subquery form used
  -- when a single SELECT value is needed mid-Expr (e.g. inside
  -- COALESCE).
  --
  -- No `:= none` defaults: Lean's kernel rejects optParam on
  -- inductive constructors whose fields are nested Option of
  -- the same inductive. Callers pass `none` positionally.
  | selectScalar
      (col : Expr Ext)
      (fromTable : String)
      (alias : Option String)
      (whereCond : Option (Expr Ext))
      (orderBy : Option ((Expr Ext) × Bool))
      (limit : Option Nat)
    : Expr Ext
  -- Dialect extension hatch — `Ext` is an inductive in the
  -- consumer (e.g. `Pg.Ast.ExprExt`) whose constructors can
  -- carry `Expr Ext` sub-fields by mutual recursion.
  | ext       : Ext → Expr Ext

/-! ## SelectSource — FROM clause source, parameterized by two
    extension types.

    SelectSource references Expr (in `join.on` and function-call
    args), so it needs both its own extension type (`ExtSrc`) and
    the Expr extension type (`ExtExpr`) to thread the parameterized
    Expr through. -/

inductive SelectSource (ExtSrc : Type) (ExtExpr : Type) where
  | table
      (name : String)
      (alias : Option String)
    : SelectSource ExtSrc ExtExpr
  | join
      (lhs : SelectSource ExtSrc ExtExpr)
      (rhs : SelectSource ExtSrc ExtExpr)
      (kind : JoinKind)
      (on : Expr ExtExpr)
    : SelectSource ExtSrc ExtExpr
  | functionCall
      (name : String)
      (args : List (Expr ExtExpr))
      (alias : Option String)
    : SelectSource ExtSrc ExtExpr
  | functionCallWithOrdinality
      (name : String)
      (args : List (Expr ExtExpr))
      (tableAlias : String)
      (columnAliases : List String)
    : SelectSource ExtSrc ExtExpr
  | empty : SelectSource ExtSrc ExtExpr
  | ext   : ExtSrc → SelectSource ExtSrc ExtExpr

/-! ## SelectQuery — minimal SELECT shape for inline use (FOR-loop
    sources, INTO targets, scalar subqueries that need richer
    shape than `selectScalar`). -/

structure SelectQuery (ExtSrc : Type) (ExtExpr : Type) where
  projections : List (Expr ExtExpr)
  source      : SelectSource ExtSrc ExtExpr
  whereCond   : Option (Expr ExtExpr) := none
  /-- ORDER BY list — pairs of (expression, descending?). Empty
      means no ORDER BY clause. -/
  orderBy     : List ((Expr ExtExpr) × Bool) := []
  limit       : Option (Expr ExtExpr) := none

/-! ## ColumnDef / TableConstraint / WithCte / IndexElem /
    CreateIndexStmt / CreateSchemaStmt + ReferentialAction +
    TriggerTiming/Event/Level: moved out of the generic layer.
    Dialect modules (`Pg.Stmt` in rules_postgres) define their own
    dialect-typed versions; a future refactor can re-introduce
    ANSI-shape generics here as parameterized structures +
    extension hatches if a second consumer wants them.
-/

/-! ## Comments

    The comment shapes a DDL emitter produces, mirroring
    `Polyglot.Core.Lir.Comment` so the OfLir lowering is a direct
    constructor map. Carried at the module banner and as a
    statement-level `Stmt.comment`. -/

inductive Comment where
  /-- A single `-- text` line. -/
  | line     : String → Comment
  /-- A run of adjacent `-- line` comments. -/
  | block    : List String → Comment
  /-- A `/* ... */` doc block. -/
  | docBlock : List String → Comment
deriving Repr

/-! ## DDL statements — the closed set of top-level DDL forms the
    dialect-independent emitter produces.

    Unlike `Expr` / `SelectSource`, these forms carry no sub-`Expr`,
    so they need no `Ext` parameter: the type names are already
    rendered to strings by the lowering (SQL type names are a single
    token and don't take generics). Dialect-typed DDL (PgType columns,
    catalog-grounded refs) lives in dialect modules; this layer is the
    ANSI-shape baseline used by the polyglot Lir → SQL projection. -/

inductive Stmt where
  /-- `CREATE DOMAIN <name> AS <typeSql>;` — a scalar domain over a
      base type whose SQL spelling is already resolved to `typeSql`. -/
  | createDomain  (name : String) (typeSql : String) : Stmt
  /-- `CREATE TYPE <name> AS (<col> <typeSql>, ...);` — a composite
      type. Columns are (name, rendered-type) pairs. -/
  | createComposite (name : String) (cols : List (String × String)) : Stmt
  /-- `CREATE TYPE <name> AS ENUM ('v1', 'v2', ...);` — an enum type.
      Values are the bare labels; the renderer quotes them. -/
  | createEnum    (name : String) (values : List String) : Stmt
  /-- A standalone comment statement. -/
  | comment       (c : Comment) : Stmt
  /-- A verbatim DDL fragment passed through unchanged (the SQL raw
      escape hatch — e.g. `CREATE INDEX ...` that has no dedicated
      node in this minimal DDL surface). -/
  | raw           (text : String) : Stmt
deriving Repr

/-! ## Module — the root of a SQL DDL file: an optional comment
    banner followed by the DDL statements. This is the target type
    of the Lir → SQL lowering and the input to `Polyglot.Sql.Render`. -/

structure Module where
  /-- Banner comments rendered ahead of the statements. -/
  comments : List Comment := []
  /-- The DDL statements, in source order. -/
  stmts    : List Stmt := []
deriving Repr

end Polyglot.Sql.Ast
