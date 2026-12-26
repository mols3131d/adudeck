#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 1 || ($1 != setup && $1 != update) ]]; then
  echo "Usage: scripts/sync-python.sh setup|update" >&2
  exit 2
fi

cd "$(dirname "$0")/.."
# An inherited absolute target would make every project share one environment.
unset VIRTUAL_ENV UV_PROJECT_ENVIRONMENT

for project in . tools/* decks/[!_]*; do
  if [[ "$project" != . && (! -f "$project/pyproject.toml" || ! -f "$project/uv.lock") ]]; then
    continue
  fi

  echo "==> [$1] Syncing $project with uv..."
  if [[ "$1" == update ]]; then
    uv lock --project "$project" --upgrade
    uv sync --project "$project" --locked
  else
    # Keep optional lab dependencies installed by earlier test runs.
    uv sync --project "$project" --locked --inexact
  fi
done
