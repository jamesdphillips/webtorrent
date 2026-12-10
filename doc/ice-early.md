# Replies during candidate exchange

[ICE](glossary.md#ice) serves authenticated [STUN](glossary.md#stun) Binding requests while an answer or address lookup is pending. A staged restart serves the new local credentials while the prior route keeps its own [consent](glossary.md#consent).

The local username fragment and password authenticate a request. A different remote fragment can receive a reply; it cannot change the bound generation's role, clock, checklist or nominations. Early matching work is bounded and replayed after the answer, without a second reply. Lost TCP sockets are not replayed; discard clears staged state.

Run `dash test/rtc-early-all.sh` for owned loopback IPv4/IPv6 UDP/TCP and IPv4 [TURN](glossary.md#turn), in both shells. Requests and replies use the independent RFC wire fixture and OpenSSL. Relay permissions cover only the owned loopback IP. No public server is used. [Rules](../ref/os-transport/rfc8445.txt), §7.3.
