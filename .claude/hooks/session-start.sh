#!/usr/bin/env bash
# SessionStart hook: build the flake's shell, which links the check tools at
# .cache/tools, and put them on PATH for the session's Bash commands. Runs in
# local and cloud sessions. Always exits 0 so a network hiccup never blocks the
# session. Stdout is added to Claude's context, so it says plainly whether the
# tools are ready.
set -uo pipefail
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0

if ! command -v nix >/dev/null; then
	echo "WARNING: Nix isn't installed, so scripts/check.sh will report missing tools."
	exit 0
fi
if ! out="$(nix --extra-experimental-features "nix-command flakes" develop -c true 2>&1)"; then
	echo "WARNING: nix develop failed, so scripts/check.sh will report missing tools."
	echo "Last output:"
	printf '%s\n' "$out" | tail -n 15
	exit 0
fi
if [ -n "${CLAUDE_ENV_FILE:-}" ]; then
	printf "export PATH=%q:\"\$PATH\"\n" "$PWD/.cache/tools/bin" >>"$CLAUDE_ENV_FILE"
	echo "The check tools are on PATH. Run scripts/check.sh before calling work done."
else
	echo "The check tools are built. Run nix develop -c scripts/check.sh before calling work done."
fi
exit 0
