set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LC_ALL=C
export LC_ALL
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-stun.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
# Read the first three published packets, not packets made by our encoder.
awk '
    /^2\.[123]\. / { id=substr($1,3,1) }
    /^2\.4\. / { id=0 }
    id && $1 ~ /^[0-9a-f][0-9a-f]$/ && $4 ~ /^[0-9a-f][0-9a-f]$/ {
        for (i=1; i<=4; i++) {
            value=0
            for (j=1; j<=2; j++) value=value*16+index("0123456789abcdef",substr($i,j,1))-1
            packet[id]=packet[id] " " value
        }
    }
    END { for (id=1; id<=3; id++) print id packet[id] }
' ref/os-transport/rfc5769.txt >"$work/vectors"
