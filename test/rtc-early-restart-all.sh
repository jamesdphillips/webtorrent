set -eu
cd "$(dirname "$0")/.."
for runner in dash /bin/sh;do
 for carrier in udp tcp;do
  RTC_METADATA_SHELL=$runner RTC_TRAFFIC_CARRIER=$carrier "$runner" test/rtc-early-restart.sh
 done
done
