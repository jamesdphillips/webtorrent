set -eu
cd "$(dirname "$0")/.."
for runner in dash /bin/sh;do "$runner" test/rtc-stream-shutdown/check.sh;done
