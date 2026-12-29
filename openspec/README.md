# sqlast OpenSpec

`specs/` says what this module does today, and each requirement names the target or
file that shows it. `changes/` holds proposed work. A change is a plan, not a
capability: nothing in it is true until its tasks are done and it is archived.

## Specs

| Spec | Covers |
| --- | --- |
| [dialect-neutral-ast](specs/dialect-neutral-ast/spec.md) | The AST, the extension seam, distribution, versioning |

## Open changes

None.

Work on sub-queries and data-modifying CTEs is planned in
[pgast](https://github.com/leangres/pgast/tree/main/openspec). It is designed to leave
the type parameters here unchanged.

## Commands

```sh
npm install -g @fission-ai/openspec@2.4.2
openspec list
openspec status --change NAME
openspec validate --all --strict --no-interactive
```

CI runs the last command on every pull request. The `openspec-*` skills in
`.agents/skills` are OpenSpec 2.4.2's own output. Refresh them with `openspec update`
instead of editing them.
