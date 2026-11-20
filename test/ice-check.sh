set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. lib/ice/check.sh
for check in role pairs queue transaction receive nomination nomination-multiple failure base remote candidate candidate-reference candidate-foundation wire-limits;do
    ice_check_awk -f test/ice-check/assert.awk -f test/ice-check/session-test-helper.awk \
        -f "test/ice-check/$check-test.awk" /dev/null
done
. ./test/ice-check/vectors.sh
