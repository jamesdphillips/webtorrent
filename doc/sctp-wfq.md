# Weighted stream service

The [SCTP](glossary.md#sctp) scheduler accepts one pending fragment per stream, up to 64 streams. `sctp_wfq_offer` takes a stream number, 1–1024 payload bytes and a positive 16-bit weight. `sctp_wfq_pick` returns the stream with the earliest weighted finish tag, or -1 when empty. Ties use stream number.

Call `sctp_wfq_sent` only after credit and transmission-number allocation succeed. It spends service and removes that head; retries do not spend service again. `sctp_wfq_cancel` removes an abandoned head without spending service. Idle streams bank no credit. Tags are relative to the last selected finish, keeping the virtual clock bounded.

Run `dash test/sctp-wfq.sh`. Tests cover 128/256/512/1024 byte shares, unequal fragment sizes, extreme weights, idle return and limits. The live queue still needs binding; its adapter must map zero priority to a positive weight. [Rules](../ref/os-transport/rfc8260.txt), §3.6; [channel priorities](../ref/os-transport/rfc8831.txt), §6.4.
