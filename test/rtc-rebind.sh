set -eu
cd "$(dirname "$0")/.."
for runner in dash /bin/sh;do
 for mode in yes no;do RTC_METADATA_SHELL=$runner "$runner" test/rtc-rebind/pair.sh "$mode";done
done
CHANNEL_STREAM_RESET=no dash test/rtc-rebind/pair.sh no
RTC_PROJECT=$PWD;TRAFFIC_ROOT=$PWD/test/rtc-rebind/traffic
export RTC_PROJECT TRAFFIC_ROOT
for runner in dash /bin/sh;do
 for carrier in tcp mixed;do
  host=127.0.0.1;[ "$runner" != /bin/sh ]||host=::1
  [ "$carrier" != mixed ]||host=127.0.0.1
  RTC_METADATA_SHELL=$runner ICE_PEER_SHELL=$runner RTC_TCP_HOST=$host RTC_TRAFFIC_CARRIER=$carrier "$runner" test/rtc-traffic/run.sh
 done
done
