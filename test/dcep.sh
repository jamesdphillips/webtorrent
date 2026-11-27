set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LC_ALL=C
export LC_ALL
for check in dcep dcep-modes;do
    awk -f lib/core/bytes.awk -f lib/core/utf8.awk -f lib/sctp/dcep.awk -f "test/$check.awk"
done
printf 'PASS: channel OPEN, role parity, lengths, and UTF-8 scalar bounds\n'
