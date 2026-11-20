# Authenticated packets

Load `lib/ice/packet.sh` with absolute `LIB_DIR`. `ice_auth KEY` reads one [ICE](glossary.md#ice) [STUN](glossary.md#stun) packet on stdin and prints it only after checking integrity and fingerprint. `ice_seal KEY` fills the reserved integrity/fingerprint slots in a generated packet. Keys use 22..256 ICE characters; input is bounded to 65,552 bytes.

This profile uses [HMAC](glossary.md#hmac) with [SHA-1](glossary.md#sha-1). SHA-256 integrity is rejected, without fallback. Decode authenticated fields with the [checklist library](ice-check.md), which honors the integrity boundary. [RFC 8489](../ref/os-transport/rfc8489.txt) · [Published vectors](../ref/os-transport/rfc5769.txt).

Each call isolates state and supervises its input reader, native jobs and guards through owner death or cancellation. `dash test/ice-packet.sh` checks packets; `ice-packet-reject.sh`, `ice-packet-owner.sh` and `ice-packet-job.sh` under `test/` cover rejection and cleanup.
