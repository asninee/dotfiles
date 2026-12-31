#!/bin/sh
# Build only in a fresh directory. Never replace an existing login or session.
set -eu
umask 077
here=$(cd "$(dirname "$0")" && pwd)
p=$here/profiles/copilot-astra
kb=${AGENT_KB_ROOT:?Set AGENT_KB_ROOT to the agent-kb checkout}
pi=${PI_PACKAGE_ROOT:?Set PI_PACKAGE_ROOT to Pi 1.10.0 package directory}
d=${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}
case "$d" in /*) ;; *) echo 'Use an absolute destination' >&2; exit 1;; esac
[ "$(node -p 'require(process.argv[1]).version' "$pi/package.json")" = 1.10.0 ] || exit 1
mkdir -p "$(dirname "$d")"
[ ! -e "$d" ] && [ ! -L "$d" ] || { echo "Refusing existing $d; build a staging profile and merge instead" >&2; exit 1; }
t=$(mktemp -d "$(dirname "$d")/.astra.XXXXXXXX")
trap 'rm -rf "$t"' EXIT
out=$t/agent
ext=$out/extensions
prune=$ext/pi-prune-1.0.0
mkdir -p "$prune" "$ext/subagent" "$ext/status"
cp -R "$p/agents" "$p/prompts" "$p/npm" "$out/"
cp "$p/settings.json" "$p/pi-prune.json" "$out/"
cp "$p/bounded-output.ts" "$ext/"
cp "$pi/examples/extensions/subagent/"*.ts "$ext/subagent/"
patch -s -d "$ext/subagent" -p1 < "$here/patches/subagent.patch"
cp "$kb/harness/AGENTS.global.md" "$out/AGENTS.md"
cp "$kb/harness/json.mjs" "$ext/json.mjs"
cp "$kb/harness/pi/status.js" "$ext/status/index.js"
cd "$t"
npm pack pi-prune@1.0.0 --ignore-scripts --silent >/dev/null
echo 'ff7fef04385c6caeebde3638e12e8b6f8b221cf4a840c3b15127d8999629f5e4  pi-prune-1.0.0.tgz' | shasum -a 256 -c -
tar -xOf pi-prune-1.0.0.tgz package/extensions/pi-prune.ts > "$prune/index.ts"
tar -xOf pi-prune-1.0.0.tgz package/LICENSE > "$prune/LICENSE"
patch -s -d "$prune" -p1 < "$here/patches/pi-prune-1.0.0-codemode.patch"
(cd "$out/npm" && npm ci --legacy-peer-deps --ignore-scripts --no-audit --no-fund)
cached=$out/npm/node_modules/pi-cached-compaction
patch -s -F 0 -d "$cached" -p1 < "$here/patches/pi-cached-compaction-0.2.0-density.patch"
echo "d3c97462f818d8856f906debb34b0cd76edd7d95a5d3234afba4f56e18045e4e  $cached/cached-request.ts" | shasum -a 256 -c -
patch -s -F 0 -d "$cached" -p1 < "$here/patches/pi-cached-compaction-0.2.0-history.patch"
echo "33bc9d45a9aebab9ba8a76bdeccdcd12b6f0164358ceb6b1bd6a111adad2e5c9  $cached/index.ts" | shasum -a 256 -c -
echo "dc6cede10d50d96badcf86d64ac939cdb5fe47df14e7c09b9c83f50a644de944  $cached/file-history.ts" | shasum -a 256 -c -
mv "$out" "$d"
