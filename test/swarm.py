from peer import *
from cli import run
import time


peer = socketserver.ThreadingTCPServer(('127.0.0.1', 0), Peer)
peer.daemon_threads = True
peer.info_hash = HASH
peer.payload = PAYLOAD
tracker = http.server.ThreadingHTTPServer(('127.0.0.1', 0), Tracker)
URL = 'http://127.0.0.1:%d' % tracker.server_port
TORRENT = b'd8:announce' + encode((URL + '/announce').encode()) + b'4:info' + INFO + b'e'
tracker.peer_port = peer.server_address[1]
tracker.torrent = TORRENT
for server in (peer, tracker):
    threading.Thread(target=server.serve_forever, daemon=True).start()




try:
    with tempfile.TemporaryDirectory(prefix='test ') as folder:
        base = pathlib.Path(folder)
        torrent = base / 'source.torrent'
        torrent.write_bytes(TORRENT)
        assert b'file with spaces.bin' in run('info', torrent).stdout
        assert run('download', torrent, '--out', base / 'out').stdout == b''
        assert (base / 'out/file with spaces.bin').read_bytes() == PAYLOAD
        assert run(torrent, '--stdout').stdout == PAYLOAD
        assert run(URL + '/file.torrent', '--stdout').stdout == PAYLOAD
        magnet = 'magnet:?xt=urn:btih:' + HASH.hex() + '&tr=' + urllib.parse.quote(URL + '/announce', safe='')
        seed_dir = base / 'seed'
        seed_dir.mkdir()
        (seed_dir / 'file with spaces.bin').write_bytes(PAYLOAD)
        with socket.socket() as probe:
            probe.bind(('127.0.0.1', 0))
            port = probe.getsockname()[1]
        seeder = subprocess.Popen(['aria2c', '--no-conf', '--enable-dht=false',
                                   '--enable-dht6=false', '--check-integrity=true',
                                   '--seed-time=10', '--listen-port=' + str(port),
                                   '--dir=' + str(seed_dir), str(torrent)],
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            for attempt in range(100):
                try:
                    with socket.create_connection(('127.0.0.1', port), timeout=.1):
                        break
                except OSError:
                    time.sleep(.1)
            else:
                raise AssertionError('seeder did not listen')
            tracker.peer_port = port
            assert run(magnet, '--stdout').stdout == PAYLOAD
        finally:
            seeder.terminate()
            seeder.wait(timeout=10)
        tracker.peer_port = peer.server_address[1]
        peer.payload = b'hi' + PAYLOAD
        info = encode({b'name': b'bundle', b'piece length': 65536,
                       b'pieces': hashlib.sha1(peer.payload).digest(),
                       b'files': [{b'length': 2, b'path': [b'small']},
                                  {b'length': len(PAYLOAD), b'path': [b'large']}]})
        peer.info_hash = hashlib.sha1(info).digest()
        multi = base / 'multi.torrent'
        multi.write_bytes(b'd8:announce' + encode((URL + '/announce').encode())
                          + b'4:info' + info + b'e')
        assert run(multi, '--stdout').stdout == PAYLOAD
        run(multi, '--out', base / 'multi out')
        assert (base / 'multi out/bundle/small').read_bytes() == b'hi'
        assert (base / 'multi out/bundle/large').read_bytes() == PAYLOAD
        peer.payload = b'hi'
        info = encode({b'name': b'tiny', b'length': 2, b'piece length': 65536,
                       b'pieces': hashlib.sha1(b'hi').digest()})
        peer.info_hash = hashlib.sha1(info).digest()
        tracker.torrent = b'd8:announce' + encode((URL + '/announce').encode()) + b'4:info' + info + b'e'
        assert run(URL + '/file.torrent', '--stdout').stdout == b'hi'
        for args in [(), ('--bogus',), (torrent, '--out'),
                     (torrent, '--out', '.', '--stdout'),
                     ('info', torrent, '--stdout'), (torrent, torrent), (torrent, '--', torrent),
                     (base / 'missing.torrent', '--stdout')]:
            assert run(*args, ok=False).stdout == b''
    print('PASS: local swarm and CLI checks')
finally:
    tracker.shutdown()
    peer.shutdown()
