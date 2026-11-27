set -eu
root=$1;hub=$2;role=$3
. "$TEST_WS_ROOT/server-io.sh"
. "$LIB_DIR/core/clock.sh"
trap 'exit 143' HUP INT TERM
limit=$(($(transport_now "$hub/clock")+180000))
if [ "$role" = seed ];then
 until [ -f "$hub/download$RTC_SEED_CLIENTS/started.json" ];do
  [ "$(transport_now "$hub/clock")" -lt "$limit" ];sleep .02
 done
fi
for index in 1 2;do
 [ "$index" -le "$RTC_SEED_CLIENTS" ]||break
 message=$root/answer.json
 [ "$role" != seed ]||message=$hub/download$index/offer.json
 until [ -s "$message" ];do
  [ "$(transport_now "$hub/clock")" -lt "$limit" ];sleep .02
 done
 ws_send_file "$message"
 [ "$role" = seed ]||break
done
: >"$root/forwarded"
