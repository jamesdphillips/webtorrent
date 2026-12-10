# ICE diagnostics

[ICE](glossary.md#ice) audit logging defaults to off. Set `BROWSER_ICE_AUDIT=yes` before starting a peer to append request and selected-pair records to its private `events.audit` file. The records contain endpoint addresses and protocol state. This mode has no size limit; leave it off for long sessions.

Normal selection, consent and transport operation do not need the audit file. Tests that inspect deferred replay or selected-pair snapshots enable it explicitly. Optional snapshot collectors tolerate its absence.

Run `dash test/rtc-ice-audit.sh`. Both shells establish a real owned loopback route with logging unset and require no audit file; opt-in repeats must contain selected-pair records. Media rejection still creates no audit. No public server is contacted.
