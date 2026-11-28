set -eu
cd "$(dirname "$0")/.."
RTC_PROJECT=$PWD;export RTC_PROJECT
for runner in dash /bin/sh;do
 "$runner" test/rtc-media-model.sh
 for carrier in tcp udp;do
  for kind in offer answer;do
   for stream in no yes;do
    RTC_METADATA_SHELL=$runner RTC_TRAFFIC_CARRIER=$carrier RTC_MEDIA_INITIAL=$kind RTC_TRAFFIC_STREAM=$stream "$runner" test/rtc-media-initial.sh
   done
  done
  host=127.0.0.1;[ "$runner:$carrier" != /bin/sh:tcp ]||host=::1
  TRAFFIC_ROOT=$PWD/test/rtc-media/live RTC_METADATA_SHELL=$runner RTC_TCP_HOST=$host RTC_TRAFFIC_CARRIER=$carrier "$runner" test/rtc-traffic/run.sh
 done
 TRAFFIC_ROOT=$PWD/test/rtc-media/stream RTC_METADATA_SHELL=$runner RTC_TCP_HOST=$host RTC_TRAFFIC_STREAM=yes "$runner" test/rtc-traffic/run.sh
done
for kind in update offer identity-offer;do
 TRAFFIC_ROOT=$PWD/test/rtc-media/answer RTC_MEDIA_OFFER_KIND=$kind RTC_TRAFFIC_CARRIER=udp dash test/rtc-traffic/run.sh
done
TRAFFIC_ROOT=$PWD/test/rtc-media/timeout dash test/rtc-traffic/run.sh
