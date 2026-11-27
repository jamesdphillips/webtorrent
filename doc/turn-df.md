# Relay fragmentation control

[TURN](glossary.md#turn) Allocate requests offer DONT-FRAGMENT. A successful authenticated allocation records a flagged server address. Error 420 retries once without the option only when UNKNOWN-ATTRIBUTES lists its exact 16-bit type, 26. An initial unsigned rejection is a downgrade hint; allocation success still needs authentication. Redirects offer the option anew. See [RFC 8656 §§6.1, 6.4 and 11](../ref/os-transport/rfc8656.txt).

Flagged queued sends require that capability, add the empty attribute and request [DF](datagram-df.md) on the first hop. Ordinary sends keep their normal framing. [Parent accounting](rtc-relay-pmtu.md) uses this capability only where each datagram hop can prevent fragmentation.

`dash test/turn-df.sh` covers both shells, consent, binary forwarding, fallback, redirects and exact indication sizes. Fixtures adapt our private `prototype/rtc` commit `a17a8a7`; they share production codecs and prove no independent server or browser interoperability.
