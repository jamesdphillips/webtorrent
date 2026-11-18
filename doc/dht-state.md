# DHT caller contract

Load `src/dht-*.awk` modules after `lib/bytes.awk` and `lib/bencode.awk`. [Scope and checks](dht.md).

Set `dir`, `own`, `target`, `now`, `seed`, and `listen`. IDs use `x` then 40 lowercase hex digits; times are monotonic milliseconds. `listen=0` disables announces. Choose a random ID and transaction seed.

With `mode=packet`, stdin holds decimal `od` bytes: a 28-byte socket address followed by a [KRPC](glossary.md#krpc) packet. Other modes advance timers. Supply IP-bound `current_token` and `previous_token` in `x`-prefixed hex; rotate secrets every five minutes.

`state` is private worker state. `bootstrap` contains ID/address hex pairs; unknown IDs use `-`. Saved contacts must reenter as unverified bootstrap entries.

On success, commit `next` as `state`, publish `peers-next` and `routes-next`, send queued hex address/packet pairs from `send`, and publish nonempty `ready-next`. Commit nothing on failure. The caller owns sockets, atomic renames, cache, token keys, and shutdown.
