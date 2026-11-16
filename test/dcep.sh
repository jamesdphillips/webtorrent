set -eu
cd "$(dirname "$0")/.."
LC_ALL=C
export LC_ALL
awk -f lib/bytes.awk -f lib/utf8.awk -f lib/dcep.awk -f test/dcep.awk
printf 'PASS: channel OPEN, role parity, lengths, and UTF-8 scalar bounds\n'
