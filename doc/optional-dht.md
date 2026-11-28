# Optional DHT module

Peer workflows load [DHT](glossary.md#dht) hooks through `peer/dht.sh`. Without `dht/client.sh`, discovery and port queries return no result, hints do nothing and shutdown clears the worker ID. The socket builder and clock remain available through explicit native imports.

The seed UDP owner loads shared DHT routing only when `dht/shared.sh` exists. Without it, [µTP](glossary.md#utp) still uses the socket; unhandled packets are dropped. No DHT bootstrap starts, even with the default DHT setting enabled.

[Checks](../test/optional-dht.sh) remove DHT and WebRTC from a copied project. They run library/resume checks and both-shell concurrent TCP and mixed TCP/µTP magnet transfers, shared upload accounting and launcher-death cleanup. Full-module [DHT checks](../test/dht-cli.sh) retain discovery coverage.

This is a module boundary; configurable profile packaging remains in progress. [Budgets](modules.md).
