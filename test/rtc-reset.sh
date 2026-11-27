set -eu
cd "$(dirname "$0")/.."
dash test/rtc-reset-pair.sh
for runner in dash /bin/sh;do
 ICE_PEER_SHELL=$runner RTC_METADATA_SHELL=$runner "$runner" test/rtc-reset-download.sh
done
