set -eu
cd "$(dirname "$0")/.."
for runner in dash /bin/sh;do
 for phase in answer resolve;do
  for kind in stop release term death agent;do
   RTC_PROJECT=$PWD RTC_EARLY_SHELL=$runner RTC_EARLY_HOST=127.0.0.1 RTC_EARLY_CARRIER=udp RTC_EARLY_PHASE=$phase CANCEL_KIND=$kind "$runner" test/rtc-early-cancel/run.sh
  done
 done
done
