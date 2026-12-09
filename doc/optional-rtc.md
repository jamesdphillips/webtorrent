# Optional WebRTC workflows

Classic workflows load [WebRTC](glossary.md#webrtc) pool and seed hooks when their entry files exist. Without them, the peer pool uses its native discovery hooks and the seed controller starts no WebRTC manager. Magnet resolution already checks for its optional metadata provider.

The complete WebRTC set uses `rtc`, `sctp`, `ice`, `dtls`, `ws`, `json`, `native`, `peer` and `core`. Omitting WebRTC leaves the classic TCP/µTP, DHT, tracker, metadata and resume modules. [Library calls](library.md) remain unchanged.

[Tests](../test/optional-rtc.sh) physically remove `rtc`, `sctp`, `ice`, `dtls` and `ws` from a copied project. They run library calls and cached resume, then two overlapping 40000-byte magnet downloads plus seed supervision in both shells. The full checkout still runs the WebRTC seed-data checks.

This proves the boundary. [Prebuilt selection](native-prebuilt.md) has checks; configurable bare/default/full packaging remains in progress. [Budgets](modules.md).
