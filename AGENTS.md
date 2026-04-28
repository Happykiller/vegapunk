# AGENTS.md

This file provides guidance to AI coding agents (Claude Code, Gemini CLI, OpenAI Codex, etc.) when working with code in this repository.

## What this project is

**vegapunk** is a self-hosted LLM inference container built on top of [Ollama](https://ollama.com/). It wraps Ollama in a Docker image with Python test tooling (`llmfit`) and a `Makefile`-based workflow. There is no application source code — the project is purely infrastructure (Docker, shell scripts, tests).

- API is the standard Ollama REST API, exposed on `http://localhost:11434`
- Models are persisted in a named Docker volume (`vegapunk_models`) — they survive container rebuilds
- GPU support is an optional compose override (`docker-compose.gpu.yml`)

## Common commands

All operations go through `make`. Run `make help` for the full list.

```bash
# First-time setup
make env                        # create .env from .env.example
make full                       # build + start + wait for API ready
make full GPU=1                 # same with NVIDIA GPU
make full MODEL=mistral         # same + auto-pull a model

# Day-to-day
make up                         # start container (CPU)
make up GPU=1                   # start with GPU override
make down                       # stop and remove container
make logs                       # tail container logs
make status                     # show container state + loaded models

# Models
make pull MODEL=llama3.2        # pull a model into the container
make models                     # list installed models
make rm-model MODEL=llama3.2    # delete a model

# Tests (run inside the container via docker exec)
make test                       # default model (gemma2:2b)
make test MODEL=mistral         # specific model
make ping                       # quick API health check

# Dev
make shell                      # bash shell inside the container
make clean                      # remove container + image, keep models volume
make clean-all                  # remove everything including models volume
make build-no-cache             # force full image rebuild
```

## Architecture

```
Dockerfile          — extends ollama/ollama:latest, adds Python3 + llmfit
docker-compose.yml  — main service definition; volume mount for tests/
docker-compose.gpu.yml — overlay that adds NVIDIA GPU reservations
scripts/
  entrypoint.sh     — starts ollama serve, optionally pulls DEFAULT_MODEL, waits for API
  pull-model.sh     — thin wrapper around ollama pull (used inside container)
tests/
  test_api.py       — llmfit-based test suite (health, non-empty, factual, JSON, perf)
  vegapunk.http     — HTTP client snippets for manual API testing
.env / .env.example — configures API_PORT, DEFAULT_MODEL, MEM_LIMIT, OLLAMA_NUM_THREAD
```

## Key configuration (.env)

| Variable | Default | Purpose |
|---|---|---|
| `API_PORT` | `11434` | Host port mapped to Ollama |
| `DEFAULT_MODEL` | *(empty)* | Model auto-pulled at container start |
| `MEM_LIMIT` | `8g` | Docker memory cap |
| `OLLAMA_NUM_THREAD` | `0` | CPU threads (0 = auto) |
| `OLLAMA_FLASH_ATTENTION` | `1` | Enable flash attention |

## Test suite details

Tests run **inside** the container (`docker exec vegapunk python3 /tests/test_api.py`). The suite covers: API health, non-empty response, factual consistency (expects "Paris"), JSON output format, and token throughput (>1 token/s). Default model is `gemma2:2b`.

To run tests directly from host against a running container:
```bash
make test MODEL=<model-name>
```
