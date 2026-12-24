"""Single-process demo API. Restarting resets the counters."""
import os
from http.server import BaseHTTPRequestHandler, HTTPServer


class API(BaseHTTPRequestHandler):
    requests = 0
    errors = 0

    def do_GET(self):
        code = 200
        if self.path == "/metrics":
            body = (f"# TYPE quotes_total counter\nquotes_total {API.requests}\n"
                    f"# TYPE failures_total counter\nfailures_total {API.errors}\n")
        elif self.path == "/ready":
            code = 503 if os.getenv("DRAIN") == "1" else 200
            body = "draining" if code == 503 else "ready"
        elif self.path == "/health":
            body = "alive"
        elif self.path in ("/quote", "/fault"):
            API.requests += 1
            body = "INR 120"
            if self.path == "/fault":
                API.errors += 1
                code, body = 503, "synthetic outage"
        else:
            code, body = 404, "unknown route"
        data = (body + "\n").encode()
        self.send_response(code)
        self.send_header("Content-Type", "text/plain; version=0.0.4; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("X-Site", os.getenv("SITE", "local"))
        self.end_headers()
        self.wfile.write(data)


if __name__ == "__main__":
    HTTPServer(("0.0.0.0", 8080), API).serve_forever()
