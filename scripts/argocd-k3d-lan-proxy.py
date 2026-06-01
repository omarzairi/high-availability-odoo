#!/usr/bin/env python3
"""TCP proxy: LAN (e.g. 192.168.74.128:8080) -> k3d NodePort (Argo CD HTTPS)."""
import argparse
import socket
import threading


def pipe(src: socket.socket, dst: socket.socket) -> None:
    try:
        while True:
            data = src.recv(65536)
            if not data:
                break
            dst.sendall(data)
    except OSError:
        pass
    finally:
        try:
            src.shutdown(socket.SHUT_RDWR)
        except OSError:
            pass
        try:
            dst.shutdown(socket.SHUT_RDWR)
        except OSError:
            pass
        src.close()
        dst.close()


def handle_client(client: socket.socket, target_host: str, target_port: int) -> None:
    try:
        remote = socket.create_connection((target_host, target_port), timeout=30)
    except OSError:
        client.close()
        return
    t1 = threading.Thread(target=pipe, args=(client, remote))
    t2 = threading.Thread(target=pipe, args=(remote, client))
    t1.start()
    t2.start()
    t1.join()
    t2.join()


def main() -> None:
    p = argparse.ArgumentParser(description="Forward LAN port to k3d Argo NodePort")
    p.add_argument("--listen", default="0.0.0.0:8080", help="bind address (default 0.0.0.0:8080)")
    p.add_argument("--target", required=True, help="host:port (k3d node IP:30443)")
    args = p.parse_args()
    host, _, port_s = args.listen.rpartition(":")
    listen_host = host if host else "0.0.0.0"
    listen_port = int(port_s)
    t_host, _, t_port_s = args.target.rpartition(":")
    thost = t_host if t_host else "127.0.0.1"
    tport = int(t_port_s)

    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind((listen_host, listen_port))
    srv.listen(256)
    print(f"argocd LAN proxy: {listen_host}:{listen_port} -> {thost}:{tport}", flush=True)
    while True:
        c, addr = srv.accept()
        threading.Thread(
            target=handle_client, args=(c, thost, tport), daemon=True
        ).start()


if __name__ == "__main__":
    main()
