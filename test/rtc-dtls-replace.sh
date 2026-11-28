set -eu
cd "$(dirname "$0")/.."
for runner in dash /bin/sh;do
 host=127.0.0.1;[ "$runner" != /bin/sh ]||host=::1
 RTC_METADATA_SHELL=$runner ICE_PEER_SHELL=$runner RTC_TCP_HOST=$host "$runner" test/rtc-dtls-replace/run.sh
done
