#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
unset VIRTUAL_ENV UV_PROJECT_ENVIRONMENT

echo "==> [test:opentelemetry-deck] Validating locked core textbook evidence..."
uv run --locked \
  python -m unittest discover -s tests -p 'test_first_trace.py' -v
uv run --locked \
  python -m unittest discover -s tests -p 'test_textbook_examples.py' -v
