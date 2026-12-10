# ICE state checks

Run `dash test/rtc-early-model.sh` and `dash test/rtc-early-cancel.sh` in both shells. [ICE](glossary.md#ice) models use an independent [STUN](glossary.md#stun) encoder and response authentication checks. A selected path is seeded for unit checks; [native cases](ice-early.md) establish real pairs.

Models preserve complete bound roles, clocks, queues and selected paths when a stranger's remote fragment carries valid local credentials. They check 64 pending checks, 256 owned bases, stale or malformed time, exact credential matching and lost ownership. Minimal [consent](glossary.md#consent) replies leave an expired local lease unchanged.

Cancellation checks cover waiting for answers or lookup results, including parent and agent death. Signals require current parent, start and command identity; all recorded owners must retire. Historical private failures and integration limits remain in the [proof](../ref/os-transport/ice-early-proof.json).
