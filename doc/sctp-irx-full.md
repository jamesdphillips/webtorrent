# Full receive-budget checks

Run `dash test/sctp-irx-full.sh` alone or through the default suite. These [SCTP](glossary.md#sctp) checks inject decoded chunks; wire checks are separate. All bytes are compared in two 4 MiB cases over 64 streams: nearly-complete messages with one-byte tails, and a full future-message cache reclaiming space for missing prefixes. The latter covers receipt revocation, wrap and retransmission.

Both shells pass. Packed fragment strings use about 23 MiB of peak resident memory versus 361 MiB before. Local runs take 19.88 versus 19.16 seconds; these are single-host observations, not whole-CLI measurements. [Comparison](../ref/os-transport/irx-packed-budget-proof.json) · [Baseline](../ref/os-transport/irx-full-budget-proof.json).

These cases do not prove all admission or independent-peer behavior. Startup keeps [interleaving](glossary.md#message-interleaving) disabled. [Byte budget](sctp-irx-budget.md) · [Metadata slots](sctp-irx-slots.md).
