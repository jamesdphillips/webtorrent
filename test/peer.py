"""Local peer and tracker; no public swarm or third-party test tools."""
import hashlib
import http.server
import pathlib
import socket
import socketserver
import struct
import subprocess
import tempfile
import threading
import urllib.parse

PAYLOAD = bytes(range(256)) * 160


def encode(value):
    if isinstance(value, int):
        return b'i%d e'.replace(b' ', b'') % value
    if isinstance(value, bytes):
        return str(len(value)).encode() + b':' + value
    if isinstance(value, list):
        return b'l' + b''.join(map(encode, value)) + b'e'
    return b'd' + b''.join(encode(k) + encode(v)
                           for k, v in sorted(value.items())) + b'e'


INFO = encode({b'name': b'file with spaces.bin', b'length': len(PAYLOAD),
               b'piece length': 65536,
               b'pieces': hashlib.sha1(PAYLOAD).digest()})
HASH = hashlib.sha1(INFO).digest()


def read(sock, count):
    data = b''
    while len(data) < count:
        part = sock.recv(count - len(data))
        if not part:
            raise EOFError
        data += part
    return data


def send(sock, message):
    sock.sendall(struct.pack('!I', len(message)) + message)


class Peer(socketserver.BaseRequestHandler):
    def handle(self):
        sock = self.request
        sock.settimeout(15)
        try:
            hello = read(sock, 68)
            if hello[:20] != b'\x13BitTorrent protocol':
                return
            assert hello[28:48] == self.server.info_hash
            sock.sendall(hello[:20] + b'\0\0\0\0\0\x10\0\0' + self.server.info_hash
                         + b'-TEST00-123456789012')
            send(sock, b'\x14\0' + encode({b'm': {b'ut_metadata': 1},
                                           b'metadata_size': len(INFO)}))
            send(sock, b'\x05\x80')
            send(sock, b'\x01')
            while True:
                message = read(sock, struct.unpack('!I', read(sock, 4))[0])
                if message[:1] == b'\x06':
                    piece, start, count = struct.unpack('!III', message[1:])
                    assert piece == 0
                    send(sock, b'\x07' + message[1:9] + self.server.payload[start:start+count])
                elif message[:2] == b'\x14\x01':
                    send(sock, b'\x14\x01' + encode({b'msg_type': 1, b'piece': 0,
                                                    b'total_size': len(INFO)}) + INFO)
        except (EOFError, ConnectionError, TimeoutError):
            pass


class Tracker(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path.startswith('/announce'):
            body = encode({b'interval': 1, b'peers': socket.inet_aton('127.0.0.1')
                           + struct.pack('!H', self.server.peer_port)})
        elif self.path == '/file.torrent':
            body = self.server.torrent
        else:
            self.send_error(404)
            return
        self.send_response(200)
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


