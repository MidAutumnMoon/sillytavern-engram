# Engram

Engram is a SillyTavern memory extension (React 19 + Vite 8 + Tailwind v4) at the repo root. Read-only vendored upstreams live in `vendor/` (see `vendor/README.md`).

## Repo conventions

- Node 24 (`.node-version`), pnpm.
- `@/` alias for `src/`; explicit `.ts`/`.tsx` extensions; no `index.ts` barrels.
- All SillyTavern API access goes through `@/sillytavern`. Never use bare `SillyTavern`/`TavernHelper`/`EjsTemplate`/`Mvu`/`toastr` globals — they race with sibling-extension load order.
- Static imports by default; `vite.config.ts` sets `codeSplitting: false`, so dynamic imports only help for cycles or deferred evaluation.
- `dist/` is generated; don't read it.
- Single source of truth for state; don't duplicate queries, config merges, or range logic across layers. Grep siblings when fixing a bug.
- Style: oxfmt (`.oxfmtrc.json`: 4-space, width 80, double quotes, semicolons); lint with `pnpm lint` (oxlint).
- `vendor/` is read-only (AFPL/AGPL upstreams). Patch plugin code; update via `scripts/update-vendor.sh`, then `pnpm gen:types` (writes `src/types/vendor/jsr-function.d.ts`) after `JS-Slash-Runner` updates and commit the result. Check file size before grepping vendor (tokenizer models, source maps, fonts).
- `manifest.json` is the version source of truth; keep `package.json` in sync.

## SillyTavern dev loop

SillyTavern loads the extension from disk (`manifest.json` → `dist/index.js`). Source changes need `pnpm build` (~2s) and a browser refresh; `pnpm dev:watch` rebuilds on change.

Setup from `vendor/SillyTavern`:

```sh
npm ci
node server.js          # 127.0.0.1:8000
```

Link once (ignored by SillyTavern's `.gitignore`):

```sh
ln -s ../../../../../.. vendor/SillyTavern/public/scripts/extensions/third-party/engram-ng
```

Enable Engram in the extension manager. If <http://127.0.0.1:8000> is unreachable, the user hasn't launched SillyTavern — say so. After UI-affecting edits, rebuild and refresh via Playwright MCP (`browser_navigate`, or `browser_evaluate` with `location.reload()`); batch edits into one build.

## Verify Changes

After making changes:

1. `pnpm typecheck`
2. `pnpm lint`
3. `pnpm test`
4. `pnpm build`
5. `pnpm check:types`

## VCS

Use `jj` vcs exclusively. Conventional commits (`type(scope): summary`), land on `master`. Colocated git is available for pushes. Don't commit on behalf of the user without permission.
