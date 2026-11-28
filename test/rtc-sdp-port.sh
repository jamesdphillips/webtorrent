set -eu
cd "$(dirname "$0")/.."
unset CHANNEL_LOCAL_PORT CHANNEL_PEER_PORT
RTC_PROJECT=$PWD;export RTC_PROJECT
for runner in dash /bin/sh;do
 "$runner" test/rtc-sdp.sh
 "$runner" test/rtc-sdp-zero.sh
 for carrier in tcp mixed;do
  host=127.0.0.1;[ "$runner" != /bin/sh ]||host=::1
  [ "$carrier" != mixed ]||host=127.0.0.1
  TRAFFIC_ROOT=$PWD/test/rtc-port/traffic RTC_METADATA_SHELL=$runner ICE_PEER_SHELL=$runner RTC_TCP_HOST=$host RTC_TRAFFIC_CARRIER=$carrier "$runner" test/rtc-traffic/run.sh
  mode=offer
  case $runner:$carrier in dash:mixed|/bin/sh:tcp) mode=answer;;esac
  TRAFFIC_ROOT=$PWD/test/rtc-port/cold RTC_PORT_INITIAL_ZERO=$mode RTC_METADATA_SHELL=$runner ICE_PEER_SHELL=$runner RTC_TCP_HOST=$host RTC_TRAFFIC_CARRIER=$carrier "$runner" test/rtc-traffic/run.sh
 done
done
for runner in dash /bin/sh;do
 mode=offer;[ "$runner" != /bin/sh ]||mode=answer
 TRAFFIC_ROOT=$PWD/test/rtc-port/decline RTC_PORT_INITIAL_ZERO=$mode RTC_TRAFFIC_STREAM=yes RTC_METADATA_SHELL=$runner ICE_PEER_SHELL=$runner RTC_TRAFFIC_CARRIER=mixed "$runner" test/rtc-traffic/run.sh
done
dash test/rtc-sdp-port-zero-restart.sh
