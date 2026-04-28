#!/usr/bin/env bash
set -euo pipefail

MODEL="${DEFAULT_MODEL:-}"

log() { echo "[vegapunk] $*"; }

# Démarre Ollama en arrière-plan
log "Démarrage du serveur Ollama..."
ollama serve &
OLLAMA_PID=$!

# Attend que l'API soit prête
log "Attente de l'API..."
for i in $(seq 1 30); do
    if curl -sf http://localhost:11434/api/tags > /dev/null 2>&1; then
        log "API prête."
        break
    fi
    sleep 2
done

# Pull du modèle par défaut si défini
if [[ -n "$MODEL" ]]; then
    if ollama list | grep -q "^${MODEL}"; then
        log "Modèle '$MODEL' déjà présent."
    else
        log "Téléchargement du modèle '$MODEL'..."
        ollama pull "$MODEL"
        log "Modèle '$MODEL' prêt."
    fi
fi

log "Container prêt — API disponible sur http://0.0.0.0:11434"
log "Modèles disponibles :"
ollama list

# Garde le process Ollama en foreground
wait "$OLLAMA_PID"
