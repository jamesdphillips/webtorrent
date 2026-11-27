# Probe carrier check

`dash test/dtls-probe-carrier.sh` checks [DTLS](glossary.md#dtls) plaintext sizes 32, 512, 1024 and 4096 through the production [UDP](glossary.md#udp) carrier. `DTLS_PROBE_BITS=128` selects the other tested [cipher suite](glossary.md#cipher-suite). Both shells and suites pass exact bytes and show 37 bytes of record expansion.

The earlier large-probe failure was a fixture limit: its [framed pipe](transport-io.md) rejects ciphertext above 4096 bytes. The 4133-byte record never reached the peer. Raising the peer MTU could not fix that relay. The new fixture uses the native carrier, supports the encrypted size, and stops its capture before checking records.

[Evidence and corrected attribution](../ref/os-transport/probe-carrier-proof.json). This checks transport capacity and observed encryption expansion. It does not implement [path MTU discovery](rtc-pmtu.md), DF propagation, relay discovery or blackhole recovery.
