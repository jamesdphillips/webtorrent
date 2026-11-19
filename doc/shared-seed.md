# Shared seed sockets

The seed manager retains its TCP listener and owns one dual-stack [UDP](glossary.md#udp) socket. It drives the [µTP listener](utp-listener.md), accepts TCP peers, and publishes shared clock, upload counts and peer contacts. All peers link the same checked payload and identity.

[DHT](glossary.md#dht) stays in a separate worker, so DNS and routing work cannot block µTP. Two private queues carry complete address/packet records. Each has 32 slots; full queues drop datagrams. The manager drains at most eight outbound DHT records and 16 incoming packets per round. The DHT worker cannot close the shared socket.

`dash test/utp-seed.sh` checks real CLI data and cross-file output. `dash test/seed-mixed.sh` checks mixed clients and upload sums. `dash test/dht-utp.sh` checks discovery, PORT hints, and a paused DHT worker with a full queue. `dash test/seed-utp-cancel.sh` checks TERM/KILL and port reuse. Independent µTP interoperability remains pending.
