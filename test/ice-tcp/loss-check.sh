set -eu
cd "$(dirname "$0")/../.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/ice/consent.sh"
for check in consent loss reconnect;do
 set -- -f test/ice-check/assert.awk
 if [ "$check" = consent ];then set -- "$@" -f test/ice-tcp/consent-helper.awk
 else set -- "$@" -f "$LIB_DIR/rtc/candidate-await.awk" -f test/ice-tcp/loss-helper.awk;fi
 ice_consent_awk "$@" -f "test/ice-tcp/$check.awk" /dev/null
done
ice_consent_awk -f test/ice-check/assert.awk -f test/ice-check/session-test-helper.awk -f test/ice-tcp/limits.awk /dev/null
