import json
import os
import time
import urllib.error
import urllib.request

CAJA_URL = os.getenv("CAJA_URL", "http://kubecafe-caja:8000")
API_KEY = os.getenv("INTERNAL_API_KEY", os.getenv("API_KEY", "kubecafe-dev-key"))
BARISTA_POD = os.getenv("HOSTNAME", "barista-local")
PREP_SECONDS = float(os.getenv("PREP_SECONDS", "3"))
POLL_SECONDS = float(os.getenv("POLL_SECONDS", "1.5"))


def post_json(path, payload):
    data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        f"{CAJA_URL}{path}",
        data=data,
        headers={"Content-Type": "application/json", "X-API-Key": API_KEY},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=5) as resp:
        return json.loads(resp.read().decode("utf-8"))


def run():
    print(f"[Barista {BARISTA_POD}] Listo para preparar café en {CAJA_URL}")
    while True:
        try:
            res = post_json("/internal/claim", {"barista_pod": BARISTA_POD})
            order = res.get("order")
            if order:
                print(f"[Barista {BARISTA_POD}] Preparando pedido #{order['id']}: {order['drink']} para {order['customer']}")
                time.sleep(PREP_SECONDS)
                post_json("/internal/complete", {"id": order["id"]})
                print(f"[Barista {BARISTA_POD}] Pedido #{order['id']} listo!")
                continue
        except urllib.error.URLError as exc:
            print(f"[Barista {BARISTA_POD}] Esperando a Caja: {exc}")
        except Exception as exc:
            print(f"[Barista {BARISTA_POD}] Error inesperado: {exc}")
        time.sleep(POLL_SECONDS)


if __name__ == "__main__":
    run()
