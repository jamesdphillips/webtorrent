set -eu
cd "$(dirname "$0")/../.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/ice/check.sh"
ice_check_awk -f "$LIB_DIR/rtc/candidate-await.awk" -f test/ice-check/assert.awk -f test/ice-tcp/transport.awk /dev/null
ice_check_awk -f test/ice-check/assert.awk -f test/ice-check/session-test-helper.awk -f test/ice-tcp/connection.awk /dev/null
ice_check_awk -f test/ice-check/assert.awk -f test/ice-check/session-test-helper.awk -f test/ice-tcp/reliable.awk /dev/null
ice_check_awk -f test/ice-check/assert.awk -f test/ice-tcp/reuse.awk /dev/null
