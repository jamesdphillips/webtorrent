# DHT worker

The [DHT](glossary.md#dht) worker lives in `src/dht-worker.sh` and `src/dht-token.sh`. Each command owns its socket and private work directory.

Run `dash test/dht-token.sh`, `dash test/dht-worker.sh`, and `dash test/dht-worker-sh.sh`. The last uses the system shell. The [independent check](../test/dht-interop.sh) runs this worker against installed aria2.

Tokens use [HMAC](glossary.md#hmac)-SHA256, bind sender IPs, allow port changes, rotate five-minute secrets, and retire old keys after ten minutes. Crypto errors fail closed. Verified routes persist atomically; cached routes start unverified.

A brace-bodied background function owns its children. Cleanup waits for the DNS resolver and native socket child; the worker checks launcher lifetime during polling. Tests cover normal shutdown and a killed launcher. TCP PORT messages use the actual connected address from OS lsof, then require a successful UDP probe before routing admission.

[Packet engine](dht.md) · [Caller contract](dht-state.md)
