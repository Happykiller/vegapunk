"""
Tests de l'API vegapunk (Ollama).
Usage : python tests/test_api.py [--model gemma2:2b] [--host http://localhost:11434]
"""
import argparse
import json
import sys
import urllib.request
import urllib.error

BASE_URL = "http://localhost:11434"
DEFAULT_MODEL = "gemma2:2b"

PASS = "\033[32m[PASS]\033[0m"
FAIL = "\033[31m[FAIL]\033[0m"


def _post(host: str, path: str, payload: dict) -> dict:
    data = json.dumps(payload).encode()
    req = urllib.request.Request(f"{host}{path}", data=data, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return json.loads(r.read())


def test_health(host: str) -> bool:
    try:
        with urllib.request.urlopen(f"{host}/api/tags", timeout=5) as r:
            body = json.loads(r.read())
            models = [m["name"] for m in body.get("models", [])]
            print(f"{PASS} health — API disponible, modèles : {models or '(aucun)'}")
            return True
    except Exception as e:
        print(f"{FAIL} health — API injoignable : {e}")
        return False


def test_not_empty(host: str, model: str) -> bool:
    try:
        r = _post(host, "/api/generate", {"model": model, "prompt": "Dis bonjour en une phrase.", "stream": False})
        resp = r.get("response", "").strip()
        ok = len(resp) > 0
        print(f"{PASS if ok else FAIL} réponse non vide — {repr(resp[:80])}")
        return ok
    except Exception as e:
        print(f"{FAIL} réponse non vide — {e}")
        return False


def test_factual(host: str, model: str) -> bool:
    try:
        r = _post(host, "/api/generate", {"model": model, "prompt": "Quelle est la capitale de la France ? Réponds en un mot.", "stream": False})
        resp = r.get("response", "").lower()
        ok = "paris" in resp
        print(f"{PASS if ok else FAIL} cohérence factuelle — {repr(r.get('response','').strip()[:80])}")
        return ok
    except Exception as e:
        print(f"{FAIL} cohérence factuelle — {e}")
        return False


def test_json_format(host: str, model: str) -> bool:
    prompt = 'Retourne uniquement un objet JSON valide avec les clés "nom" et "age" pour une personne fictive. Aucun texte autour.'
    try:
        r = _post(host, "/api/generate", {"model": model, "prompt": prompt, "stream": False})
        resp = r.get("response", "").strip()
        # Extrait le premier bloc JSON trouvé
        start = resp.find("{")
        end = resp.rfind("}") + 1
        json.loads(resp[start:end])
        ok = True
        print(f"{PASS} format JSON — {repr(resp[:80])}")
    except Exception as e:
        ok = False
        print(f"{FAIL} format JSON — {e} | réponse : {repr(resp[:80])}")
    return ok


def test_perf(host: str, model: str) -> bool:
    try:
        r = _post(host, "/api/generate", {"model": model, "prompt": "Compte jusqu'à 5.", "stream": False})
        ns = r.get("eval_duration", 0)
        count = r.get("eval_count", 0)
        if ns > 0 and count > 0:
            tps = count / (ns / 1e9)
            ok = tps > 1
            print(f"{PASS if ok else FAIL} performance — {tps:.1f} tokens/s ({count} tokens)")
            return ok
        print(f"{FAIL} performance — données manquantes")
        return False
    except Exception as e:
        print(f"{FAIL} performance — {e}")
        return False


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Tests vegapunk LLM API")
    parser.add_argument("--host", default=BASE_URL)
    parser.add_argument("--model", default=DEFAULT_MODEL)
    args = parser.parse_args()

    print(f"\n  vegapunk test — modèle : {args.model}  hôte : {args.host}\n")

    tests = [
        test_health(args.host),
        test_not_empty(args.host, args.model),
        test_factual(args.host, args.model),
        test_json_format(args.host, args.model),
        test_perf(args.host, args.model),
    ]

    passed = sum(tests)
    total = len(tests)
    print(f"\n  {passed}/{total} tests passés\n")
    sys.exit(0 if all(tests) else 1)
