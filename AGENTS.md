# Working on sqlast

The SQL AST that every dialect shares. It is the base of the leangres modules, it changes rarely, and a change reaches all of them.

[README.md](README.md) explains the module. [openspec/README.md](openspec/README.md) lists what it does today and what is planned.

## Skill routing

| Task | Skill |
| --- | --- |
| Change a type or constructor | [sqlast-change-base-ast](.agents/skills/sqlast-change-base-ast/SKILL.md) |
| Edit or review any `.lean` file | [leangres-proof](.agents/skills/leangres-proof/SKILL.md) |
| Bump, tag, publish, or move a pin | [leangres-release](.agents/skills/leangres-release/SKILL.md) |
| Think through an idea, or write a change | [openspec-explore](.agents/skills/openspec-explore/SKILL.md), [openspec-propose](.agents/skills/openspec-propose/SKILL.md) |
| Implement a change | [openspec-apply-change](.agents/skills/openspec-apply-change/SKILL.md) |
| Revise, sync or archive a change | [openspec-update-change](.agents/skills/openspec-update-change/SKILL.md), [openspec-sync-specs](.agents/skills/openspec-sync-specs/SKILL.md), [openspec-archive-change](.agents/skills/openspec-archive-change/SKILL.md) |

Small fixes need no OpenSpec change. Write one when behavior, a public type or another module changes.

## Decisions

- Postgres-specific shapes go in pgast, through the `Ext` type parameter.
- The AST imports nothing. Keep it that way.
- The version is plain semver, because this module describes no Postgres release.
- State what supports a claim: proven for all inputs, checked on concrete data, pinned output, compared with Postgres, assumed, or planned.
- Lean core only. No mathlib, batteries or cslib.
- Published registry versions are immutable. Ask before pushing a tag or a registry entry.
- This repository is public. Do not name private consumers or describe unfixed problems in live systems.
- Use American English. Update the skill or spec when a workflow changes, instead of adding notes here.

## Commands

```sh
bazel test //lean:smoke_test
bazel build //lean:sqlast_oleans
openspec validate --all --strict --no-interactive
```

CI decides. If the Bazel registry is not reachable, `leangres-proof` has a way to compile the Lean files without Bazel.
