#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
unset VIRTUAL_ENV UV_PROJECT_ENVIRONMENT

echo "==> [test:langfuse-deck] Checking locked deck environment and textbook contracts..."

uv run --locked \
  python -m compileall -q "textbook"

echo "==> [test:langfuse-deck] Checking installed Langfuse/OpenAI public API surface..."
uv run --locked python - <<'PY'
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

uv run --locked python -m unittest discover -s tests -v
