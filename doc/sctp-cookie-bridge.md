# Cookie jobs in the reactor

The private [SCTP](glossary.md#sctp) reactor issues and verifies cookies through supervised [HMAC](glossary.md#hmac) jobs. Each transport has a fresh secret; only verified cookies can establish peer state and deliver bundled DATA.

Two running reactors over framed files pass normal/passive and crossed setup, lost ACK, corrupt cookie with DATA, and valid bundled DATA checks in both shells.

A paused MAC job exposed a shutdown stall. Tracking the helper as a background job lets the broker interrupt its wait. All ten owner, worker and helper cancellation cases pass, including paused crypto.

Running brokers also verify complete 16 KiB captures and retain incomplete replies with fresh identifiers and real signing. These are local packet and replay checks; new Safari or [DTLS](glossary.md#dtls) interoperability is unproven. [Remaining work](sctp-association.md).
