set -eu
root=$1;hub=$2;role=$3
. "$TEST_WS_ROOT/server-io.sh"
. "$LIB_DIR/core/clock.sh"
trap 'exit 143' HUP INT TERM
message=$hub/download/answer.json
[ "$role" != seed ]||message=$hub/download/offer.json
limit=$(($(transport_now "$hub/clock")+180000))
until [ -s "$message" ];do
 [ "$(transport_now "$hub/clock")" -lt "$limit" ];sleep .02
done
ws_send_file "$message"
: >"$root/forwarded"
