{
  description = "MCP Memory Service (mcp-memory-service) with the SQLite backend";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachSystem [ "x86_64-linux" ] (
      system:
      let
        pkgs = import nixpkgs { inherit system; };

        # Python with mcp-memory-service (not in nixpkgs) and its `mcp<2` pin,
        # both fetched as wheels from PyPI; every other dependency comes from
        # nixpkgs. Equivalent of `pip install "mcp-memory-service[sqlite]"`.
        python = pkgs.python313.override {
          packageOverrides = final: prev: {
            # nixpkgs ships mcp 2.x, but mcp-memory-service requires mcp>=1.19,<2.
            mcp = prev.buildPythonPackage rec {
              pname = "mcp";
              version = "1.30.0";
              format = "wheel";
              src = pkgs.fetchurl {
                url = "https://files.pythonhosted.org/packages/f5/f4/e58bc33317c92a0203664daaf00bf6f41166cc0149e5d6870a03f7cd004a/mcp-1.30.0-py3-none-any.whl";
                hash = "sha256-Zm7bUAlQPhBHydYDRqdW+UsmHwXMJiXyPUHHKP/EhNA=";
              };
              # nixpkgs' mcp-types inherits meta from `mcp`, keep it intact.
              meta = prev.mcp.meta;
              dependencies = with final; [
                anyio
                httpx
                httpx-sse
                jsonschema
                pydantic
                pydantic-settings
                pyjwt
                python-multipart
                sse-starlette
                starlette
                typing-extensions
                typing-inspection
                uvicorn
              ];
              dontCheckRuntimeDeps = true;
              doCheck = false;
              pythonImportsCheck = [ "mcp" ];
            };

            mcp-memory-service = prev.buildPythonPackage rec {
              pname = "mcp-memory-service";
              version = "13.3.0";
              format = "wheel";
              src = pkgs.fetchurl {
                url = "https://files.pythonhosted.org/packages/63/15/c58dbec764596857d8d58ab9d4cbd29bc42e6000ef59da0eafb3a8bd127a/mcp_memory_service-13.3.0-py3-none-any.whl";
                hash = "sha256-nscxOmpln2cAZ2F38M2nvQc2SeJ8HJqhsV+WAxOYh7A=";
              };
              dependencies = with final; [
                # core
                aiofiles
                aiohttp
                aiosqlite
                apscheduler
                authlib
                build
                certifi
                chardet
                click
                cryptography
                fastapi
                httpx
                mcp
                numpy
                psutil
                pyjwt
                pypdf
                python-dotenv
                python-multipart
                pyyaml
                requests
                sqlite-vec
                sse-starlette
                uvicorn
                zeroconf
                # [sqlite] extra: local ONNX embeddings
                huggingface-hub
                onnxruntime
                tokenizers
              ];
              dontCheckRuntimeDeps = true;
              doCheck = false;
              pythonImportsCheck = [ "mcp_memory_service" ];
            };
          };
        };

        pythonEnv = python.withPackages (ps: [ ps.mcp-memory-service ]);
      in
      {
        packages = {
          inherit pythonEnv;

          # Runnable/installable app: `nix run github:foilen/fnd-mcp-memory-service`
          # or `nix profile install github:foilen/fnd-mcp-memory-service`. Runs the
          # memory server with state kept relative to the current directory
          # (same defaults as assets/start.sh), without needing a local checkout.
          default = pkgs.writeShellApplication {
            name = "fnd-mcp-memory-service";
            text = ''
              export MCP_MEMORY_SERVICE_PYTHON_ENV="${pythonEnv}"
              exec "${self}/assets/start.sh" "$@"
            '';
          };
        };

        apps.default = {
          type = "app";
          program = "${self.packages.${system}.default}/bin/fnd-mcp-memory-service";
        };
      }
    );
}
