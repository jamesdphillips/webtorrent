# DHT caller contract

Load in order: `lib/bytes.awk`, `lib/bencode.awk`, then `src/dht-wire.awk`, `dht-table.awk`, `dht-packet.awk`, and `dht-step.awk`. [Scope](dht.md).

Set `dir`, `own`, `target`, `now`, `seed`, and `listen`. IDs use `x` then 40 lowercase hex digits; times are monotonic milliseconds. `listen=0` disables announces. Choose random node and transaction IDs.

With `mode=packet`, stdin holds decimal `od` bytes: a 28-byte socket address then a [KRPC](glossary.md#krpc) packet. Other modes advance timers. Supply IP-bound `current_token` and `previous_token` in `x`-prefixed hex.

`state` is worker state. `bootstrap` contains ID/address hex pairs; unknown IDs use `-`. Saved contacts reenter unverified. `probes` queues PORT endpoint hex strings.

On success, commit `next` as `state`, publish `peers-next`, `routes-next`, `probes-next`, and nonempty `ready-next`; send hex address/packet pairs from `send`. Commit nothing on failure. The caller owns sockets, atomic renames, cache, keys, and shutdown.
