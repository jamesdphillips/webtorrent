set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
for check in contrib check-project-quotas quota-categories extension-quotas bindings native-cache library engine-default transmission-profile-restore bencode-binary torrent-info merkle merkle-owner merkle-job torrent-v2 v2 \
    torrent-url torrent-https magnet magnet-reject rtc-magnet rtc-magnet-download rtc-magnet-v2-download rtc-turn-download rtc-interleaving rtc-magnet-hybrid-download utp-metadata download tracker-response udp-tracker-wire udp-tracker udp-resolver-cancel peer-pool peer-pool-finish peer-progress stream-poll peer-greeting peer-connect rtc-pool rtc-agent rtc-metadata rtc-metadata-control rtc-metadata-tree peer-stream peer-close peer-reader-fds peer-download peer-concurrent peer-failover peer-supervision pipeline pex pex-update pex-forward pex-live pex-outgoing pex-cli resume-store resume-cli resume-http seed seed-all utp-seed utp-interop seed-tiny seed-mixed seed-utp-cancel clock clock-values datagram datagram-df datagram-bind datagram-deadline datagram-time datagram-dns tcp-accept \
    utp-wire utp-session utp-socket utp-receive utp-reorder utp-send utp-send-stream utp-loss utp-congestion utp-congestion-socket utp-stream utp-stream-loss utp-stream-half utp-stream-window utp-stream-cancel utp-route utp-pool utp-controller utp-pool-cancel utp-peer utp-peer-force dht-shared-queue dht-packet dht-routing dht-lookup dht-datagram dht-token dht-worker dht-worker-sh dht-cli dht-utp private-tracker dtls-handshake dtls-ready tls tls-name turn-tls udp \
    tcp tcp-send-error udp-route dtls-server dtls-server-delay dtls-relay dtls-wire dtls-map dtls-probe-carrier sctp sctp-heartbeat sctp-pmtu sctp-session sctp-capabilities rto sctp-tx sctp-send sctp-partial sctp-defer sctp-probe sctp-retry sctp-rx sctp-idata sctp-irx sctp-irx-full sctp-irx-slots sctp-irx-reset sctp-iforward sctp-isend sctp-wfq \
    rtc-heartbeat-pair rtc-pmtu rtc-pmtu-parent rtc-pmtu-relay rtc-sdp rtc-message-limit rtc-rebind rtc-sdp-download rtc-sender rtc-receive rtc-reset rtc-stream-reset browser-receive dcep stun stun-reply ice-packet ice-packet-reject ice-packet-owner ice-packet-job ice-hosts ice-host-record ice-host-bind ice-check ice-consent rtc-df-consent turn-df ice-tcp-wire rtc-tcp tcp-retire utp-close-signal; do
    dash "test/$check.sh"
done
for mode in duplicate unsolicited unaligned wrong-index wrong-size corrupt short oversized flood; do
    dash test/pipeline.sh "$mode"
done
dash test/pipeline.sh duplicate system
for mode in wrong-source wrong-transaction drop quiet; do
    dash test/udp-tracker.sh "$mode"
done

UTP_METADATA_SHELL=/bin/sh dash test/utp-metadata.sh
PEER_STREAM_SHELL=/bin/sh dash test/peer-stream.sh

dash test/rtc-interleaving.sh fallback
dash test/rtc-reset-pair.sh no
dash test/rtc-stream-reset.sh no
dash test/rtc-stream-reset.sh yes association
dash test/rtc-stream-reset.sh no association
RTC_METADATA_SHELL=/bin/sh /bin/sh test/rtc-stream-reset.sh
RTC_METADATA_SHELL=/bin/sh /bin/sh test/rtc-stream-reset.sh no
RTC_METADATA_SHELL=/bin/sh /bin/sh test/rtc-stream-reset.sh yes association
RTC_METADATA_SHELL=/bin/sh /bin/sh test/rtc-stream-reset.sh no association

dash test/rtc-sdp-download.sh fallback
dash test/rtc-message-limit.sh no
/bin/sh test/rtc-sdp.sh
RTC_METADATA_SHELL=/bin/sh /bin/sh test/rtc-message-limit.sh
RTC_METADATA_SHELL=/bin/sh /bin/sh test/rtc-message-limit.sh no

dash test/rtc-heartbeat-pair.sh no
RTC_METADATA_SHELL=/bin/sh /bin/sh test/rtc-heartbeat-pair.sh
RTC_METADATA_SHELL=/bin/sh /bin/sh test/rtc-heartbeat-pair.sh no

/bin/sh test/datagram-df.sh

/bin/sh test/rtc-df-consent.sh

/bin/sh test/sctp-heartbeat.sh

/bin/sh test/dtls-probe-carrier.sh
DTLS_PROBE_BITS=128 dash test/dtls-probe-carrier.sh
DTLS_PROBE_BITS=128 /bin/sh test/dtls-probe-carrier.sh

/bin/sh test/tcp-send-error.sh

/bin/sh test/sctp-pmtu.sh

/bin/sh test/dtls-wire.sh

/bin/sh test/dtls-map.sh

/bin/sh test/rtc-pmtu.sh
/bin/sh test/rtc-pmtu-parent.sh

/bin/sh test/rtc-pmtu-relay.sh

/bin/sh test/peer-greeting.sh
/bin/sh test/rtc-metadata-control.sh

/bin/sh test/stream-poll.sh
