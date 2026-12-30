import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import redis

cache = redis.Redis.from_url(os.environ["REDIS_URL"])


class Visits(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/":
            return self.send_error(404)
        try:
            self.answer(200, f"Visits counted in Redis: {cache.incr('visits')}\n")
        except redis.RedisError as error:
            self.answer(500, f"Redis did not answer: {error}\n")

    def answer(self, status, text):
        self.send_response(status)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.end_headers()
        self.wfile.write(text.encode())


ThreadingHTTPServer(("0.0.0.0", 8001), Visits).serve_forever()
