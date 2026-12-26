#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
unset VIRTUAL_ENV UV_PROJECT_ENVIRONMENT

uv run --locked python tests/test_external_runtime.py
