# Haxe Fantasy VM — Commit Convention

This project uses [Conventional Commits](https://www.conventionalcommits.org/) enforced by commitlint and powered by commitizen.

## Format

```
<type>(<optional scope>): <subject>

[optional body]

[optional footer(s)]
```

## Types

| Type | Release | Description |
|------|---------|-------------|
| `feat` | **minor** | New capability — a new opcode, a new layout mode, a new host target |
| `fix` | **patch** | Bug fix — VM crash, layout drift, IR mismatch |
| `perf` | **patch** | Performance improvement — faster dispatch, tighter layout pass |
| `revert` | **patch** | Revert a previous commit |
| `docs` | **patch** | Documentation only — SPEC, README, inline docs |
| `style` | **patch** | Code style — formatting, semicolons, no logic change |
| `refactor` | **patch** | Code change that neither fixes a bug nor adds a feature |
| `test` | **patch** | Adding or correcting tests |
| `build` | **patch** | Build system — hxml changes, CI config, dependencies |
| `ci` | **patch** | CI configuration — GitHub Actions, hooks |
| `chore` | **patch** (hidden) | Maintenance — .gitignore, file cleanup |
| `wip` | **none** (hidden) | Work in progress — never appears in changelog |

## Breaking Changes

A `BREAKING CHANGE` footer or `!` after the type/scope triggers a **major** release:

```
feat(vm64)!: remove I32Add opcode — all arithmetic is now Int64

BREAKING CHANGE: I32Add, I32Sub, I32Mul removed. Use I64Add, I64Sub, I64Mul.
```

## Scopes (suggested, not enforced)

- `ir` — IR types, node kinds, token seam
- `compiler` — tokenizer, parser, emitter, chunk
- `vm` — VM runtime, dispatch, stack
- `vm64` — 64-bit VM
- `layout` — layout engine
- `host` — render targets (canvas, CRT, React)
- `ecosystem` — storefront, creators, revenue
- `api` — PHP backend
- `www` — browser output, console UI
- `tests` — test suite
- `build` — build config, hxml
- `ci` — CI/CD, hooks, release

## Examples

```
feat(vm64): add closure support with upvalue capture
fix(layout): correct fractional distribution in nested row layouts
perf(compiler): cache token resolution in parser
docs(SPEC): document 64-bit memory model and segmented address space
test(vm): add exhaustive opcode dispatch coverage
build: add semantic-release with conventional commits
```

## How to Commit

Use `npm run commit` (commitizen) for an interactive prompt that builds valid commits:

```bash
npm run commit
```

Or write commits manually following the format above. The pre-push hook validates with commitlint.
