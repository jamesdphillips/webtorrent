# Data-channel startup modes

The reactor offers [SCTP](glossary.md#sctp) [interleaving](glossary.md#message-interleaving) by default. Both peers must advertise chunk 64. Partial reliability also needs peer FORWARD support and chunk 194; reset needs chunk 130. A peer without interleaving selects ordinary DATA. `CHANNEL_INTERLEAVING=no` disables the offer. Library constructors retain DATA when their new final argument is omitted.

The signed cookie binds all three mode bits. A matching association rejects a cookie that changes them after receive setup. `app.metrics` field 26 reports interleaving; earlier fields keep their positions.

Run `dash test/sctp-capabilities.sh` for 96 active/passive combinations and cookie checks. That fixture assumes authentication at its boundary. Native `dash test/rtc-interleaving.sh` and its `fallback` variant exercise real signing, exact v2 bytes and graceful close on owned loopback. These shared-code peers do not prove browser interoperability. [Work left](rtc-work.md).
