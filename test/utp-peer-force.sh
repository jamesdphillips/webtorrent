set -eu
cd "$(dirname "$0")/.."
dash test/utp-peer.sh utp
