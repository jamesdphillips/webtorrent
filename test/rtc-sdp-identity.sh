set -eu
cd "$(dirname "$0")/.."
RTC_PROJECT=$PWD;TRAFFIC_ROOT=$PWD/test/rtc-identity
export RTC_PROJECT TRAFFIC_ROOT
for runner in dash /bin/sh;do
 "$runner" test/rtc-identity-model.sh
 "$runner" test/rtc-identity-dead.sh
 for carrier in tcp udp;do
  host=127.0.0.1
  [ "$runner:$carrier" != /bin/sh:tcp ]||host=::1
  combined=no;swap=no
  [ "$runner:$carrier" != dash:udp ]||combined=yes
  [ "$runner:$carrier" != /bin/sh:tcp ]||swap=yes
  RTC_IDENTITY_COMBINED=$combined RTC_IDENTITY_SWAP=$swap RTC_METADATA_SHELL=$runner ICE_PEER_SHELL=$runner RTC_TCP_HOST=$host RTC_TRAFFIC_CARRIER=$carrier "$runner" test/rtc-traffic/run.sh
 done
done
TRAFFIC_ROOT=$PWD/test/rtc-identity/reject RTC_METADATA_SHELL=dash ICE_PEER_SHELL=dash RTC_TRAFFIC_CARRIER=udp dash test/rtc-traffic/run.sh
