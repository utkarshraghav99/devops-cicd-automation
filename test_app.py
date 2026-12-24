import threading
from http.client import HTTPConnection
from unittest.mock import patch
from app import API, HTTPServer

with HTTPServer(("127.0.0.1", 0), API) as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()

    def check(path, status, expected):
        client = HTTPConnection(*server.server_address, timeout=3)
        client.request("GET", path)
        response = client.getresponse()
        assert response.status == status and expected in response.read().decode()
        client.close()

    check("/health", 200, "alive")
    check("/ready", 200, "ready")
    with patch.dict("os.environ", DRAIN="1"):
        check("/ready", 503, "draining")
        check("/health", 200, "alive")
    check("/quote", 200, "INR 120")
    check("/fault", 503, "synthetic")
    check("/metrics", 200, "quotes_total 2\n")
    check("/metrics", 200, "failures_total 1\n")
    check("/missing", 404, "unknown")
    server.shutdown()
print("9 HTTP checks passed")
