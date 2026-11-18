# DHT worker proof

The [DHT](glossary.md#dht) worker is test-only code in `test/dht-worker-prototype.sh` and `test/dht-token-prototype.sh`. CLI discovery is pending.

Run `dash test/dht-token.sh`, `dash test/dht-worker.sh`, and `dash test/dht-worker-sh.sh`. The last uses the normal system shell. The [independent check](../test/dht-interop.sh) runs this worker against installed aria2.

Two real UDP nodes exchange tokens and discover an announced peer. Tokens bind the sender IP, allow port changes, rotate five-minute secrets, and retire old keys after ten minutes. Crypto errors fail closed. Verified routes persist atomically; cached routes start unverified.

A brace-bodied background function owns the socket. A nested subshell broke PID-based shutdown in dash; the tests caught it. Cleanup now waits for the native child, and the worker detects launcher death. Tests check both normal shutdown and a killed launcher.

[Packet engine](dht.md) · [Caller contract](dht-state.md)
