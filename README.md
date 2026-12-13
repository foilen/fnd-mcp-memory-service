# Description

Bundles the [mcp-memory-service](https://github.com/doobidoo/mcp-memory-service) (persistent memory for AI agents: MCP + REST API + knowledge graph) with its SQLite backend - the equivalent of `pip install "mcp-memory-service[sqlite]"`, provided as a Nix flake.

The Python package is fetched as a wheel from PyPI and all its dependencies come from nixpkgs, so `nix run` provides everything - nothing else needs to be installed, and no local checkout is needed. The `memory server` runs with the `sqlite_vec` storage backend by default, storing its database in the state dir.

# Quick start

This project uses [Nix flakes](https://nixos.wiki/wiki/Flakes), so all the tools are provided by `nix run`.

Run the MCP server over stdio (e.g. to wire it into an MCP client):

```
nix run github:foilen/fnd-mcp-memory-service
```

Or run the REST/MCP-over-HTTP API on a port:

```
HTTP_PORT=8000 nix run github:foilen/fnd-mcp-memory-service
```

Then, in another terminal:

```
curl http://127.0.0.1:8000/api/health
```

should print `{"status":"healthy"}`. The interactive API docs are at `http://127.0.0.1:8000/docs`.

To install it once and run it as a regular command (e.g. on a server), use `nix profile install` instead - this puts `fnd-mcp-memory-service` on your `PATH` via the Nix store:

```
nix profile install github:foilen/fnd-mcp-memory-service

HTTP_PORT=8000 fnd-mcp-memory-service
```

# Build and test

Run from a checkout with `nix run .`:

```
HTTP_PORT=8000 nix run .
```

or run the smoke test, which starts the server on port 18000 and curls it:

```
./test.sh
```

# Available environment config and their defaults

- STATE_DIR=./_run
    - Where the SQLite database and generated state (including the downloaded embedding model cache) are written. Must be writable.
- MCP_MEMORY_STORAGE_BACKEND=sqlite_vec
    - `sqlite_vec` is the default (local SQLite + sqlite-vec). Other backends (cloudflare, hybrid, milvus) are configured with their own `MCP_MEMORY_*` variables, which are passed through unchanged.
- MCP_MEMORY_SQLITE_PATH=$STATE_DIR/memory.db
    - Path of the SQLite database file.
- HF_HOME=$STATE_DIR/hf
    - Where the local ONNX embedding model is downloaded on first use.
- HTTP_PORT
    - No default. If set, the server runs with `--http --http-port $HTTP_PORT` (REST API + dashboard). If unset, the server runs over stdio (for MCP clients).
- MCP_API_KEY, MCP_ALLOW_ANONYMOUS_ACCESS, MCP_HTTP_PORT, and any other `MCP_*` / `MCP_MEMORY_*` variables
    - Passed through to the service unchanged. See the [configuration guide](https://github.com/doobidoo/mcp-memory-service/blob/main/docs/mastery/configuration-guide.md).

Extra arguments are forwarded to `memory server`, e.g. `nix run . -- --help`.

# Release

```
./step-git-tag.sh 13.3.0-1
git push --tags
```
