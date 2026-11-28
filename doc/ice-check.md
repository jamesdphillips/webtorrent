# Checklists

The [ICE](glossary.md#ice) state library is `lib/ice/check.sh`. `ice_check_awk -f AGENT.awk EVENTS` loads its functions in an isolated process; `ice_check_awk_exec` replaces a dedicated worker.

`ice_candidate(c,SIDE,STREAM,COMPONENT,ADDRESS,BASE,PRIORITY,FOUNDATION,TYPE)` records up to 256 candidates per side. Endpoints use `FAMILY:HEX:PORT:SCOPE`. After `ice_reset`, `ice_form(s,p,q,c,LIMIT)` builds and prunes checklists before publishing them. It retains each required component, applies family/scope rules, replaces reflexive candidates by their bases and keeps exact two-word priorities. The pair limit is configurable up to 4096; insufficient budgets fail.

The caller owns arrays, clock, credentials and [packet auth](ice-packet.md). Retry, role, triggered-check, nomination and selection follow [RFC 8445](../ref/os-transport/rfc8445.txt). [Live paths](ice-tcp-route.md) · [Lite peers](ice-lite.md). [Consent timers](ice-consent.md) · [Nomination](ice-nomination.md) · `dash test/ice-check.sh`.
