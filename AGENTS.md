# Engram

Engram is a SillyTavern memory extension (React + Vite + pnpm + Tailwind) at the repo root. Read-only vendored upstreams live in `vendor/` (see `vendor/README.md`).

## Repo conventions

- `@/` alias for `src/`; explicit `.ts`/`.tsx` extensions; no `index.ts` barrels.
- All SillyTavern API access goes through `@/sillytavern`. Never use bare `SillyTavern`/`TavernHelper`/`EjsTemplate`/`Mvu`/`toastr` globals — they race with sibling-extension load order.
- Static imports by default; `vite.config.ts` sets `codeSplitting: false`, so dynamic imports only help for cycles or deferred evaluation.
- `dist/` is generated; don't read it.
- Single source of truth for state; don't duplicate queries, config merges, or range logic across layers. Grep siblings when fixing a bug.
- Style: oxfmt (`.oxfmtrc.json`: 4-space, width 80, double quotes, semicolons); lint with `pnpm lint` (oxlint).
- `vendor/` is read-only (AFPL/AGPL upstreams). Patch plugin code; update via `scripts/update-vendor.sh`, then `pnpm gen:types` (writes `src/types/vendor/jsr-function.d.ts`) after `JS-Slash-Runner` updates and commit the result. Check file size before grepping vendor (tokenizer models, source maps, fonts).
- `manifest.json` is the version source of truth; keep `package.json` in sync.

## Dev loop

If headless unit test is enough (e.g. the change doesn't touch frontend), don't run full in-browser visual test.

Source changes need `pnpm build` (or `pnpm dev:watch`) and `playwright-cli reload`.

Link once (ignored by SillyTavern's `.gitignore`):

```sh
ln -s ../../../../../.. vendor/SillyTavern/public/scripts/extensions/third-party/engram-ng
```

Launch vendored SillyTavern in background.

```sh
cd vendor/SillyTavern/
pnpm run start:global    # By default it listens on: 127.0.0.1:8000
```

Enable Engram in the extension manager. Drive the browser with `playwright-cli` (`playwright-cli open http://127.0.0.1:8000`).

## Verify Changes

After making changes:

1. `pnpm run lint`
2. `pnpm run test`
3. `pnpm run build`

## VCS

Use `jj` vcs exclusively. Don't commit on behalf of the user without permission.
