# uTP byte-stream prototype

`utp_stream ROOT ROLE HOST PORT BINARY` takes a new private path, role, peer host, port, and built socket helper. `connect` uses HOST; `listen` binds a dual-stack port and one peer. It transfers stdin/stdout bytes. `utp_stream_exec` owns the shell; `utp_stream` isolates it. Load `lib/utp/stream.sh` with `LIB_DIR` set.

The loop joins the [µTP](glossary.md#utp) session, queue, receive buffer, and controller. [Arrival timestamps](datagram-time.md) exclude later application processing from delay feedback. Each application direction has one 1,000-byte staging chunk beyond the protocol buffers. Ready datagrams are handled in bounded batches.

FIN closes one direction; the reverse stays usable. Both FINs and payload delivery precede linger and cleanup. Child readers/writers are supervised. Source addresses bind before state changes; retries keep immutable payloads.

Run [the checks](utp-checks.md). [CLI selection](../man/transport.md).
