# Receive metadata reservations

The [SCTP](glossary.md#sctp) receipt initializer accepts an optional sixth argument: prefix slots to reserve, from 1 through the total slot count. Existing callers default to one. Later message identifiers cannot consume this reserve; an existing message's fragments need no new slot.

The reactor reserves 256 of 1024 slots: 64 active streams × ordered/unordered counters × current/held generations. This bounds the prefix contexts that can coexist. Delivered unordered gaps still retain markers until their missing prefix arrives.

Before this policy, four occupied metadata slots could reject the oldest missing transmission despite 15 free payload bytes. `dash test/sctp-irx-slots.sh` checks prefix admission, marker retirement and retransmission, then fills all 1024 slots across the reactor's four contexts per stream.

This protects metadata capacity. Full-byte-budget progress remains unproven; startup keeps interleaving disabled. [Byte budget](sctp-irx-budget.md).
