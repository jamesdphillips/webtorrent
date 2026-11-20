# Passive and crossed setup

The private [SCTP](glossary.md#sctp) prototype now signs cookies with [HMAC](glossary.md#hmac) before allocating peer state. Cookies bind ports, tags, initial sequence numbers, streams and a 60-second lifetime. Callers use a fresh secret for each [DTLS](glossary.md#dtls) transport.

Real cookie exchanges establish both endpoints in both shells. Wrong keys, altered cookies and size errors emit no authenticated bytes. Stale cookies produce ERROR; matching duplicates preserve application state. Cancellation tests retire blocked readers and paused crypto jobs.

Crossed INIT tests preserve original identifiers and timers, carry tie tags and converge with one lost echo. Old local tags are discarded; expired matching cookies preserve the existing state. Active setup and complete 16 KiB trace replays still pass.

These are packet/state checks. Channel integration, restart, full sender behavior, shutdown and stream reset remain pending. [Run records](../ref/UPSTREAM).
