# Checklist evidence

On 2026-11-20, the [ICE](glossary.md#ice) checklist [prototype](glossary.md#prototype) selected a path with Safari 27.2. Its answer omitted ICE-lite, and both agents sent authenticated checks. Safari reported ICE connected and a successful nominated pair; the native process recorded its selected path and exited zero on explicit stop. [Filtered browser stats](../ref/os-transport/safari-checklist-proof.json) contain no addresses or credentials.

The browser's overall connection stayed connecting: no [DTLS](glossary.md#dtls)/[SCTP](glossary.md#sctp) channel or torrent payload was tested. Production ICE controller, consent, relays, restarts and signaling remain unfinished.

Two of our own agents also pass seven IPv4/IPv6 cases in both shells, including role conflicts, stale-port learning, exact retries and simultaneous 50 KiB raw binary traffic. These local checks do not prove transfers across networks or browser payloads. [State library](ice-check.md) · [Host binding](ice-hosts.md).
