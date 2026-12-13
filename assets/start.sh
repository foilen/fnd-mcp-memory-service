#!/usr/bin/env bash
# Launch the MCP memory server. Run via `nix run github:foilen/fnd-mcp-memory-service`
# or an installed `fnd-mcp-memory-service` (from `nix profile install`).
set -euo pipefail

# ASSETS_DIR holds the (read-only) assets - defaults to the directory
# this script lives in (a git checkout or nix store copy).
# PROJECT_DIR is the (read-write) directory holding the database and
# generated state - defaults to the current directory, so this can be run
# from any project folder without being colocated with the assets.
ASSETS_DIR="${ASSETS_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
PROJECT_DIR="${PROJECT_DIR:-$PWD}"

if [ -z "${MCP_MEMORY_SERVICE_PYTHON_ENV:-}" ]; then
  echo "\$MCP_MEMORY_SERVICE_PYTHON_ENV is not set - run this via 'nix run'" >&2
  exit 1
fi

# --- Configuration (env vars, with defaults) ---------------------------------

STATE_DIR="${STATE_DIR:-$PROJECT_DIR/_run}"

# Storage backend: sqlite_vec (SQLite + sqlite-vec, the [sqlite] extra) is the
# default and needs no credentials. Others (cloudflare, hybrid, milvus) are
# configured with their own MCP_MEMORY_* variables, passed through as-is.
MCP_MEMORY_STORAGE_BACKEND="${MCP_MEMORY_STORAGE_BACKEND:-sqlite_vec}"
MCP_MEMORY_SQLITE_PATH="${MCP_MEMORY_SQLITE_PATH:-$STATE_DIR/memory.db}"

# Where the local ONNX embedding model is downloaded/cached on first use.
HF_HOME="${HF_HOME:-$STATE_DIR/hf}"

# Transport: stdio (the default, for MCP clients) unless HTTP_PORT is set,
# in which case the REST/MCP-over-HTTP API is served on that port.
HTTP_PORT="${HTTP_PORT:-}"

echo "STATE_DIR : $STATE_DIR"
echo "MCP_MEMORY_STORAGE_BACKEND : $MCP_MEMORY_STORAGE_BACKEND"
echo "MCP_MEMORY_SQLITE_PATH : $MCP_MEMORY_SQLITE_PATH"
echo "HF_HOME : $HF_HOME"
echo "HTTP_PORT : ${HTTP_PORT:---not set, stdio transport--}"
if [ -n "${MCP_API_KEY:-}" ]; then
  echo "MCP_API_KEY : --IS SET--"
else
  echo "MCP_API_KEY : --IS NOT SET--"
fi

mkdir -p "$STATE_DIR"

export MCP_MEMORY_STORAGE_BACKEND
export MCP_MEMORY_SQLITE_PATH
export HF_HOME

# --- Launch -------------------------------------------------------------------

server_args=(server)
if [ -n "$HTTP_PORT" ]; then
  server_args+=(--http --http-port "$HTTP_PORT")
fi

echo "[start] starting memory ${server_args[*]}"
exec "$MCP_MEMORY_SERVICE_PYTHON_ENV/bin/memory" "${server_args[@]}" "$@"
