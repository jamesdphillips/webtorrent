# UDP poll controls

The [UDP](glossary.md#udp) helper reads a zero or negative signed four-byte [little-endian](glossary.md#byte-order) control, then a signed millisecond delay. Delay -1 cancels. A packet or expiry consumes one poll request.

Control zero emits a zero header on expiry, without payload. Negative controls are [generation](glossary.md#generation) tags; expiry echoes that negative header. Positive headers still count bytes in complete address/datagram records.

`udp_timeout` advances generations from 1 through 2^31−1, then wraps. `udp_receive` skips stale expirations before decoding packets or accepting the current expiry. Rearm for bounded reads; cancellation leaves indefinite reads.

Rebuild helpers after library updates; CLI work always builds anew. `dash test/datagram-deadline.sh` checks stale records, expiry, wrap and untagged controls.
