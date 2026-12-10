set -eu
cd "$(dirname "$0")/.."
for runner in dash /bin/sh;do
 for host in 127.0.0.1 ::1;do
  for carrier in udp tcp;do
   for phase in answer resolve;do
    RTC_EARLY_SHELL=$runner RTC_EARLY_HOST=$host RTC_EARLY_CARRIER=$carrier RTC_EARLY_PHASE=$phase "$runner" test/rtc-early.sh
   done
  done
 done
 for phase in answer resolve;do
  RTC_EARLY_SHELL=$runner RTC_EARLY_HOST=127.0.0.1 RTC_EARLY_CARRIER=relay RTC_EARLY_PHASE=$phase "$runner" test/rtc-early.sh
 done
done
