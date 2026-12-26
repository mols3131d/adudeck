#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

if command -v mise >/dev/null 2>&1; then
  mise_env="$(mise env -s bash)"
  eval "$mise_env"
fi

usage() {
  echo "Usage: scripts/format.sh [--check]" >&2
}

CHECK_MODE=false
case "$#" in
  0)
    ;;
  1)
    if [[ "$1" != "--check" ]]; then
      usage
      exit 2
    fi
    CHECK_MODE=true
    ;;
  *)
    usage
    exit 2
    ;;
esac

if [[ "$CHECK_MODE" == true ]]; then
  echo "==> [format:check] Checking Bash formatting..."
  shfmt -d scripts/*.sh

  echo "==> [format:check] Checking Markdown, JSON and JSONC formatting and lint..."
  biome check .

  echo "==> [format:check] Checking TOML formatting and lint..."
  tombi format --check .
  tombi lint --error-on-warnings .

  echo "==> All format checks passed."
else
  echo "==> [format] Formatting Bash..."
  shfmt -w scripts/*.sh

  echo "==> [format] Formatting and checking Markdown, JSON and JSONC..."
  biome format --write .
  biome check .

  echo "==> [format] Formatting and linting TOML..."
  tombi format .
  tombi lint --error-on-warnings .

  echo "==> Formatting complete."
fi
