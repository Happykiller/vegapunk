##
## ██╗   ██╗███████╗ ██████╗  █████╗ ██████╗ ██╗   ██╗███╗   ██╗██╗  ██╗
## ██║   ██║██╔════╝██╔════╝ ██╔══██╗██╔══██╗██║   ██║████╗  ██║██║ ██╔╝
## ██║   ██║█████╗  ██║  ███╗███████║██████╔╝██║   ██║██╔██╗ ██║█████╔╝
## ╚██╗ ██╔╝██╔══╝  ██║   ██║██╔══██║██╔═══╝ ██║   ██║██║╚██╗██║██╔═██╗
##  ╚████╔╝ ███████╗╚██████╔╝██║  ██║██║     ╚██████╔╝██║ ╚████║██║  ██╗
##   ╚═══╝  ╚══════╝ ╚═════╝ ╚═╝  ╚═╝╚═╝      ╚═════╝ ╚═╝  ╚═══╝╚═╝  ╚═╝
##
## Self-hosted LLM container — no external provider
##

.DEFAULT_GOAL := help

# ─── Configuration ────────────────────────────────────────────────────────────
COMPOSE        := docker compose
IMAGE          := vegapunk
CONTAINER      := vegapunk
API_URL        := http://localhost:11434
GPU_OVERRIDE   := -f docker-compose.yml -f docker-compose.gpu.yml

-include .env

# Couleurs terminal
RESET  := \033[0m
BOLD   := \033[1m
GREEN  := \033[32m
CYAN   := \033[36m
YELLOW := \033[33m
RED    := \033[31m

# ─── Aide ─────────────────────────────────────────────────────────────────────
.PHONY: help
help: ## Affiche cette aide
	@echo ""
	@printf "$(BOLD)$(CYAN)  vegapunk — Self-hosted LLM container$(RESET)\n"
	@echo ""
	@printf "$(BOLD)  Usage : make <cible> [OPTION=valeur]$(RESET)\n"
	@echo ""
	@printf "$(BOLD)$(YELLOW)  Démarrage rapide$(RESET)\n"
	@printf "  $(GREEN)make full$(RESET)               Build complet + démarrage + modèle par défaut\n"
	@printf "  $(GREEN)make full GPU=1$(RESET)         Idem avec support NVIDIA GPU\n"
	@printf "  $(GREEN)make full MODEL=mistral$(RESET) Idem avec pull automatique de mistral\n"
	@echo ""
	@printf "$(BOLD)$(YELLOW)  Build$(RESET)\n"
	@printf "  $(GREEN)make build$(RESET)              Build l'image Docker\n"
	@printf "  $(GREEN)make build-no-cache$(RESET)     Build sans cache (rebuild complet)\n"
	@echo ""
	@printf "$(BOLD)$(YELLOW)  Container$(RESET)\n"
	@printf "  $(GREEN)make up$(RESET)                 Démarre le container (mode CPU)\n"
	@printf "  $(GREEN)make up GPU=1$(RESET)           Démarre avec support GPU\n"
	@printf "  $(GREEN)make down$(RESET)               Arrête et supprime le container\n"
	@printf "  $(GREEN)make restart$(RESET)            Redémarre le container\n"
	@printf "  $(GREEN)make logs$(RESET)               Affiche les logs en continu\n"
	@printf "  $(GREEN)make status$(RESET)             État du container et de l'API\n"
	@echo ""
	@printf "$(BOLD)$(YELLOW)  Modèles$(RESET)\n"
	@printf "  $(GREEN)make pull MODEL=<nom>$(RESET)   Télécharge un modèle (ex: llama3.2, mistral)\n"
	@printf "  $(GREEN)make models$(RESET)             Liste les modèles installés\n"
	@printf "  $(GREEN)make rm-model MODEL=<nom>$(RESET) Supprime un modèle\n"
	@echo ""
	@printf "$(BOLD)$(YELLOW)  Tests$(RESET)\n"
	@printf "  $(GREEN)make test$(RESET)               Lance les tests llmfit\n"
	@printf "  $(GREEN)make test MODEL=<nom>$(RESET)   Lance les tests avec un modèle spécifique\n"
	@printf "  $(GREEN)make ping$(RESET)               Vérifie que l'API répond\n"
	@echo ""
	@printf "$(BOLD)$(YELLOW)  Dev$(RESET)\n"
	@printf "  $(GREEN)make shell$(RESET)              Ouvre un shell dans le container\n"
	@printf "  $(GREEN)make clean$(RESET)              Supprime container + image (garde les modèles)\n"
	@printf "  $(GREEN)make clean-all$(RESET)          Supprime tout y compris le volume modèles\n"
	@printf "  $(GREEN)make env$(RESET)                Crée .env depuis .env.example\n"
	@echo ""
	@printf "$(BOLD)$(YELLOW)  Modèles recommandés$(RESET)\n"
	@printf "  %-20s %s\n" "gemma2:2b"    "~1.6 GB  — très léger, CPU-friendly"
	@printf "  %-20s %s\n" "phi3"         "~2.2 GB  — Microsoft, compact et performant"
	@printf "  %-20s %s\n" "qwen2.5:3b"  "~2.0 GB  — Alibaba, bon multilingue"
	@printf "  %-20s %s\n" "mistral"      "~4.1 GB  — Mistral AI, polyvalent"
	@printf "  %-20s %s\n" "llama3.2"     "~2.0 GB  — Meta, équilibre perf/taille"
	@printf "  %-20s %s\n" "llama3.1:8b"  "~4.7 GB  — Meta, haute qualité"
	@echo ""

# ─── Full (cible principale) ──────────────────────────────────────────────────
.PHONY: full
full: env build up wait-ready ## Build complet + démarrage (+ pull MODEL si défini)
ifdef MODEL
	@$(MAKE) pull MODEL=$(MODEL)
endif
	@$(MAKE) status

# ─── Build ────────────────────────────────────────────────────────────────────
.PHONY: build
build: ## Build l'image Docker
	@printf "$(CYAN)→ Build de l'image $(IMAGE)...$(RESET)\n"
	@$(COMPOSE) build

.PHONY: build-no-cache
build-no-cache: ## Build sans cache
	@printf "$(CYAN)→ Build sans cache de l'image $(IMAGE)...$(RESET)\n"
	@$(COMPOSE) build --no-cache

# ─── Container ────────────────────────────────────────────────────────────────
.PHONY: up
up: ## Démarre le container
ifdef GPU
	@printf "$(CYAN)→ Démarrage avec GPU...$(RESET)\n"
	@$(COMPOSE) $(GPU_OVERRIDE) up -d
else
	@printf "$(CYAN)→ Démarrage en mode CPU...$(RESET)\n"
	@$(COMPOSE) up -d
endif

.PHONY: down
down: ## Arrête et supprime le container
	@printf "$(YELLOW)→ Arrêt du container...$(RESET)\n"
	@$(COMPOSE) down

.PHONY: restart
restart: down up ## Redémarre le container

.PHONY: logs
logs: ## Affiche les logs en continu
	@$(COMPOSE) logs -f

.PHONY: status
status: ## État du container et de l'API
	@echo ""
	@printf "$(BOLD)Container :$(RESET)\n"
	@docker ps --filter name=$(CONTAINER) --format "  {{.Names}}\t{{.Status}}\t{{.Ports}}" 2>/dev/null || true
	@echo ""
	@printf "$(BOLD)API ($(API_URL)) :$(RESET)\n"
	@curl -sf $(API_URL)/api/tags | python3 -c \
		"import sys,json; d=json.load(sys.stdin); \
		 models=d.get('models',[]); \
		 print(f'  Modèles chargés : {len(models)}'); \
		 [print(f'    - {m[\"name\"]}') for m in models]" \
		2>/dev/null || printf "  $(RED)API non disponible$(RESET)\n"
	@echo ""

.PHONY: wait-ready
wait-ready: ## Attend que l'API soit prête
	@printf "$(CYAN)→ Attente de l'API...$(RESET)\n"
	@for i in $$(seq 1 30); do \
		curl -sf $(API_URL)/api/tags > /dev/null 2>&1 && \
		printf "$(GREEN)✓ API prête$(RESET)\n" && exit 0; \
		printf "."; sleep 3; \
	done; \
	printf "\n$(RED)✗ Timeout : l'API ne répond pas$(RESET)\n"; exit 1

# ─── Modèles ──────────────────────────────────────────────────────────────────
.PHONY: pull
pull: ## Télécharge un modèle — make pull MODEL=<nom>
ifndef MODEL
	@printf "$(RED)Erreur : MODEL requis. Exemple : make pull MODEL=llama3.2$(RESET)\n"
	@exit 1
endif
	@printf "$(CYAN)→ Pull du modèle '$(MODEL)'...$(RESET)\n"
	@docker exec $(CONTAINER) ollama pull $(MODEL)
	@printf "$(GREEN)✓ Modèle '$(MODEL)' installé$(RESET)\n"

.PHONY: models
models: ## Liste les modèles installés
	@docker exec $(CONTAINER) ollama list

.PHONY: rm-model
rm-model: ## Supprime un modèle — make rm-model MODEL=<nom>
ifndef MODEL
	@printf "$(RED)Erreur : MODEL requis. Exemple : make rm-model MODEL=llama3.2$(RESET)\n"
	@exit 1
endif
	@docker exec $(CONTAINER) ollama rm $(MODEL)

# ─── Tests ────────────────────────────────────────────────────────────────────
.PHONY: test
test: ## Lance les tests llmfit
	@printf "$(CYAN)→ Lancement des tests llmfit...$(RESET)\n"
	@docker exec $(CONTAINER) python3 /tests/test_api.py \
		$(if $(MODEL),--model $(MODEL),) \
		--host $(API_URL)

.PHONY: ping
ping: ## Vérifie que l'API répond
	@curl -sf $(API_URL)/api/tags > /dev/null && \
		printf "$(GREEN)✓ API disponible sur $(API_URL)$(RESET)\n" || \
		printf "$(RED)✗ API non disponible$(RESET)\n"

# ─── Dev ──────────────────────────────────────────────────────────────────────
.PHONY: shell
shell: ## Ouvre un shell dans le container
	@docker exec -it $(CONTAINER) bash

.PHONY: env
env: ## Crée .env depuis .env.example si absent
	@test -f .env || (cp .env.example .env && printf "$(GREEN)✓ .env créé depuis .env.example$(RESET)\n")

.PHONY: clean
clean: down ## Supprime container + image (garde le volume modèles)
	@printf "$(YELLOW)→ Suppression de l'image $(IMAGE)...$(RESET)\n"
	@docker rmi $(IMAGE):latest 2>/dev/null || true
	@printf "$(GREEN)✓ Nettoyé (volume modèles conservé)$(RESET)\n"

.PHONY: clean-all
clean-all: down ## Supprime tout y compris le volume modèles
	@printf "$(RED)→ Suppression image + volume modèles...$(RESET)\n"
	@docker rmi $(IMAGE):latest 2>/dev/null || true
	@docker volume rm vegapunk_models 2>/dev/null || true
	@printf "$(GREEN)✓ Nettoyage complet$(RESET)\n"
