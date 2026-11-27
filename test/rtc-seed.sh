set -eu
cd "$(dirname "$0")/.."
RTC_PROJECT=$PWD;RTC_SEED_TEST_DIR=$PWD/test/rtc-seed
export RTC_PROJECT RTC_SEED_TEST_DIR
for runner in dash /bin/sh;do
 RTC_SEED_TEST_SHELL=$runner dash test/rtc-seed/check.sh
done
