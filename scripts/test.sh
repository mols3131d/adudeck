#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

if command -v mise >/dev/null 2>&1; then
  mise_env="$(mise env -s bash)"
  eval "$mise_env"
fi

# uv must select the environment belonging to each project.
unset UV_PROJECT_ENVIRONMENT

run_smoke() {
  echo "==> [test:smoke] Running minimal local runtime smoke test..."
  uv run --locked python -c 'import sys; assert sys.version_info[:2] == (3, 14), f"Expected Python 3.14, got {sys.version}"'
  echo "==> [test:smoke] Smoke test passed."
}

run_dataset_generator() {
  echo "==> [test:dataset-generator] Running dataset generator unit tests..."
  env -u VIRTUAL_ENV uv run --project tools/dataset_generator --locked python -m unittest discover -s tools/dataset_generator/tests -v

  echo "==> [test:dataset-generator] Running CLI smoke test..."
  local tmp_dir
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf "${tmp_dir:-}"' RETURN
  env -u VIRTUAL_ENV uv run --project tools/dataset_generator --locked adudeck-data generate ecommerce --output "$tmp_dir" --users 2 --products 2 --orders 2 --seed 1
  echo "==> [test:dataset-generator] Dataset generator tests passed."
}

run_scripts() {
  echo "==> [test:scripts] Checking Bash scripts and tracked agent projections..."
  local script
  for script in scripts/*.sh; do
    bash -n "$script"
  done
  shellcheck scripts/*.sh
  # Rulesync projections must never be tracked after the migration.
  local tracked_projections
  tracked_projections="$(git ls-files -- \
    CHATBOT.md .agents/route .github/copilot-instructions.md \
    .github/instructions decks/AGENTS.md decks/_archive/AGENTS.md decks/_backlog/AGENTS.md)"
  if [[ -n "$tracked_projections" ]]; then
    printf 'Unexpected tracked agent projections:\n%s\n' "$tracked_projections" >&2
    return 1
  fi
}

if (($# == 0)); then
  set -- smoke dataset-generator scripts
elif [[ $1 == all && $# == 1 ]]; then
  set -- smoke dataset-generator scripts langchain-deck openai-sdk-deck langfuse-deck opentelemetry-deck
fi

for target in "$@"; do
  case "$target" in
    smoke) run_smoke ;;
    dataset-generator) run_dataset_generator ;;
    scripts) run_scripts ;;
    langchain-deck) bash decks/ai-langchain/tests/run.sh ;;
    openai-sdk-deck) bash decks/ai-openai_sdk/tests/run.sh ;;
    langfuse-deck) bash decks/llmops-langfuse/tests/run.sh ;;
    opentelemetry-deck) bash decks/systems-opentelemetry/tests/run.sh ;;
    opentelemetry-acceptance) bash decks/systems-opentelemetry/tests/acceptance.sh ;;
    *)
      echo "Unknown test target: $target" >&2
      exit 2
      ;;
  esac
done
