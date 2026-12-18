#!/usr/bin/env bash
# Refresh a vendored upstream in vendor/<name> as a plain (non-git) copy.
#
# Usage: scripts/update-vendor.sh <SillyTavern|JS-Slash-Runner> [ref]
#   ref: a branch or tag on the upstream (default: the default branch head)
#
# jj has no submodule support, so vendoring is done with plain copies; the
# REVISION file written at the end is the provenance record (the submodule
# replacement). Local dev-instance state under SillyTavern (config, data,
# plugins, backups) is preserved across the refresh.
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"

name="${1:?usage: update-vendor.sh <SillyTavern|JS-Slash-Runner> [ref]}"
ref="${2:-}"

case "$name" in
SillyTavern) url="https://github.com/SillyTavern/SillyTavern.git" ;;
JS-Slash-Runner) url="https://github.com/N0VI028/JS-Slash-Runner.git" ;;
*) echo "unknown vendor: $name (expected SillyTavern or JS-Slash-Runner)" >&2; exit 2 ;;
esac

dest="$repo_root/vendor/$name"
[ -d "$dest" ] || { echo "no such vendor dir: $dest" >&2; exit 2; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

if [ -n "$ref" ]; then
    git clone --depth 1 --branch "$ref" "$url" "$tmp/src"
else
    git clone --depth 1 "$url" "$tmp/src"
fi
rev="$(git -C "$tmp/src" rev-parse HEAD)"

# Preserve local runtime state so an existing dev instance survives the bump.
# The keep-dir is a sibling of $dest (NOT under $tmp): if anything fails
# mid-run, the state must survive the EXIT trap's rm -rf "$tmp".
preserve=()
if [ "$name" = SillyTavern ]; then
    # Runtime paths from SillyTavern's own .gitignore (config, user data,
    # vector db, caches, installed extensions/plugins) — not upstream files.
    for p in config.yaml config.conf config.conf.bak secrets.json whitelist.txt \
        data plugins backups vectors cache thumbnails uploads certs; do
        [ -e "$dest/$p" ] && preserve+=("$p")
    done
fi
keep="$repo_root/vendor/.preserve-$name"
if [ "${#preserve[@]}" -gt 0 ]; then
    if [ -e "$keep" ]; then
        echo "stale preserve dir $keep already exists — previous run failed? inspect and move it aside manually" >&2
        exit 2
    fi
    mkdir -p "$keep"
    for p in "${preserve[@]}"; do
        mv "$dest/$p" "$keep/$p"
    done
fi

rm -rf "$dest"
mkdir -p "$dest"
(cd "$tmp/src" && tar --exclude=./.git -cf - .) | (cd "$dest" && tar -xf -)

if [ -e "$keep" ]; then
    for p in "${preserve[@]}"; do
        mv "$keep/$p" "$dest/$p"
    done
    rmdir "$keep"
fi

printf '%s\n# Upstream: %s\n# Updated %s from ref: %s\n' \
    "$rev" "$url" "$(date -I)" "${ref:-default branch}" > "$dest/REVISION"

echo "vendor/$name -> $rev"
[ "$name" = JS-Slash-Runner ] && echo "remember: pnpm --filter engram-ng gen:types"
