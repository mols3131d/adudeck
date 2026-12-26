#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

if ! command -v mise >/dev/null 2>&1; then
  echo "Error: 'mise' must be installed before setting up this repository." >&2
  exit 1
fi

echo "==> [setup] Installing repository toolchain with mise..."
mise install

mise exec -- bash scripts/sync-python.sh setup

echo "==> [setup] Configuring git commit template..."
if ! git config --get commit.template >/dev/null; then
  git config --local commit.template .gitmessage
fi

echo "==> [setup] Installing git hooks with lefthook..."
mise exec -- lefthook install

echo "==> [setup] Restoring Rulesync dependencies and generating excluded local agent assets..."
mise run rulesync:generate

echo "==> Environment setup successfully completed!"
