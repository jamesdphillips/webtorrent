# Channel setup

`dcep_open` in `lib/sctp/dcep.awk` decodes [DCEP](glossary.md#dcep) OPEN messages. Load byte helpers and `lib/core/utf8.awk` first. It checks lengths, stream role parity and UTF-8 strings. Without a sixth argument it retains reliable, ordered behavior and the original priority/label/protocol fields.

Pass `1` as the sixth argument for all six modes, adding unordered, policy and reliability fields. Reliable modes ignore the reliability parameter. The reactor uses this shared decoder and checks negotiated policy support itself; no RTC-specific copy remains.

`dash test/dcep.sh` covers modes, parity, lengths, reserved types, UTF-8 bounds and legacy fields. [Reactor reset/reuse](rtc-reset-pair.md) and [sender checks](rtc-sender.md) cover integration. Saved [Safari probe](browser-check.md) evidence is limited; current browser validation remains open. [Wire rules](../ref/os-transport/rfc8832.txt).
