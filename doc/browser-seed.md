# Native seed to browser

The private prototype connects the production seed worker to Safari through the channel byte-stream adapter. Safari receives supplied info/piece hashes, pipelines three block requests and checks each piece with [Web Crypto](glossary.md#web-crypto) [SHA-1](glossary.md#sha-1) before sending HAVE.

[Both-family proof](../ref/os-transport/safari-native-seed-proof.json) records 40000 verified bytes in two pieces over IPv4 and IPv6. The last HAVE queues nine bytes at verification; later checks find zero browser buffering and empty native queues before clean shutdown. Safari RPC polling stays active throughout each test.

A changed first payload byte retains the original hashes. Safari rejects the piece with zero verified bytes and no HAVE; its digest matches an independent native digest.

These fixtures bypass CLI discovery and seed snapshot setup. CLI integration and full protocol support remain pending. [Opposite direction](browser-torrent.md) · [Run records](../ref/UPSTREAM).
