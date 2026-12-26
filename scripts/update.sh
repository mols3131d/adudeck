#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

if ! command -v mise >/dev/null 2>&1; then
  echo "Error: 'mise' is required to update the repository toolchain." >&2
  exit 1
fi

echo "==> [update] Updating Python within the repository-supported 3.14 series..."
mise use --pin python@3.14

echo "==> [update] Updating other repository-local tool pins with mise..."
mise upgrade --bump --no-global --exclude python

mise exec -- bash scripts/sync-python.sh update

echo "==> [update] Explicitly refreshing external Rulesync assets and local projections..."
mise run rulesync:refresh

echo "==> [update] Refreshing git hooks with lefthook..."
mise exec -- lefthook install

echo "==> Environment update successfully completed!"
