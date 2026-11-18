# Tracker discovery

HTTP/HTTPS and UDP trackers support files and [magnets](glossary.md#magnet). UDP URLs require a host and port, including bracketed IPv6. Path/query data use BEP 41 URLData options, split into 255-byte chunks. One key is kept across address families.

UDP replies must match the remote endpoint, action, and random transaction. Connection cookies remain eight raw bytes. They expire at 60 seconds. Retry intervals start at 15 seconds and double up to 3,840 seconds; the caller also bounds each operation, normally to 30 seconds or 3 for stopped events.

```sh
dash test/udp-tracker-wire.sh
dash test/udp-tracker.sh
for mode in wrong-source wrong-transaction drop quiet; do
    dash test/udp-tracker.sh "$mode"
done
```

Tests cover IPv4/IPv6 discovery, payload and metadata transfers, wrong endpoints/transactions, lost announces, shutdown, and URL authentication data. [BEP 15 and 41](../ref/SOURCES) · [Socket adapter](datagram.md)
