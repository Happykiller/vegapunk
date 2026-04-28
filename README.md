# vegapunk

```
██╗   ██╗███████╗ ██████╗  █████╗ ██████╗ ██╗   ██╗███╗   ██╗██╗  ██╗
██║   ██║██╔════╝██╔════╝ ██╔══██╗██╔══██╗██║   ██║████╗  ██║██║ ██╔╝
██║   ██║█████╗  ██║  ███╗███████║██████╔╝██║   ██║██╔██╗ ██║█████╔╝
╚██╗ ██╔╝██╔══╝  ██║   ██║██╔══██║██╔═══╝ ██║   ██║██║╚██╗██║██╔═██╗
 ╚████╔╝ ███████╗╚██████╔╝██║  ██║██║     ╚██████╔╝██║ ╚████║██║  ██╗
  ╚═══╝  ╚══════╝ ╚═════╝ ╚═╝  ╚═╝╚═╝      ╚═════╝ ╚═╝  ╚═══╝╚═╝  ╚═╝
```

**Self-hosted LLM inference — aucun fournisseur externe, aucune clé API.**

Vegapunk est un container Docker prêt à l'emploi qui encapsule [Ollama](https://ollama.com/) avec une suite de tests intégrée. Un seul `make full` suffit pour avoir une API LLM locale fonctionnelle.

---

## Prérequis

- [Docker](https://docs.docker.com/get-docker/) ≥ 24
- [Docker Compose](https://docs.docker.com/compose/) ≥ 2.20
- *(optionnel)* Pilotes NVIDIA + [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/install-guide.html) pour le support GPU

---

## Démarrage rapide

```bash
# 1. Cloner le dépôt
git clone https://github.com/happykiller/vegapunk.git
cd vegapunk

# 2. Lancer (build + démarrage + attente API)
make full

# 3. Télécharger un modèle
make pull MODEL=gemma2:2b

# 4. Tester
make ping
```

L'API est disponible sur **`http://localhost:11434`**.

---

## Démarrage avec GPU (NVIDIA)

```bash
make full GPU=1 MODEL=llama3.1:8b
```

---

## Commandes

| Commande | Description |
|---|---|
| `make full` | Build + démarrage complet |
| `make full GPU=1` | Idem avec support NVIDIA |
| `make full MODEL=<nom>` | Idem + pull automatique d'un modèle |
| `make up` | Démarre le container (CPU) |
| `make up GPU=1` | Démarre avec GPU |
| `make down` | Arrête et supprime le container |
| `make restart` | Redémarre le container |
| `make logs` | Affiche les logs en continu |
| `make status` | État du container et modèles chargés |
| `make pull MODEL=<nom>` | Télécharge un modèle |
| `make models` | Liste les modèles installés |
| `make rm-model MODEL=<nom>` | Supprime un modèle |
| `make test` | Lance la suite de tests |
| `make test MODEL=<nom>` | Tests avec un modèle spécifique |
| `make ping` | Vérifie que l'API répond |
| `make shell` | Shell bash dans le container |
| `make clean` | Supprime container + image (conserve les modèles) |
| `make clean-all` | Supprime tout, y compris le volume modèles |

---

## Configuration

Copiez `.env.example` en `.env` (`make env`) et ajustez :

| Variable | Défaut | Description |
|---|---|---|
| `API_PORT` | `11434` | Port exposé sur l'hôte |
| `DEFAULT_MODEL` | *(vide)* | Modèle téléchargé automatiquement au démarrage |
| `MEM_LIMIT` | `8g` | Limite mémoire du container |
| `MEM_RESERVE` | `2g` | Mémoire réservée |
| `OLLAMA_NUM_THREAD` | `0` | Threads CPU (0 = auto-détection) |
| `OLLAMA_FLASH_ATTENTION` | `1` | Flash attention (si hardware compatible) |

---

## API

Vegapunk expose l'API REST standard d'Ollama.

### Health

```http
GET http://localhost:11434/api/tags
```

### Génération de texte

```http
POST http://localhost:11434/api/generate
Content-Type: application/json

{
  "model": "gemma2:2b",
  "prompt": "Explique la relativité en 2 phrases.",
  "stream": false,
  "options": {
    "temperature": 0.7,
    "num_predict": 200
  }
}
```

### Chat (format messages)

```http
POST http://localhost:11434/api/chat
Content-Type: application/json

{
  "model": "gemma2:2b",
  "stream": false,
  "messages": [
    { "role": "system", "content": "Tu es un assistant concis qui répond en français." },
    { "role": "user",   "content": "Qu'est-ce que Docker ?" }
  ]
}
```

Des exemples complets sont disponibles dans [`tests/vegapunk.http`](tests/vegapunk.http) (compatible VS Code REST Client, JetBrains HTTP Client).

---

## Modèles recommandés

| Modèle | Taille | Notes |
|---|---|---|
| `gemma2:2b` | ~1.6 GB | Très léger, CPU-friendly |
| `stablelm2:1.6b` | ~1.0 GB | Ultra-compact |
| `phi3` | ~2.2 GB | Microsoft, compact et performant |
| `qwen2.5:3b` | ~2.0 GB | Bon support multilingue |
| `llama3.2` | ~2.0 GB | Meta, équilibre perf/taille |
| `mistral` | ~4.1 GB | Polyvalent |
| `llama3.1:8b` | ~4.7 GB | Haute qualité, GPU recommandé |

---

## Tests

La suite de tests (`llmfit`) s'exécute à l'intérieur du container :

```bash
make test MODEL=gemma2:2b
```

Elle vérifie : disponibilité de l'API, réponse non vide, cohérence factuelle, sortie JSON valide, et débit (tokens/s).

---

## Architecture

```
Dockerfile              Image basée sur ollama/ollama + Python3 + llmfit
docker-compose.yml      Service principal avec volume persistant pour les modèles
docker-compose.gpu.yml  Overlay NVIDIA GPU
scripts/
  entrypoint.sh         Démarre Ollama, attend l'API, pull le modèle par défaut
  pull-model.sh         Wrapper ollama pull (usage interne)
tests/
  test_api.py           Suite de tests automatisés
  vegapunk.http         Requêtes HTTP pour tests manuels
```

Les modèles sont stockés dans un volume Docker nommé **`vegapunk_models`** et survivent aux rebuilds de l'image.

---

## Licence

MIT
