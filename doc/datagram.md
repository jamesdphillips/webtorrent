# Datagram helper

Build the OS socket adapter with shcc:

```sh
bin/build-datagram /tmp/webtorrent-udp
```

`/tmp/webtorrent-udp PORT` binds a dual IPv4/IPv6 socket; port 0 asks the OS to choose. It first emits its local address. `/tmp/webtorrent-udp resolve HOST PORT` writes one resolved address. With no arguments it emits an eight-byte monotonic nanosecond clock.

Stream frames start with a four-byte little-endian length, then a 28-byte Darwin socket address and the datagram. The first frame has only the local address. Incoming IPv4-mapped addresses normalize to IPv4. Empty datagrams are valid. Lengths range from 28 to 65,563 bytes.

An input length of zero followed by a signed four-byte millisecond count sets the poll timeout; -1 cancels it. A zero-length output frame reports expiry, then disables the timer. Protocol code tracks absolute deadlines with the clock and handles retries.

[Checks](checks.md) · [DTLS pipe contract](transport-io.md) · [Source records](../ref/SOURCES)
