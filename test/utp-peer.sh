set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;export LIB_DIR
. "$LIB_DIR/native/build-datagram.sh"
UTP_TEST_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-peer.XXXXXXXX")
UTP_TEST_SOURCE=$PWD
export UTP_TEST_ROOT UTP_TEST_SOURCE
trap 'rm -rf "$UTP_TEST_ROOT"' 0
build_datagram "$UTP_TEST_ROOT/udp"
mkdir "$UTP_TEST_ROOT/bin"
printf '%s\n' '#!/bin/sh' 'exec /bin/sh "$UTP_TEST_SOURCE/test/utp-nc.sh" "$@"' > "$UTP_TEST_ROOT/bin/nc"
chmod +x "$UTP_TEST_ROOT/bin/nc"
PATH=$UTP_TEST_ROOT/bin:$PATH;export PATH
PEER_TEST_TRANSPORT=uTP;PEER_TEST_OPTION=--transport=${1-auto}
export PEER_TEST_TRANSPORT PEER_TEST_OPTION
dash test/peer-download.sh
printf 'PASS: CLI %s uTP download, concurrent partial peers, verified bytes, cross-file output\n' "${1-auto}"
