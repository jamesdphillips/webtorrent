# Association setup

The private [SCTP](glossary.md#sctp) reactor now uses parameterized active setup: INIT, COOKIE-ECHO, COOKIE-ACK and bounded handshake timers. It checks ports, tags and streams, ignores duplicates, and preserves backed-off timers. Launches generate fresh tags and initial sequence numbers and offer 65,535 streams.

The 143 state checks use Safari's saved INIT-ACK. Complete trace replays still verify all 16 KiB and release receive storage; incomplete replies remain incomplete. Wire checks verify emitted [DCEP](glossary.md#dcep) ACK and binary probe bytes, including synthetic sequence-wrap variants. Seven bad or premature packets are ignored. Both shells pass; owner-death cleanup still retires the native helper and channel actors.

[Passive and crossed setup](sctp-passive.md) have packet proof. New live Safari validation, integration, restart, shutdown, stream reset and a full sender remain pending. [Run records](../ref/UPSTREAM) · [Channel](ice-channel.md).
