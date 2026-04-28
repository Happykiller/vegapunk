# ─── Runtime ──────────────────────────────────────────────────────────────────
FROM ollama/ollama:latest

LABEL org.opencontainers.image.title="vegapunk"
LABEL org.opencontainers.image.description="Self-hosted LLM inference — no external provider"
LABEL org.opencontainers.image.source="https://github.com/happykiller/vegapunk"

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    OLLAMA_HOST=0.0.0.0:11434 \
    OLLAMA_MODELS=/models \
    OLLAMA_TELEMETRY=false \
    OLLAMA_NUM_THREAD=0 \
    OLLAMA_FLASH_ATTENTION=1

RUN apt-get update && apt-get install -y --no-install-recommends \
        python3 \
        python3-pip \
        curl \
        ca-certificates \
    && pip3 install --no-cache-dir --break-system-packages llmfit \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

COPY scripts/ /scripts/
RUN chmod +x /scripts/*.sh

VOLUME ["/models"]

EXPOSE 11434

HEALTHCHECK \
    --interval=30s \
    --timeout=10s \
    --start-period=90s \
    --retries=5 \
    CMD curl -sf http://localhost:11434/api/tags > /dev/null || exit 1

ENTRYPOINT ["/scripts/entrypoint.sh"]
