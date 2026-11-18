set -eu
cd "$(dirname "$0")/.."
LC_ALL=C; export LC_ALL
. ./test/dht-helper.sh
: > "$work/input"
step -f test/dht-routing.awk
