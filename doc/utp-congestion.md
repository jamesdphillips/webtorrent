# uTP congestion prototype

The [µTP](glossary.md#utp) controller follows saved [BEP 29 and primary libutp](../ref/SOURCES): a 100 ms queue-delay target, 3,000-byte window gain per acknowledged window, loss halving at most once per 100 ms, and timeout recovery with a 150-byte window.

Delay feedback uses wrap-safe microseconds, 120 one-second minimum buckets, and a three-sample noise filter. New ACKed bytes drive changes; duplicate ACKs cannot inflate the window. Growth requires a window-limited sender. History and byte credit are bounded.

`utp_cc_window` gives byte credit and reconciles pacing with current RTT/window values. Below one packet it permits only an empty-flight paced send. `utp_cc_sent` records sends; `utp_cc_size` chooses fresh payload sizes. Retained packets stay intact. [ACK timing and RTT bounds](utp-time.md).

Run `dash test/utp-congestion.sh` and `dash test/utp-congestion-socket.sh`. Callers supply checked ACK/delay, loss, and pacing events. [Scope](utp.md).
