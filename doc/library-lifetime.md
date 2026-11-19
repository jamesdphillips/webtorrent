# Library call lifetime

`torrent_run`, `build_datagram`, `build_transport`, `stun_reply`, `udp_route`, and `utp_stream` run in [subshells](glossary.md#subshell). Their variables, descriptors, locale, options, and traps belong to each call. This lets another shell program reuse the libraries without losing its own state.

Each has an `_exec` counterpart that owns the current shell and may exit: `torrent_exec`, `build_datagram_exec`, `build_transport_exec`, `stun_reply_exec`, `udp_route_exec`, and `utp_stream_exec`. CLI adapters call these as their final action. The launcher remains the process supervised by callers, so signal delivery and cleanup retain the existing behavior.

Long-lived seed and route processes must use that ownership rule. An isolated call placed behind an unsupervised shell wrapper can outlive the wrapper after termination. Existing seed, route, private-tracker, and DHT shutdown tests guard this boundary.

[Entry points](library.md) · [Checks](checks.md)
