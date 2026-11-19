# Shared UDP listener prototype

Load `lib/utp/listener.sh` with `LIB_DIR` set. The caller owns the [UDP](glossary.md#udp) socket and its shutdown. After `udp_open`, call `utp_pool_open DIR` with a new private path. Define `utp_pool_application` to exec or supervise an application using stdin/stdout.

Call `utp_pool_poll` for application bytes and timers. After `udp_receive`, call `utp_pool_packet`; status 1 permits another protocol handler. Use bounded packet batches so timers keep running. Call `utp_pool_close` before closing the socket.

At most 16 [µTP](glossary.md#utp) sessions share the socket. Sources and connection IDs select separate state, queues, application pipes and EOFs. Each session controller supervises its actors and notices parent death. Idle sessions expire after 120 seconds; incomplete handshakes after 30.

`dash test/utp-pool.sh` proves simultaneous IPv4/IPv6 streams. `dash test/utp-route.sh` checks routing and admission. [CLI seeding and DHT sharing](shared-seed.md).
