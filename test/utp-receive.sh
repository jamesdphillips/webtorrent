set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
awk -f lib/core/bytes.awk -f lib/utp/wire.awk -f lib/utp/session.awk \
    -f lib/utp/receive.awk -f test/utp-receive.awk -f test/utp-receive-window.awk
