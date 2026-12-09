import hmac
import json
import os
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import pg8000.dbapi

DB_HOST = os.getenv("DB_HOST", "kubecafe-bodega-db")
DB_PORT = int(os.getenv("DB_PORT", "5432"))
DB_NAME = os.getenv("DB_NAME", "kubecafe")
DB_USER = os.getenv("DB_USER", "kubecafe")
DB_PASSWORD = os.getenv("DB_PASSWORD", "kubecafe-db-pass")
API_KEY = os.getenv("API_KEY", "kubecafe-dev-key")
INTERNAL_API_KEY = os.getenv("INTERNAL_API_KEY", API_KEY)

PROFILE = {
    "owner_github": os.getenv("OWNER_GITHUB", "edwinbermudez91"),
    "owner_name": os.getenv("OWNER_NAME", "Participante KubeCafé"),
    "owner_role": os.getenv("OWNER_ROLE", "Cloud Native Engineer"),
    "owner_rank": os.getenv("OWNER_RANK", "⚓ Capitán K8s"),
    "owner_xp": int(os.getenv("OWNER_XP", "0")),
    "owner_motivation": os.getenv("OWNER_MOTIVATION", "Dominar Kubernetes con proyectos reales."),
    "completed_weeks": [w for w in os.getenv("COMPLETED_WEEKS", "").split(",") if w],
    "cafe_name": os.getenv("CAFE_NAME", "KubeCafé Express"),
    "city": os.getenv("CITY", "Medellín"),
    "signature_drink": os.getenv("SIGNATURE_DRINK", "Tinto Especial"),
    "pod_name": os.getenv("HOSTNAME", "caja-local"),
    "namespace": os.getenv("POD_NAMESPACE", "local"),
    "release_name": os.getenv("RELEASE_NAME", "kubecafe"),
}


def get_conn():
    return pg8000.dbapi.connect(
        host=DB_HOST,
        port=DB_PORT,
        database=DB_NAME,
        user=DB_USER,
        password=DB_PASSWORD,
        timeout=5,
    )


def ensure_schema():
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.execute(
            """
            CREATE TABLE IF NOT EXISTS orders (
                id SERIAL PRIMARY KEY,
                drink TEXT NOT NULL,
                customer TEXT NOT NULL,
                status TEXT NOT NULL DEFAULT 'en_cola',
                barista_pod TEXT NOT NULL DEFAULT '',
                created_at TIMESTAMP NOT NULL DEFAULT NOW(),
                updated_at TIMESTAMP NOT NULL DEFAULT NOW()
            )
            """
        )
        cur.execute(
            """
            CREATE TABLE IF NOT EXISTS active_baristas (
                pod_name TEXT PRIMARY KEY,
                last_seen TIMESTAMP NOT NULL DEFAULT NOW()
            )
            """
        )
        conn.commit()
    finally:
        conn.close()


def check_readonly_rootfs():
    try:
        with open("/etc/kubecafe_ro_test", "w", encoding="utf-8") as f:
            f.write("test")
        os.remove("/etc/kubecafe_ro_test")
        return False
    except OSError:
        return True


class Handler(BaseHTTPRequestHandler):
    def _send_json(self, code, payload):
        body = json.dumps(payload).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _send_text(self, code, text):
        body = text.encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "text/plain; version=0.0.4; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _read_json(self):
        raw_len = (self.headers.get("Content-Length") or "0").strip()
        try:
            length = int(raw_len)
        except ValueError as exc:
            raise ValueError("Invalid Content-Length") from exc
        if length < 0 or length > 65536:
            raise ValueError("Invalid Content-Length")
        raw = self.rfile.read(length) if length > 0 else b"{}"
        parsed = json.loads(raw.decode("utf-8"))
        if not isinstance(parsed, dict):
            raise ValueError("JSON body must be an object")
        return parsed

    def do_GET(self):
        if self.path == "/health":
            self._send_json(200, {"status": "ok"})
            return

        if self.path == "/ready":
            try:
                conn = get_conn()
                cur = conn.cursor()
                cur.execute("SELECT 1")
                cur.fetchone()
                conn.close()
                self._send_json(200, {"status": "ready", "db": "connected"})
            except Exception as exc:
                print(f"[caja] /ready error: {exc}", file=sys.stderr, flush=True)
                self._send_json(503, {"status": "not_ready", "error": "Database unavailable"})
            return

        if self.path == "/metrics":
            db_up = 0
            counts = {"en_cola": 0, "preparando": 0, "listo": 0}
            baristas = 0
            try:
                conn = get_conn()
                cur = conn.cursor()
                cur.execute("SELECT status, COUNT(*) FROM orders GROUP BY status")
                for st, cnt in cur.fetchall():
                    counts[st] = int(cnt)
                cur.execute("SELECT COUNT(*) FROM active_baristas WHERE last_seen > NOW() - INTERVAL '60 seconds'")
                baristas = int(cur.fetchone()[0])
                conn.close()
                db_up = 1
            except Exception:
                pass

            lines = [
                "# HELP kubecafe_db_up PostgreSQL connection status (1=up, 0=down)",
                "# TYPE kubecafe_db_up gauge",
                f"kubecafe_db_up {db_up}",
                "# HELP kubecafe_baristas_active Active barista worker pods in last 60s",
                "# TYPE kubecafe_baristas_active gauge",
                f"kubecafe_baristas_active {baristas}",
                "# HELP kubecafe_orders_total Total orders by status",
                "# TYPE kubecafe_orders_total gauge",
            ]
            for st, cnt in counts.items():
                lines.append(f'kubecafe_orders_total{{status="{st}"}} {cnt}')
            self._send_text(200, "\n".join(lines) + "\n")
            return

        if self.path == "/orders":
            try:
                conn = get_conn()
                cur = conn.cursor()
                cur.execute(
                    """
                    SELECT id, drink, customer, status, barista_pod,
                           TO_CHAR(created_at, 'HH24:MI:SS')
                    FROM orders
                    ORDER BY id DESC
                    LIMIT 30
                    """
                )
                rows = cur.fetchall()
                conn.close()
                orders = [
                    {
                        "id": r[0],
                        "drink": r[1],
                        "customer": r[2],
                        "status": r[3],
                        "barista_pod": r[4],
                        "time": r[5],
                    }
                    for r in rows
                ]
                self._send_json(200, {"profile": PROFILE, "orders": orders})
            except Exception as exc:
                print(f"[caja] /orders GET error: {exc}", file=sys.stderr, flush=True)
                self._send_json(500, {"error": "Internal server error"})
            return

        if self.path == "/inspection":
            db_ok = False
            pg_version = "unavailable"
            total_orders = 0
            baristas = []
            try:
                conn = get_conn()
                cur = conn.cursor()
                cur.execute("SELECT version()")
                pg_version = cur.fetchone()[0].split(",")[0]
                cur.execute("SELECT COUNT(*) FROM orders")
                total_orders = int(cur.fetchone()[0])
                cur.execute(
                    "SELECT pod_name FROM active_baristas WHERE last_seen > NOW() - INTERVAL '60 seconds' ORDER BY pod_name"
                )
                baristas = [r[0] for r in cur.fetchall()]
                conn.close()
                db_ok = True
            except Exception:
                pass

            checks = {
                "non_root": {"ok": os.getuid() != 0, "detail": f"UID {os.getuid()}"},
                "readonly_rootfs": {
                    "ok": check_readonly_rootfs(),
                    "detail": "RootFS Read-Only (EROFS)" if check_readonly_rootfs() else "RootFS escribible",
                },
                "no_sa_token": {
                    "ok": not os.path.exists("/var/run/secrets/kubernetes.io/serviceaccount/token"),
                    "detail": "Sin token SA montado"
                    if not os.path.exists("/var/run/secrets/kubernetes.io/serviceaccount/token")
                    else "Token SA presente",
                },
                "db_statefulset": {
                    "ok": db_ok,
                    "detail": f"{pg_version} · {total_orders} pedidos",
                },
                "secret_auth": {
                    "ok": bool(API_KEY and DB_PASSWORD),
                    "detail": "API_KEY + DB_PASSWORD vía Secret",
                },
                "active_baristas": {
                    "ok": len(baristas) > 0,
                    "detail": f"{len(baristas)} pod(s): {', '.join(baristas) if baristas else 'esperando'}",
                },
            }
            self._send_json(200, {"profile": PROFILE, "checks": checks, "baristas": baristas})
            return

        self._send_json(404, {"error": "Not found"})

    def do_POST(self):
        provided_key = self.headers.get("X-API-Key", "")
        expected_key = INTERNAL_API_KEY if self.path.startswith("/internal/") else API_KEY
        if not hmac.compare_digest(provided_key, expected_key):
            self._send_json(401, {"error": "Unauthorized: X-API-Key inválida"})
            return

        try:
            data = self._read_json()
        except Exception:
            self._send_json(400, {"error": "Invalid JSON"})
            return

        if self.path == "/orders":
            drink = (str(data.get("drink", "")).strip() or PROFILE["signature_drink"])[:60]
            customer = str(data.get("customer", "")).strip()[:80]
            if not customer:
                self._send_json(400, {"error": "El campo 'customer' es obligatorio"})
                return
            conn = get_conn()
            try:
                cur = conn.cursor()
                cur.execute(
                    "INSERT INTO orders (drink, customer, status) VALUES (%s, %s, 'en_cola') RETURNING id",
                    (drink, customer),
                )
                order_id = cur.fetchone()[0]
                conn.commit()
            finally:
                conn.close()
            self._send_json(201, {"id": order_id, "drink": drink, "customer": customer, "status": "en_cola"})
            return

        if self.path == "/rush":
            drinks = [PROFILE["signature_drink"], "Tinto", "Cappuccino", "Latte", "Espresso"]
            customers = ["Ana", "Carlos", "Valen", "Santi", "Edwin"]
            conn = get_conn()
            try:
                cur = conn.cursor()
                for c, d in zip(customers, drinks):
                    cur.execute(
                        "INSERT INTO orders (drink, customer, status) VALUES (%s, %s, 'en_cola')",
                        (d, c),
                    )
                conn.commit()
            finally:
                conn.close()
            self._send_json(201, {"created": len(drinks)})
            return

        if self.path == "/internal/claim":
            barista_pod = str(data.get("barista_pod", "barista-unknown")).strip()
            conn = get_conn()
            try:
                cur = conn.cursor()
                cur.execute(
                    """
                    INSERT INTO active_baristas (pod_name, last_seen)
                    VALUES (%s, NOW())
                    ON CONFLICT (pod_name) DO UPDATE SET last_seen = NOW()
                    """,
                    (barista_pod,),
                )
                cur.execute(
                    """
                    SELECT id, drink, customer
                    FROM orders
                    WHERE status = 'en_cola'
                    ORDER BY id ASC
                    FOR UPDATE SKIP LOCKED
                    LIMIT 1
                    """
                )
                row = cur.fetchone()
                if not row:
                    conn.commit()
                    self._send_json(200, {"order": None})
                    return
                order_id, drink, customer = row
                cur.execute(
                    """
                    UPDATE orders
                    SET status = 'preparando', barista_pod = %s, updated_at = NOW()
                    WHERE id = %s
                    """,
                    (barista_pod, order_id),
                )
                conn.commit()
                self._send_json(200, {"order": {"id": order_id, "drink": drink, "customer": customer}})
            finally:
                conn.close()
            return

        if self.path == "/internal/complete":
            try:
                order_id = int(data.get("id"))
            except (TypeError, ValueError):
                order_id = 0
            if order_id <= 0:
                self._send_json(400, {"error": "Invalid order id"})
                return
            conn = get_conn()
            try:
                cur = conn.cursor()
                cur.execute(
                    "UPDATE orders SET status = 'listo', updated_at = NOW() WHERE id = %s",
                    (order_id,),
                )
                conn.commit()
            finally:
                conn.close()
            self._send_json(200, {"id": order_id, "status": "listo"})
            return

        self._send_json(404, {"error": "Not found"})

    def log_message(self, fmt, *args):
        return


if __name__ == "__main__":
    ensure_schema()
    ThreadingHTTPServer(("0.0.0.0", 8000), Handler).serve_forever()
