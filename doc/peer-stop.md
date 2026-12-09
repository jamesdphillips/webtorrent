# Tracker shutdown

After its first tracker update, a peer session turns signals into its own stop marker. It releases active peers, waits for them, then sends stopped and Close 1000. Early connect cancellation still exits 143. Later reconnect waits check the same marker; a started connection awaiting its first update still takes normal shutdown. Once shutdown begins, repeated signals cannot interrupt its waits. The close and reply limits stay at 10 and 2 seconds.

`dash test/ws-stop-all.sh` checks both shells: stop marker, TERM, repeat TERM, early cancellation, stalled reconnect upgrade/update and missing close reply. The old TERM path fails strict stopped/Close checks. A separate cooperative actor models an established peer and must see release before exit 0. These owned local socket/lifecycle checks do not prove [SCTP](glossary.md#sctp) or browser transfer. [Actual Safari seeding](browser-seed.md) separately verifies native shutdown and tracker stopped/Close 1000.
