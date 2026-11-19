# uTP congestion prototype

The [µTP](glossary.md#utp) controller follows saved [BEP 29 and primary libutp](../ref/SOURCES): a 100 ms queue-delay target, 3,000-byte window gain per acknowledged window, loss halving at most once per 100 ms, and timeout recovery with a 150-byte window.

Delay feedback uses wrap-safe microseconds, 120 one-second minimum buckets, and a three-sample noise filter. New ACKed bytes drive changes; duplicate ACKs cannot inflate the window. Growth requires a window-limited sender. History and byte credit are bounded.

`utp_cc_window` gives the sender byte credit. Below one packet it permits only an empty-flight paced send; `utp_cc_sent` sets the next deadline from RTT and window size. `utp_cc_size` suggests sizes for fresh payloads. Retained packets keep their original bytes and size.

Run `dash test/utp-congestion.sh` and `dash test/utp-congestion-socket.sh` for vectors and UDP feedback. Callers supply checked delay/ACK, loss, and pacing events. No CLI support yet. [Scope](utp.md).
