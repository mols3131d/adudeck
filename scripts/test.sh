#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

usage() {
  echo "Usage: scripts/test.sh [all|smoke|dataset-generator|openai-sdk-deck|langchain-deck|langfuse-deck|opentelemetry-deck|opentelemetry-acceptance|scripts ...]" >&2
  echo "       scripts/test.sh --ci-scope [<base-ref>|--stdin]" >&2
}

resolve_ci_scope_from_stream() {
  local source_label="$1"
  local broaden=false
  local otel_acceptance=false
  local add_dataset=false
  local add_langchain=false
  local add_openai=false
  local add_langfuse=false
  local add_otel=false
  local reason=""
  local file_count=0
  local file
  local deck_dir

  while IFS= read -r file || [[ -n "$file" ]]; do
    [[ -z "$file" ]] && continue
    file_count=$((file_count + 1))
    case "$file" in
      mise.toml | pyproject.toml | uv.lock | scripts/* | .github/workflows/*)
        broaden=true
        otel_acceptance=true
        reason="shared infrastructure changed (${file})"
        break
        ;;
      tools/dataset_generator/*)
        add_dataset=true
        ;;
      decks/ai-langchain/* | decks/_backlog/ai-langchain/*)
        add_langchain=true
        ;;
      decks/ai-openai_sdk/* | decks/_backlog/ai-openai_sdk/*)
        add_openai=true
        ;;
      decks/llmops-langfuse/* | decks/_backlog/llmops-langfuse/*)
        add_langfuse=true
        ;;
      decks/systems-opentelemetry/* | decks/_backlog/systems-opentelemetry/*)
        add_otel=true
        otel_acceptance=true
        ;;
      README.md | AGENTS.md | .editorconfig | .gitattributes | .gitignore | .gitmessage | biome.json | lefthook.yml)
        ;;
      rulesync.jsonc | rulesync.lock | docs/* | .vscode/* | .rulesync/* | .agents/* | .codex/* | .gemini/* | .opencode/*)
        ;;
      .github/copilot-instructions.md | .github/pull_request_template.md | .github/ISSUE_TEMPLATE/* | .github/instructions/* | .github/skills/*)
        ;;
      decks/README.md | decks/AGENTS.md | decks/_archive/* | decks/_backlog/* | decks/computer-science/* | decks/data_engineering-apache_airflow/*)
        ;;
      decks/*/*)
        deck_dir="${file#decks/}"
        deck_dir="decks/${deck_dir%%/*}"
        if [[ ! -f "${deck_dir}/pyproject.toml" && ! -d "${deck_dir}/tests" && "$file" == *.md ]]; then
          :
        else
          broaden=true
          otel_acceptance=true
          reason="unclassified deck path (${file})"
          break
        fi
        ;;
      *)
        broaden=true
        otel_acceptance=true
        reason="unclassified path (${file})"
        break
        ;;
    esac
  done

  if [[ "$broaden" == true ]]; then
    printf 'test_targets=all\notel_acceptance=true\nscope_reason=%s\n' "$reason"
    return 0
  fi

  local targets=(smoke)
  [[ "$add_dataset" == true ]] && targets+=(dataset-generator)
  [[ "$add_langchain" == true ]] && targets+=(langchain-deck)
  [[ "$add_openai" == true ]] && targets+=(openai-sdk-deck)
  [[ "$add_langfuse" == true ]] && targets+=(langfuse-deck)
  [[ "$add_otel" == true ]] && targets+=(opentelemetry-deck)
  targets+=(scripts)

  if [[ "$file_count" -eq 0 ]]; then
    reason="no changed files (${source_label})"
  else
    reason="routed from ${file_count} changed file(s) (${source_label})"
  fi

  printf 'test_targets=%s\notel_acceptance=%s\nscope_reason=%s\n' "${targets[*]}" "$otel_acceptance" "$reason"
}

if [[ "${1:-}" == "--ci-scope" ]]; then
  if [[ "$#" -ne 2 ]]; then
    usage
    exit 2
  fi
  if [[ "$2" == "--stdin" ]]; then
    resolve_ci_scope_from_stream "stdin"
    exit 0
  fi
  base_ref="$2"
  merge_base="$(git merge-base "$base_ref" HEAD 2>/dev/null || true)"
  if [[ -z "$merge_base" ]]; then
    printf 'test_targets=all\notel_acceptance=true\nscope_reason=merge-base with %s unavailable (fail-safe full scope)\n' "$base_ref"
    exit 0
  fi
  # Keep both sides of moves. A failed diff must never look like an empty change.
  if ! changed="$(
    git -c core.quotePath=false diff --no-renames --name-only "$merge_base" HEAD -- &&
      git -c core.quotePath=false diff --no-renames --name-only HEAD -- &&
      git -c core.quotePath=false ls-files --others --exclude-standard
  )"; then
    printf 'test_targets=all\notel_acceptance=true\nscope_reason=change detection failed (fail-safe full scope)\n'
    exit 0
  fi
  resolve_ci_scope_from_stream "diff against ${base_ref}" <<<"$changed"
  exit 0
fi

if command -v mise >/dev/null 2>&1; then
  mise_env="$(mise env -s bash)"
  eval "$mise_env"
fi

# uv must select the environment belonging to each project.
unset UV_PROJECT_ENVIRONMENT

if [[ "$#" -eq 0 ]]; then
  if [[ -n "${CI_TEST_TARGETS:-}" ]]; then
    read -r -a REQUESTED_TARGETS <<<"$CI_TEST_TARGETS"
  else
    REQUESTED_TARGETS=(all)
  fi
else
  REQUESTED_TARGETS=("$@")
fi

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

deck_project_dir() {
  local dir="decks/$1"
  [[ -f "$dir/pyproject.toml" ]] || dir="decks/_backlog/$1"
  if [[ ! -f "$dir/pyproject.toml" || ! -f "$dir/uv.lock" ]]; then
    echo "Missing locked deck project: $dir" >&2
    return 1
  fi
  printf '%s\n' "$dir"
}

run_openai_sdk_deck() {
  echo "==> [test:openai-sdk-deck] Checking locked deck environment and local retry lab..."
  local project_dir
  project_dir="$(deck_project_dir ai-openai_sdk)"
  local retry_output

  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked python -m compileall -q \
    "$project_dir/textbook" \
    "$project_dir/scripts"

  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked python - <<'PY'
from openai import OpenAI

client = OpenAI(api_key="local-test-key")
assert callable(client.responses.create)
assert callable(client.responses.parse)
assert callable(client.conversations.create)
assert callable(client.conversations.delete)
assert callable(client.conversations.items.list)
assert callable(client.conversations.items.delete)
PY

  retry_output="$(
    env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
      python "$project_dir/textbook/03-failure-boundaries/failure_boundaries.py"
  )"
  printf '%s\n' "$retry_output"

  grep -Fq "exception: RateLimitError" <<<"$retry_output"
  grep -Fq "status: 429" <<<"$retry_output"
  grep -Fq "request id: req_adudeck_3" <<<"$retry_output"
  grep -Fq "HTTP attempts: 3" <<<"$retry_output"

  echo "==> [test:openai-sdk-deck] Locked deck validation passed."
}

run_langchain_deck() {
  echo "==> [test:langchain-deck] Validating locked deck environment and offline LangChain labs..."
  local project_dir
  project_dir="$(deck_project_dir ai-langchain)"
  local lab_dir="${project_dir}/playground/01-agent-loop"
  local state_lab_dir="${project_dir}/playground/02-state-context"
  local structured_lab_dir="${project_dir}/playground/03-structured-output"
  local trace_lab_dir="${project_dir}/playground/04-observation-verification"
  local live_lab_dir="${project_dir}/playground/05-live-provider"

  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python -m compileall -q "$project_dir/playground"

  echo "==> [test:langchain-deck] Executing the first LangChain agent-loop lab..."
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$lab_dir/test_first_agent.py"
  local scenario
  for scenario in model-only no-tool tool error; do
    env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
      python "$lab_dir/first_agent.py" --scenario "$scenario"
  done

  echo "==> [test:langchain-deck] Running state/context/middleware checks..."
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$state_lab_dir/test_state_context.py"
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$state_lab_dir/state_context.py"

  echo "==> [test:langchain-deck] Verifying structured-output validation and recovery..."
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$structured_lab_dir/test_structured_response.py"
  local rating_scenario
  for rating_scenario in valid repair reject; do
    env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
      python "$structured_lab_dir/structured_response.py" --scenario "$rating_scenario"
  done

  echo "==> [test:langchain-deck] Observing streaming steps and tool-error middleware..."
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$trace_lab_dir/test_trace_and_recovery.py"
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$trace_lab_dir/trace_and_recovery.py"

  echo "==> [test:langchain-deck] Running safe live-provider boundary checks..."
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$live_lab_dir/test_live_agent.py"
  local live_gate_output
  if live_gate_output="$(
    env -u VIRTUAL_ENV -u OPENAI_API_KEY uv run --project "$project_dir" --locked \
      python "$live_lab_dir/live_agent.py" --model dummy-model 2>&1
  )"; then
    echo "Error: live_agent.py succeeded without --execute." >&2
    exit 1
  fi
  grep -Fq "No API call made." <<<"$live_gate_output"

  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked --extra live \
    python -c 'from langchain_openai import ChatOpenAI; assert callable(ChatOpenAI)'
  echo "==> [test:langchain-deck] All offline LangChain learning slices and live safety checks validated."
}

run_langfuse_deck() {
  echo "==> [test:langfuse-deck] Checking locked deck environment and textbook contracts..."
  local project_dir
  project_dir="$(deck_project_dir llmops-langfuse)"

  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python -m compileall -q "$project_dir/textbook"

  echo "==> [test:langfuse-deck] Checking installed Langfuse/OpenAI public API surface..."
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked python - <<'PY'
import inspect

from langfuse import (
    Evaluation,
    Langfuse,
    LangfuseSpan,
    get_client,
    propagate_attributes,
)
from langfuse.api import NotFoundError
from langfuse.openai import OpenAI as LangfuseOpenAI

assert callable(get_client)
assert callable(propagate_attributes)
assert callable(Evaluation)
assert issubclass(NotFoundError, Exception)

for method_name in (
    "start_as_current_observation",
    "create_dataset_item",
    "get_dataset",
    "run_experiment",
    "get_prompt",
    "create_prompt",
    "flush",
):
    assert callable(getattr(Langfuse, method_name))

assert callable(LangfuseSpan.score)
assert callable(LangfuseSpan.score_trace)

get_dataset_params = inspect.signature(Langfuse.get_dataset).parameters
assert "version" in get_dataset_params

create_dataset_item_params = inspect.signature(Langfuse.create_dataset_item).parameters
assert "id" in create_dataset_item_params

get_prompt_params = inspect.signature(Langfuse.get_prompt).parameters
assert "version" in get_prompt_params
assert "label" in get_prompt_params
assert "cache_ttl_seconds" in get_prompt_params

create_prompt_params = inspect.signature(Langfuse.create_prompt).parameters
for parameter in ("name", "prompt", "labels", "type"):
    assert parameter in create_prompt_params

client = LangfuseOpenAI(api_key="local-test-key")
assert callable(client.responses.create)
PY

  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$project_dir/textbook/01-first-trace/test_first_trace.py"
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$project_dir/textbook/02-trace-design/test_trace_design.py"
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$project_dir/textbook/03-openai-integration/test_openai_integration.py"
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$project_dir/textbook/04-scores/test_score_evidence.py"
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$project_dir/textbook/05-datasets/test_dataset_case.py"
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$project_dir/textbook/06-experiments/test_experiment_compare.py"
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$project_dir/textbook/07-prompt-management/test_prompt_versioning.py"
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$project_dir/textbook/08-evaluation-loop/test_release_gate.py"

  echo "==> [test:langfuse-deck] Locked SDK and textbook contract validation passed."
}

run_opentelemetry_deck() {
  local project_dir
  project_dir="$(deck_project_dir systems-opentelemetry)"
  echo "==> [test:opentelemetry-deck] Validating locked core textbook evidence..."
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python -m unittest discover -s "$project_dir/tests" -p 'test_first_trace.py' -v
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python -m unittest discover -s "$project_dir/tests" -p 'test_textbook_examples.py' -v
}

run_opentelemetry_acceptance() {
  local project_dir
  project_dir="$(deck_project_dir systems-opentelemetry)"
  echo "==> [test:opentelemetry-acceptance] Running Flask zero-code and OTLP/Collector end-to-end acceptance..."
  env -u VIRTUAL_ENV uv run --project "$project_dir" --locked \
    python "$project_dir/tests/test_external_runtime.py"
  echo "==> [test:opentelemetry-acceptance] External runtime acceptance passed."
}

run_scripts() {
  echo "==> [test:scripts] Checking Bash scripts, GitHub Actions and CI scope routing..."
  local script
  for script in scripts/*.sh; do
    bash -n "$script"
  done
  shellcheck scripts/*.sh
  actionlint
  # Rulesync projections must never be tracked after the migration.
  local tracked_projections
  tracked_projections="$(git ls-files -- \
    CHATBOT.md .agents/route .github/copilot-instructions.md \
    .github/instructions decks/AGENTS.md decks/_archive/AGENTS.md decks/_backlog/AGENTS.md)"
  if [[ -n "$tracked_projections" ]]; then
    printf 'Unexpected tracked agent projections:\n%s\n' "$tracked_projections" >&2
    return 1
  fi

  local scope_out
  scope_out="$(printf '' | bash scripts/test.sh --ci-scope --stdin)"
  grep -Fxq "test_targets=smoke scripts" <<<"$scope_out"
  grep -Fxq "otel_acceptance=false" <<<"$scope_out"

  scope_out="$(printf 'docs/automation.md\n.rulesync/rules/overview.md\nrulesync.lock\ndecks/_backlog/computer-science/README.md\n' | bash scripts/test.sh --ci-scope --stdin)"
  grep -Fxq "test_targets=smoke scripts" <<<"$scope_out"
  grep -Fxq "otel_acceptance=false" <<<"$scope_out"

  scope_out="$(printf '.github/ISSUE_TEMPLATE/01-learning.yml\n.github/pull_request_template.md\n' | bash scripts/test.sh --ci-scope --stdin)"
  grep -Fxq "test_targets=smoke scripts" <<<"$scope_out"
  grep -Fxq "otel_acceptance=false" <<<"$scope_out"

  scope_out="$(printf 'decks/ai-langchain/playground/01-agent-loop/first_agent.py\n' | bash scripts/test.sh --ci-scope --stdin)"
  grep -Fxq "test_targets=smoke langchain-deck scripts" <<<"$scope_out"
  grep -Fxq "otel_acceptance=false" <<<"$scope_out"

  scope_out="$(printf 'decks/_backlog/llmops-langfuse/README.md\ntools/dataset_generator/README.md\n' | bash scripts/test.sh --ci-scope --stdin)"
  grep -Fxq "test_targets=smoke dataset-generator langfuse-deck scripts" <<<"$scope_out"
  grep -Fxq "otel_acceptance=false" <<<"$scope_out"

  scope_out="$(printf 'decks/_backlog/systems-opentelemetry/tests/test_first_trace.py\n' | bash scripts/test.sh --ci-scope --stdin)"
  grep -Fxq "test_targets=smoke opentelemetry-deck scripts" <<<"$scope_out"
  grep -Fxq "otel_acceptance=true" <<<"$scope_out"

  # Even an unterminated final path can broaden the scope.
  scope_out="$(printf 'docs/README.md\nmise.toml' | bash scripts/test.sh --ci-scope --stdin)"
  grep -Fxq "test_targets=all" <<<"$scope_out"
  grep -Fxq "otel_acceptance=true" <<<"$scope_out"

  # A valid merge base followed by a failed diff must not select only smoke tests.
  scope_out="$(
    # shellcheck disable=SC2329 # The child Bash process calls this exported function.
    git() {
      [[ "$1" == merge-base ]] || return 1
      echo HEAD
    }
    export -f git
    bash scripts/test.sh --ci-scope HEAD
  )"
  grep -Fxq "test_targets=all" <<<"$scope_out"
  grep -Fxq "otel_acceptance=true" <<<"$scope_out"
  grep -Fq "scope_reason=change detection failed" <<<"$scope_out"

  scope_out="$(printf 'decks/unclassified-new-deck/lab.py\n' | bash scripts/test.sh --ci-scope --stdin)"
  grep -Fxq "test_targets=all" <<<"$scope_out"
  grep -Fxq "otel_acceptance=true" <<<"$scope_out"

  scope_out="$(printf 'unclassified-root-file.txt\n' | bash scripts/test.sh --ci-scope --stdin)"
  grep -Fxq "test_targets=all" <<<"$scope_out"
  grep -Fxq "otel_acceptance=true" <<<"$scope_out"

  scope_out="$(
    git -c core.quotePath=false ls-files |
      grep -Ev '^(mise\.toml|pyproject\.toml|uv\.lock|scripts/|\.github/workflows/)' |
      bash scripts/test.sh --ci-scope --stdin
  )"
  grep -Fxq "test_targets=smoke dataset-generator langchain-deck openai-sdk-deck langfuse-deck opentelemetry-deck scripts" <<<"$scope_out"
  grep -Fxq "otel_acceptance=true" <<<"$scope_out"
  grep -Fq "scope_reason=routed from " <<<"$scope_out"

  echo "==> [test:scripts] Shell script syntax and CI scope routing passed."
}

run_smoke_flag=false
run_dataset_flag=false
run_langchain_flag=false
run_openai_flag=false
run_langfuse_flag=false
run_otel_flag=false
run_otel_acceptance_flag=false
run_scripts_flag=false
run_all_flag=false

for target in "${REQUESTED_TARGETS[@]}"; do
  case "$target" in
    smoke)
      run_smoke_flag=true
      ;;
    dataset-generator)
      run_dataset_flag=true
      ;;
    langchain-deck)
      run_langchain_flag=true
      ;;
    openai-sdk-deck)
      run_openai_flag=true
      ;;
    langfuse-deck)
      run_langfuse_flag=true
      ;;
    opentelemetry-deck)
      run_otel_flag=true
      ;;
    opentelemetry-acceptance)
      run_otel_acceptance_flag=true
      ;;
    scripts)
      run_scripts_flag=true
      ;;
    all)
      run_all_flag=true
      run_smoke_flag=true
      run_dataset_flag=true
      run_langchain_flag=true
      run_openai_flag=true
      run_langfuse_flag=true
      run_otel_flag=true
      run_scripts_flag=true
      ;;
    *)
      echo "Error: Unknown test target '$target'. Allowed: all, smoke, dataset-generator, langchain-deck, openai-sdk-deck, langfuse-deck, opentelemetry-deck, opentelemetry-acceptance, scripts" >&2
      exit 1
      ;;
  esac
done

[[ "$run_smoke_flag" == true ]] && run_smoke
[[ "$run_dataset_flag" == true ]] && run_dataset_generator
[[ "$run_langchain_flag" == true ]] && run_langchain_deck
[[ "$run_openai_flag" == true ]] && run_openai_sdk_deck
[[ "$run_langfuse_flag" == true ]] && run_langfuse_deck
[[ "$run_otel_flag" == true ]] && run_opentelemetry_deck
[[ "$run_otel_acceptance_flag" == true ]] && run_opentelemetry_acceptance
[[ "$run_scripts_flag" == true ]] && run_scripts

if [[ "$run_all_flag" == true ]]; then
  echo "==> All test suites passed."
fi
