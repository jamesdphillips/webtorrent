# Multiple nominations

An [ICE](glossary.md#ice) controlled agent can receive several nominations from an older controlling peer. [RFC 8445 section 8.1.1](../ref/os-transport/rfc8445.txt) requires the highest-priority accepted nomination to become selected.

The [checklist library](ice-check.md) records these nominations and retains higher-priority triggered checks until they validate. A lower reply arriving first cannot complete the checklist and discard that work. A later validated higher nomination can upgrade selection; lower retries cannot downgrade it. The controlling role still nominates one pair per component.

`test/ice-check/nomination-multiple-test.awk` covers reversed responses, unsent higher checks, and nominations after validation. This state behavior does not provide live transport migration. [Initial peer learning](ice-udp-await.md) handles unusable signaled candidates separately.
