set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
root=$1
: > "$root/listening"
exec "$root/udp" accept /bin/sh "$V2_TEST_DIR/metadata-peer.sh" "$root/seed"
