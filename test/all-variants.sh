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
/bin/sh test/rtc-pmtu-carrier.sh

/bin/sh test/rtc-pmtu-relay.sh

/bin/sh test/peer-greeting.sh
/bin/sh test/rtc-metadata-control.sh

/bin/sh test/stream-poll.sh

PREBUILT_TEST_SHELL=/bin/sh /bin/sh test/native-prebuilt.sh

CRYPTO_FILTER_SHELL=/bin/sh /bin/sh test/crypto-filters.sh
