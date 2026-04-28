#!/usr/bin/env bash
set -euo pipefail

MODEL="${1:-}"

if [[ -z "$MODEL" ]]; then
    echo "Usage: $0 <model-name>"
    echo "Exemples : llama3.2 | mistral | phi3 | gemma2:2b"
    exit 1
fi

echo "Pull du modèle : $MODEL"
ollama pull "$MODEL"
echo "Modèle '$MODEL' installé."
