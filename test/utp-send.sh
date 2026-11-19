set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
awk -f lib/core/bytes.awk -f lib/core/rto.awk -f lib/utp/wire.awk \
    -f lib/utp/send.awk -f test/utp-send.awk -f test/utp-send-window.awk
