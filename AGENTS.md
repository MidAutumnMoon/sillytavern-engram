# AGENTS.md — silly-plugins

Monorepo of SillyTavern plugins (jj + pnpm). Three packages under `plugins/`,
two read-only vendored upstreams under `vendor/` (see `vendor/README.md` for
licenses, provenance pins, and the update script).

| Path | What |
|---|---|
| `plugins/engram-ng/` | **Engram** — Graph RAG memory extension (React 19 + Vite 8 + Tailwind v4). Extracts entities/events from chat, stores them in IndexedDB, summarizes arcs, and re-injects relevant memories into the prompt. The only package with a build/tests/typecheck. |
| `plugins/free-hotkey/` | Free Hotkeys — plain-ESM UI extension, no build step. |
| `plugins/token-estimate/` | Server plugin overriding tokenizer endpoints; plain ESM on the server, no build step. |

## Commands

Run from the repo root. Node >= 24 and pnpm 12 are pinned via `package.json`
(`packageManager`, `engines`) — let them enforce.

| Command | What it does |
|---|---|
| `pnpm install` | install all workspace deps (`plugins/*` only; `vendor/` is excluded) |
| `pnpm verify` | the full gate: typecheck + build + test + vendor-types drift check + format check |
| `pnpm build` / `pnpm test` / `pnpm typecheck` / `pnpm lint` | fan out to all plugins that define the script |
| `pnpm format` / `pnpm format:check` | oxfmt at the root (4-space, width 80, double quotes) |
| `pnpm --filter engram-ng gen:types` | regenerate `src/types/vendor/jsr-function.d.ts` from `vendor/JS-Slash-Runner` (commit the result — it is tracked) |

## SillyTavern dev loop

There is no bundler dev-server integration: SillyTavern loads extensions from
disk (`dist/index.js` per `manifest.json`), so the loop is *edit → build →
refresh browser* (Engram's build is ~2s). Source changes don't take effect
until `dist/` is rebuilt and the browser refreshed.

One-time setup for a local instance from the vendored checkout:

```sh
cd vendor/SillyTavern
npm ci                                  # not pnpm — it is outside the workspace and ships package-lock.json
node server.js                          # listens on 127.0.0.1:8000 by default
```

Then link the plugins in (both locations are covered by SillyTavern's own
`.gitignore`, so jj will not snapshot them):

```sh
ln -s ../../../../../../plugins/engram-ng vendor/SillyTavern/public/scripts/extensions/third-party/engram-ng
ln -s ../../../plugins/token-estimate vendor/SillyTavern/plugins/token-estimate
```

UI extensions need `dist/index.js` on disk — run `pnpm --filter engram-ng build`
after edits (or `dev:watch`). Enable the extensions in SillyTavern's extension
manager; `token-estimate` additionally needs `enableServerPlugins: true` in the
server config.

SillyTavern URL: <http://127.0.0.1:8000>. If it is not reachable, the user
forgot to launch SillyTavern — say so. After UI-affecting edits, rebuild and
refresh the browser via Playwright MCP (`browser_navigate` to the ST URL, or
`browser_evaluate` with `location.reload()`) automatically — don't wait to be
asked. Batch the build: if making multiple edits, build once after all edits
are done.

## Engram package rules

Conventions for `plugins/engram-ng/` (its `tsconfig.json`, `vite.config.ts`,
and `.oxlintrc.json` live in the package):

- Use the `@/` alias for everything under `src/`.
- Imports must be non-sloppy: include the explicit file extension (`.ts` / `.tsx`). Prefer avoiding `index.ts` barrelling.
- Dynamic imports do not reduce bundle size: `vite.config.ts` sets `build.rollupOptions.output.codeSplitting: false`, so everything is emitted as a single `index.js`. Only use dynamic imports to break circular dependencies or defer module evaluation; prefer static imports otherwise.
- All SillyTavern API access goes through the `@/sillytavern` host layer — don't call ST globals directly from modules or UI (see also the no-restricted-globals rules in `.oxlintrc.json`).
- Do not read files in `dist/` — it's generated build output. Run `pnpm --filter engram-ng build` to (re)generate it locally.
- Prefer a single source of truth for each kind of data. Don't shadow the existing source with module-local caches that drift out of sync.
- Don't duplicate logic across layers. If the same query, default-config merge, or range calculation shows up in two places, one of them is wrong eventually. When fixing a bug, grep for siblings — the same query elsewhere probably has the same bug.
- DRY targets things that must stay in sync — same data, same algorithm, same business rule. Repetition that merely shares a syntactic shape (a conditional className, a layout pattern, a common button style) is coincidence, not duplication; factoring it out invents coupling where none existed. Test: if one copy changed independently of the others and that is *not* a bug, leave it inline.
- "Consolidate when you see duplication" means merge shared *logic*, not wrap a lower-level API behind a facade. Before extracting a helper, check whether the direct call sites already serve the same callers. A helper used at 2 sites, each a one-line call, is net-negative — the import and indirection cost more than the duplication. Wrapping for tidiness alone tends to grow back the coupling that was just removed.

## Ground rules

- **`vendor/` is read-only** (AFPL/AGPL upstreams — unmodified copies only).
  Patches live in plugin code, never in vendor. Update via
  `scripts/update-vendor.sh`, which preserves dev-instance state and rewrites
  the `REVISION` pin. Take care when reading vendor or grepping for texts —
  third-party source contains very large files (tokenizer models, source
  maps, fonts); check size first and avoid grepping without guards.
- **jj on fresh clones**: run `jj config set --repo snapshot.max-new-file-size
  10485760` once — vendor contains upstream assets over jj's 1 MiB snapshot
  cap (tokenizer models etc.), and the cap only matters when vendor files
  change.
- **Version truth for plugins is each plugin's `manifest.json`** (what
  SillyTavern reads). Keep `package.json` versions in sync when bumping.
- Style: oxfmt (4-space, width 80, double quotes, trailing commas,
  semicolons); lint with oxlint. Engram-specific lint rules (no bare
  `SillyTavern`/`TavernHelper` globals — race with sibling-extension load
  order) live in `plugins/engram-ng/.oxlintrc.json`.
- Commits: conventional commits (`type(scope): summary`), land on `main` via
  `jj` (colocated git is available for pushes).

## Working notes

- `pnpm build` bundles the app (Vite strips types without checking). For real
  type-checking run `pnpm --filter engram-ng typecheck` (= `tsc --noEmit` over
  the whole program: src, test, scripts, vite.config.ts).
- The agent `grep` tool in Zed is **unreliable** currently (tracked:
  zed#59677). Few failure modes:
  - Parallel calls with overlapping regexes can swap/corrupt each other's
    results — including across different regexes, not just identical ones.
    **Run grep calls sequentially, never in parallel**, unless correctness
    doesn't matter.
  - `include_pattern` of the form `<dir>/**/*.ext` silently returns no
    matches. Use `**/*.ext` (no directory prefix) or a full literal path.
  - When a grep returns "No matches" and that's surprising, don't trust it —
    retry with a different pattern form, or cross-check with `find_path` /
    `pnpm build` before concluding the symbol is absent. Shelling out to
    `grep` or `rg` is also fine (take care when escaping).
- When unsure about a library, tool, or API, use web search or Context7 before
  guessing. Prefer Context7 for library docs — real examples and up-to-date
  signatures. React 19, Vite 8, Vitest 4, Zod 4, Dexie 4, Zustand 5 are recent
  majors with breaking changes; don't assume v2-era APIs. Don't hallucinate
  option names, function signatures, or CLI flags.
- Break large tasks into sub-tasks. Tackle them in parallel with sub-agents
  when they don't depend on each other. Give each sub-agent full context — it
  won't see the conversation history. Keep sub-tasks scoped to one concern; if
  two sub-agents might edit the same file, don't run them in parallel.

## Communication

- Be short. Say the thing, stop.
- Don't repeat what's already said or already in context.
- Don't pad with disclaimers, summaries, or "hope that helps" type closings.
- If something is wrong, say what's wrong and how to fix it. Don't hedge.

## Follow-ups (deliberately not done yet)

- Release mirrors: keep the three GitHub repos as default-branch artifact
  targets fed from here (Engram's former release-workflow is the template).
- CI once this repo gets a remote; `pnpm verify` is the gate it should run.
- Root `tsconfig.base.json` when a second TypeScript package appears.
