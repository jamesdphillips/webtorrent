# Consent timers

Load `lib/ice/consent.sh` with absolute `LIB_DIR`; `ice_consent_awk -f AGENT.awk EVENTS` loads the [RFC 7675](../ref/os-transport/rfc7675.txt) state functions. The `_exec` form owns a worker.

`ice_consent_begin(s,t,BASE,PEER,CONFIRMED,NOW,DELAY,GENERATION)` starts one selected tuple. Use canonical [ICE](glossary.md#ice) endpoints, monotonic milliseconds, the last successful check time and genuinely new credentials for each higher generation. Supply uniform 4000..6000 ms delays and secret fresh 96-bit transaction IDs to `ice_consent_send`; transmit each request once.

`ice_consent_reply` accepts only authenticated, decoded replies with matching transaction and endpoints. Success renews for 30 seconds; 403 revokes. `ice_consent_ready` expires consent and drops outstanding requests. Late replies cannot revive it.

Callers own authentication, sockets and the application-send gate. [Live integration](ice-consent-live.md) remains private. `dash test/ice-consent.sh` checks timers and rejection.
