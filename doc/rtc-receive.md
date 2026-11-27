# Reactor receipt and reset checks

Run `dash test/rtc-receive.sh`. It drives production [SCTP](glossary.md#sctp) receipt, reassembly, inbox files and [reset](sctp-reset.md) handlers. Setup and transport are controlled; shutdown activity is stubbed.

Checks cover [I-DATA](glossary.md#message-interleaving) and I-FORWARD receipt, wrong-mode rejection, old/new reset generations, exact binary inbox files, channel reuse, both outgoing MID counters and a stream first discovered after its reset request. Ordinary DATA keeps its 64 KiB receive cache. The I-DATA branch uses a bounded 4 MiB cache and 1024 message slots; its 64 KiB message limit remains.

Both directions of stream reset must finish before held messages reopen a channel. A late-discovered old stream receives its cutoff marker before its counters reset. Consuming notices returns credit.

[Startup](sctp-capabilities.md) binds I-DATA; [pressure checks](sctp-irx-full.md) cover two cases. [Storage](sctp-irx-reset.md) · [Budget](sctp-irx-budget.md).
