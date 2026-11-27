RTC_TRAFFIC_NEW_LIMIT=128;export RTC_TRAFFIC_NEW_LIMIT
. "$(dirname "$0")/rtc-tcp-traffic.sh"
for runner in dash /bin/sh;do
 host=127.0.0.1;[ "$runner" != /bin/sh ]||host=::1
 RTC_METADATA_SHELL=$runner ICE_PEER_SHELL=$runner RTC_TCP_HOST=$host "$runner" test/rtc-sdp-restart-download.sh
done
