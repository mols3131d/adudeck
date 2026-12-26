#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
unset VIRTUAL_ENV UV_PROJECT_ENVIRONMENT

echo "==> [test:openai-sdk-deck] Checking locked deck environment and local retry lab..."

uv run --locked python -m compileall -q \
  "textbook" \
  "scripts"

uv run --locked python - <<'PY'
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
  uv run --locked \
    python "textbook/03-failure-boundaries/failure_boundaries.py"
)"
printf '%s\n' "$retry_output"

grep -Fq "exception: RateLimitError" <<<"$retry_output"
grep -Fq "status: 429" <<<"$retry_output"
grep -Fq "request id: req_adudeck_3" <<<"$retry_output"
grep -Fq "HTTP attempts: 3" <<<"$retry_output"
