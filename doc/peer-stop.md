# Tracker shutdown

After its first tracker update, a peer session turns signals into its own stop marker. It releases active peers, waits for them, then sends stopped and Close1000. Early connect cancellation still exits143. Later reconnect waits check the same marker; a started connection awaiting its first update still takes normal shutdown. Once shutdown begins, repeated signals cannot interrupt its waits. Existing10s close and2s reply limits remain.

`dash test/ws-stop-all.sh` checks both shells: stop marker, TERM, repeat TERM, early cancellation, stalled reconnect upgrade/update and missing close reply. The old TERM path fails strict stopped/Close checks. A separate cooperative actor models an established peer and must see release before exit0. These owned local socket/lifecycle checks do not prove [SCTP](glossary.md#sctp) or browser transfer. The independent Safari fixture must separately verify actual CLI seeding and native shutdown.
