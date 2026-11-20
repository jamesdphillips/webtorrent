# Datagram helper

Build with shcc:

```sh
bin/webtorrent-build-datagram /tmp/webtorrent-udp
```

`/tmp/webtorrent-udp PORT` binds a dual IPv4/IPv6 socket; port 0 lets the OS choose. It first emits its local address. `resolve HOST PORT` writes one resolved address; append `all` for every address, each 28 bytes. With no arguments it emits an eight-byte monotonic nanosecond clock.

Stream frames start with a four-byte little-endian length, then a 28-byte Darwin socket address and the datagram. The first frame has only the local address. Incoming IPv4-mapped addresses normalize to IPv4. Empty datagrams are valid. Lengths range from 28 to 65,563 bytes.

[Poll controls](datagram-poll.md) set one-shot deadlines or cancel them. Tagged notifications let the shell discard stale expirations. Protocol code tracks absolute deadlines with the clock and handles retries.

[Arrival time](datagram-time.md) · [Checks](checks.md) · [DTLS framing](transport-io.md)

[Specific local binds](datagram-bind.md).
