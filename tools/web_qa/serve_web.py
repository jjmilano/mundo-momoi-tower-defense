#!/usr/bin/env python3
"""Servidor HTTP estático para el export web de Godot (wasm exige http(s), no file://).

Uso:
    python serve_web.py --root <carpeta_web> [--port 0] [--bind 127.0.0.1]

Con --port 0 elige un puerto libre e imprime `SERVE_URL=http://127.0.0.1:<puerto>/` en stdout.
Agrega headers COOP/COEP/CORP (crossOriginIsolated para builds con threads; inocuos para
el build single-threaded) y MIME correcto para .wasm/.pck. Sin cache.
"""
import argparse
import functools
import http.server
import socketserver
import sys


class WebExportHandler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {
        **http.server.SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".pck": "application/octet-stream",
        ".js": "text/javascript",
        ".mjs": "text/javascript",
        ".json": "application/json",
    }

    def end_headers(self) -> None:
        # Cross-origin isolation (requerida si el build habilitara threads; inocua si no).
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.send_header("Cross-Origin-Resource-Policy", "cross-origin")
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def log_message(self, fmt: str, *args) -> None:  # ruido de acceso a stderr
        sys.stderr.write("%s - %s\n" % (self.address_string(), fmt % args))
        sys.stderr.flush()


class ThreadingServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True
    # En Windows SO_REUSEADDR permite que dos procesos escuchen el mismo puerto y las
    # conexiones se reparten: mejor fallar explícito si el puerto está ocupado.
    allow_reuse_address = False


def main() -> int:
    parser = argparse.ArgumentParser(description="Sirve un export web de Godot por HTTP.")
    parser.add_argument("--root", required=True, help="Carpeta con index.html/index.wasm")
    parser.add_argument("--port", type=int, default=0, help="0 = puerto libre automático")
    parser.add_argument("--bind", default="127.0.0.1")
    args = parser.parse_args()

    handler = functools.partial(WebExportHandler, directory=args.root)
    with ThreadingServer((args.bind, args.port), handler) as httpd:
        port = httpd.server_address[1]
        print("SERVE_URL=http://%s:%d/" % (args.bind, port), flush=True)
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            pass
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
