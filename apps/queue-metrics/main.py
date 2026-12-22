"""Expõe a quantidade de mensagens visíveis da OCI Queue para o KEDA."""
import json
import logging
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


def criar_leitor():
    import oci

    signer = oci.auth.signers.get_oke_workload_identity_resource_principal_signer()
    client = oci.queue.QueueClient(
        config={},
        signer=signer,
        service_endpoint=os.environ["MESSAGES_ENDPOINT"],
        timeout=(3, 5),
    )
    queue_id = os.environ["QUEUE_ID"]
    return lambda: client.get_stats(queue_id).data.queue.visible_messages


def criar_handler(ler):
    class Handler(BaseHTTPRequestHandler):
        def responder(self, status, corpo):
            dados = json.dumps(corpo).encode()
            self.send_response(status)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(dados)))
            self.end_headers()
            self.wfile.write(dados)

        def do_GET(self):
            if self.path == "/healthz":
                return self.responder(200, {"ok": True})
            if self.path != "/metrics/queue":
                return self.responder(404, {"erro": "não encontrado"})
            try:
                return self.responder(200, {"visibleMessages": ler()})
            except Exception:
                # Nunca devolver 0 em caso de erro: o KEDA reduziria os pods.
                logging.exception("falha ao consultar a fila")
                return self.responder(503, {"erro": "fila indisponível"})

        def log_message(self, *args):
            pass

    return Handler


if __name__ == "__main__":
    ThreadingHTTPServer(("0.0.0.0", 8080), criar_handler(criar_leitor())).serve_forever()
