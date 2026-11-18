# Retry clock

The native pipe with no arguments emits eight little-endian bytes from macOS `clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)`. These elapsed nanoseconds support retry deadlines independent of wall-clock changes.

`lib/core/clock.sh` supplies `transport_now PIPE`, returning integer milliseconds through stdout. It checks output width and rejects a zero value. The binary-to-number conversion uses awk; sub-millisecond precision is unnecessary for these timers.

`dash test/clock.sh` checks binary width, positive values, elapsed time across a one-second pause, and the shell helper. This mode imports no new library and uses no network connection, identity, or keychain.

[SDK source records](../ref/SOURCES) identify `_time.h`, where the clock ID and API are declared.
