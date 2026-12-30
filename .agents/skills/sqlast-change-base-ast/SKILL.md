---
name: sqlast-change-base-ast
description: Change a type in sqlast, the base SQL AST. Use before adding, removing or altering a constructor or type parameter in lean/Polyglot/Sql.
---

# Change the base AST

Every module that builds SQL compiles against these types, so ask first whether the change belongs here.

1. Is the shape in standard SQL and useful to a second dialect? If not, add it to the dialect's own extension type. For Postgres that is `ExprExt` or `SelectSourceExt` in [pgast](https://github.com/leangres/pgast).
2. Keep the number of type parameters. Adding one breaks every use of `Expr` downstream.
3. Update the renderer in `lean/Polyglot/Sql/Render.lean` in the same change.
4. Extend `lean/Polyglot/Sql/SmokeTest.lean` so that it uses the new shape through the compiled library.
5. Compile pgast against your checkout, and read which matches break:

   ```sh
   cd ../pgast && python3 .agents/skills/leangres-proof/scripts/check_lean.py
   ```

6. Name each new or changed constructor in `CHANGELOG.md`.

Existing printed output must not change. pgast's pins will show it if it does.
