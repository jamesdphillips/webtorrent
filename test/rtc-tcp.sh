set -eu
cd "$(dirname "$0")/.."
dash test/rtc-failure-snapshot-check.sh
dash test/peer-retire-metadata.sh
for runner in dash /bin/sh;do
 ICE_PEER_SHELL=$runner "$runner" test/base-idle.sh
 ICE_PEER_SHELL=$runner "$runner" test/base-pressure.sh
 "$runner" test/ice-lite-sdp.sh
 "$runner" test/ice-lite-agent.sh
 LITE_SHELL=$runner "$runner" test/ice-lite-native.sh
 "$runner" test/ice-tcp/check.sh
 "$runner" test/ice-tcp/loss-check.sh
 "$runner" test/tcp-sdp.sh
 "$runner" test/tcp-abort.sh
 "$runner" test/tcp-restart-staging.sh
 ICE_PEER_SHELL=$runner "$runner" test/rtc-tcp-close.sh
 host=127.0.0.1;[ "$runner" != /bin/sh ]||host=::1
 TCP_AGENT_NATIVE=yes TCP_OWNER_HOST=$host ICE_PEER_SHELL=$runner "$runner" test/ice-tcp/agent.sh
 TCP_OWNER_HOST=$host ICE_PEER_SHELL=$runner "$runner" test/tcp-owner-native.sh
 TCP_OWNER_HOST=$host ICE_PEER_SHELL=$runner "$runner" test/tcp-gather.sh
 for mode in terminate expiry;do
  TCP_CANCEL_MODE=$mode TCP_OWNER_HOST=$host ICE_PEER_SHELL=$runner "$runner" test/tcp-owner-cancel.sh
 done
 ICE_PEER_SHELL=$runner RTC_METADATA_SHELL=$runner "$runner" test/rtc-mixed-restart-download.sh
 RTC_TCP_HOST=$host ICE_PEER_SHELL=$runner RTC_METADATA_SHELL=$runner "$runner" test/rtc-sdp-identity-download.sh
done
ICE_PEER_SHELL=/bin/sh RTC_TCP_HOST=::1 RTC_METADATA_SHELL=/bin/sh /bin/sh test/rtc-tcp-restart-download.sh
dash test/rtc-tcp-isolation.sh
dash test/rtc-tcp-traffic.sh
dash test/rtc-sdp-restart.sh
dash test/rtc-sdp-update.sh
dash test/rtc-sdp-port.sh
dash test/rtc-dtls-replace.sh
dash test/rtc-sdp-identity.sh
dash test/rtc-sdp-media.sh
