# Safari payload and reset

After [signaling](safari-current-run.md), require `channel-established` and `app.metrics` field 21 equal to 1: default [SCTP](glossary.md#sctp) reset was negotiated.

For generation N (1, then 2), run `./notice CASE OPEN N` and `./notice CASE MESSAGE N`. The helper checks stream 1, type, label, mode and exact 16384-byte browser payload, then consumes each notice. Send the reverse pattern:

```sh
./command CASE send 1 53 "$(cat CASE/native-N.hex)"
```

Require Safari's generation to report one verified 16384-byte message. In IPv4 generation 1, call `WT.closeChannel()`; in IPv6 generation 1, run `./command CASE close 1`. Consume `./notice CASE CLOSE 1` and require empty metrics before `WT.reuse()`.

Generation 2 reuses stream 1 unordered. Repeat payload checks, reverse the close initiator, and consume CLOSE 2. Both Safari channels must close; native closed-count field 22 must reach 2. [Shutdown and evidence](safari-current-proof.md).
