# A small web app with two pages: / and /health
import os
from http.server import BaseHTTPRequestHandler, HTTPServer

# Settings come from environment variables (see config/app.env)
HOST = os.environ["APP_HOST"]
PORT = int(os.environ["APP_PORT"])
MESSAGE = os.environ["APP_MESSAGE"]

PAGES = {"/": MESSAGE, "/health": "OK"}


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        status = 200 if self.path in PAGES else 404
        text = PAGES.get(self.path, "Not found")

        self.send_response(status)
        self.send_header("Content-Type", "text/plain")
        self.end_headers()
        self.wfile.write((text + "\n").encode())


HTTPServer((HOST, PORT), Handler).serve_forever()
