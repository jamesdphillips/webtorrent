# TCP checklist prototype

The [ICE](glossary.md#ice) model separates [UDP](glossary.md#udp) and [TCP](glossary.md#tcp) roles in candidate, pair and learned-address keys. Checks bind to actual endpoints and owned connections. Reliable checks send once; retained connections can validate matching candidates across restart.

The [checkpoint proof](../ref/os-transport/ice-tcp-core-proof.json) pins the private base: both shells passed 184 TCP and 3007 existing ICE assertions each. These were file-only checks.

The [loss model](ice-tcp-loss.md) adds socket closure and fresh reconnect checks. The CLI now loads the model through the [integrated transport](ice-tcp-route.md). [Stream boundary](ice-tcp-stream.md) · [Wire writes](ice-tcp-frame.md).
