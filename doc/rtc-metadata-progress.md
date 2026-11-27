# Metadata read progress

The [WebRTC](glossary.md#webrtc) metadata monitor counts bytes in handshake, length-prefix and message-body files. Previously it watched only message bodies, so a slow handshake could time out while bytes were arriving. Empty files do not refresh the idle timer.

Run `dash test/rtc-metadata-control.sh`. Five cases cover cancellation, body progress, handshake progress, prefix progress and worker failure. Each checks worker retirement and stream release. Both shells pass. The handshake case fails against the prior production monitor.

The [proof](../ref/os-transport/rtc-metadata-progress-proof.json) pins the fix and results. Idle and total limits remain 30 seconds and five minutes. Parallel TCP checks exposed the gap; this scoped regression does not prove that all concurrent stalls are resolved. [Metadata provider](rtc-metadata.md).
