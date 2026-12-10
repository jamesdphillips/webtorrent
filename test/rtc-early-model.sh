set -eu
cd "$(dirname "$0")/.."
for runner in dash /bin/sh;do
 RTC_PROJECT=$PWD MODEL_SHELL=$runner "$runner" test/rtc-early-model/run.sh
done
