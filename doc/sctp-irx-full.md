# Full receive-budget checks

Run `dash test/sctp-irx-full.sh` explicitly. These [SCTP](glossary.md#sctp) checks inject decoded chunks; wire checks are separate. All bytes are compared in two 4 MiB cases over 64 streams: nearly-complete messages with one-byte tails, and a full future-message cache reclaiming space for missing prefixes. The latter covers receipt revocation, wrap and retransmission.

Both shells pass. The baseline uses about 361 MiB of peak resident memory and takes 19 seconds on this host; these are local observations, not limits or whole-CLI measurements. The per-byte array representation needs compaction before this stress check joins the default suite. [Run record](../ref/os-transport/irx-full-budget-proof.json).

These cases do not prove all admission or independent-peer behavior. Startup keeps [interleaving](glossary.md#message-interleaving) disabled. [Byte budget](sctp-irx-budget.md) · [Metadata slots](sctp-irx-slots.md).
