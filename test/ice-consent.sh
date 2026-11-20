set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. lib/ice/consent.sh
ice_consent_awk -f test/ice-consent.awk /dev/null
