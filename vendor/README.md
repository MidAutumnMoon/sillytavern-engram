# vendor/

Read-only vendored upstreams shared by all plugin development in this monorepo.
**Never edit files under `vendor/`** — carry any patch outside the tree.

| Directory | Upstream | License | Purpose |
|---|---|---|---|
| `SillyTavern/` | https://github.com/SillyTavern/SillyTavern (branch `release`, v1.19.0) | AGPL-3.0 | Reference source for extension/server-plugin APIs; optional local dev instance |
| `JS-Slash-Runner/` | https://github.com/N0VI028/JS-Slash-Runner (v4.8.13) | Aladdin Free Public License v9 (NOT open source) | `@types/*.d.ts` sources bundled into `plugins/engram-ng` via its `gen:types` script; runtime sibling extension |

These are **plain copies, not git submodules** (jj does not support submodules).
Each directory carries a `REVISION` file recording the upstream commit it was
imported from. Update with:

```sh
scripts/update-vendor.sh SillyTavern          # default branch head
scripts/update-vendor.sh JS-Slash-Runner v4.8.14   # or a tag/branch
```

The script preserves local dev-instance state (config, data, installed plugins)
and rewrites the `REVISION` pin. After updating `JS-Slash-Runner`, re-run
`pnpm --filter engram-ng gen:types` and commit the regenerated types so upstream
type changes are reviewable in the diff.

Notes:

- Both trees keep their upstream `package.json`, but they are **not** pnpm
  workspace members (`pnpm-workspace.yaml` only includes `plugins/*`), so
  `pnpm install` never touches them.
- Licensing: redistributing unmodified copies with license intact is permitted
  for both. The AGPL applies to SillyTavern's own code, not to plugins merely
  developed against it. If this repo ever goes public, re-review the JS-Slash-Runner
  AFPL terms (and the generated `jsr-function.d.ts`, which derives from its
  declarations) before publishing.
- SillyTavern's own `.gitignore` applies inside its tree: running a dev server
  from `vendor/SillyTavern/` produces ignored runtime data (chats, settings,
  backups) that jj will not snapshot. Its `plugins/` dir is likewise ignored,
  which is where you symlink server plugins for dev — see the root `AGENTS.md`.
