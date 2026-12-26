#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
unset VIRTUAL_ENV UV_PROJECT_ENVIRONMENT

echo "==> [test:langchain-deck] Validating locked deck environment and offline LangChain labs..."
lab_dir="playground/01-agent-loop"
state_lab_dir="playground/02-state-context"
structured_lab_dir="playground/03-structured-output"
trace_lab_dir="playground/04-observation-verification"
live_lab_dir="playground/05-live-provider"

uv run --locked \
  python -m compileall -q "playground"

echo "==> [test:langchain-deck] Executing the first LangChain agent-loop lab..."

for scenario in model-only no-tool tool error; do
  uv run --locked \
    python "$lab_dir/first_agent.py" --scenario "$scenario"
done

echo "==> [test:langchain-deck] Running state/context/middleware checks..."
uv run --locked \
  python "$state_lab_dir/state_context.py"

echo "==> [test:langchain-deck] Verifying structured-output validation and recovery..."

for rating_scenario in valid repair reject; do
  uv run --locked \
    python "$structured_lab_dir/structured_response.py" --scenario "$rating_scenario"
done

echo "==> [test:langchain-deck] Observing streaming steps and tool-error middleware..."
uv run --locked \
  python "$trace_lab_dir/trace_and_recovery.py"

echo "==> [test:langchain-deck] Running safe live-provider boundary checks..."

if live_gate_output="$(
  env -u OPENAI_API_KEY uv run --locked \
    python "$live_lab_dir/live_agent.py" --model dummy-model 2>&1
)"; then
  echo "Error: live_agent.py succeeded without --execute." >&2
  exit 1
fi
grep -Fq "No API call made." <<<"$live_gate_output"

uv run --locked --extra live \
  python -c 'from langchain_openai import ChatOpenAI; assert callable(ChatOpenAI)'

uv run --locked python -m unittest discover -s tests -v
