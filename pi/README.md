# Pi profiles

Run from the dotfiles root. `--pi-profile` touches Pi only. Both selectors require a **new** destination. Without `PI_CODING_AGENT_DIR` this means `~/.pi/agent`. Plain `./link.sh` still links the original OpenCode Go files on first setup; it leaves existing Pi settings alone. Run the Astra selector first on a new machine.

## Copilot Astra

Use Pi 1.10.0, Node 24, npm, patch, tar and shasum. Set the two source roots to absolute paths. Use a reviewed agent-kb checkout (tested with `8c16744`); its rules and footer are copied, not linked. For npm installs the Pi package root is typically `$(npm root -g)/@earendil-works/pi-coding-agent`; for Homebrew:

```sh
export PI_PACKAGE_ROOT="$(brew --prefix pi-coding-agent)/libexec/lib/node_modules/@earendil-works/pi-coding-agent"
export AGENT_KB_ROOT="$HOME/dev/agent-kb"
PI_CODING_AGENT_DIR="$HOME/.pi/astra-stage" ./link.sh --pi-profile copilot-astra
PI_CODING_AGENT_DIR="$HOME/.pi/astra-stage" pi --no-session
```

For a fresh default, unset `PI_CODING_AGENT_DIR` and run the selector without the staging override. Log in separately. For an existing default, stage first, back up files outside extension discovery, then merge settings and review local rules. Never overwrite `auth.json`, trust or sessions. Keep one footer, one cap, one pruner and one compaction handler; remove forced handoff from auto-discovery. Don't layer the generic agent-kb installer on top. To undo, close Pi, move added files out of the profile and restore the backed-up files.

The installer pins cached compaction via the lockfile and verifies the npm prune archive before patching pi-prune to preserve retained codemode arguments and replace stale codemode results with placeholders. Do not install npm:pi-prune alongside it. The small subagent patch matches the trial's stream parser. The density patch to pi-cached-compaction@0.2.0 asks the model to consolidate outcomes while preserving decisions, authority and budgets. The history patch shows paths from the compaction input and preserves cumulative file metadata. Use `file_history` with a literal `query` and optional `offset` to search earlier recorded paths on this branch (20 rows / 4096 bytes per page). Records are not proof of current file state or exhaustive shell activity. Without the tool active, cached compaction retains full lists. A standalone npm reinstall removes both cached-compaction patches; rebuild a staging profile to restore them. Review all four patches and expected digests before upgrading. Check `/prune-config`, `/cached-compaction` and normal tools. Verify a real request after pruning, and check authority, cache hits and fallback cost at the next natural reset. The 930000 reserve gives a 120000 input threshold on a 1050000-token catalogue entry. Extensions and pruning are profile-wide, **not** scoped by the model override.

## OpenCode Go

`PI_CODING_AGENT_DIR="$HOME/.pi/go" ./link.sh --pi-profile opencode-go` links the original `pi/settings.json` and `pi/pi-prune.json` unchanged. They assume the original console and agent-kb paths. This is not the validated Copilot stack: stock pi-prune 1.0.0 can invalidate codemode history. Avoid using those two together without the fix. Pi can rewrite linked files; inspect diffs before committing.
