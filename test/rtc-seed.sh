set -eu
cd "$(dirname "$0")/.."
RTC_PROJECT=$PWD;RTC_SEED_TEST_DIR=$PWD/test/rtc-seed
RTC_SEED_CLIENTS=2
export RTC_PROJECT RTC_SEED_TEST_DIR RTC_SEED_CLIENTS
for runner in dash /bin/sh;do
 RTC_SEED_TEST_SHELL=$runner dash test/rtc-seed/check.sh
done
