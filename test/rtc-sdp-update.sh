set -eu
cd "$(dirname "$0")/.."
RTC_PROJECT=$PWD;TRAFFIC_ROOT=$PWD/test/rtc-update
export RTC_PROJECT TRAFFIC_ROOT
for runner in dash /bin/sh;do
 for carrier in tcp mixed;do
  host=127.0.0.1;[ "$runner" != /bin/sh ]||host=::1
  [ "$carrier" != mixed ]||host=127.0.0.1
  RTC_METADATA_SHELL=$runner ICE_PEER_SHELL=$runner RTC_TCP_HOST=$host RTC_TRAFFIC_CARRIER=$carrier "$runner" test/rtc-traffic/run.sh
 done
done
