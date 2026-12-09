set -eu
cd "$(dirname "$0")/.."
unset CHANNEL_STREAM_RESET
for runner in dash /bin/sh;do
 for interleave in yes no;do
  for mode in local empty reset association;do
   RTC_METADATA_SHELL=$runner "$runner" test/rtc-stream-reset.sh "$interleave" "$mode"
  done
  CHANNEL_STREAM_RESET=no RTC_METADATA_SHELL=$runner "$runner" test/rtc-stream-reset.sh "$interleave" local
 done
done
