set -eu
cd "$(dirname "$0")/.."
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
for id in 1 2 3; do
    sed -n "${id}p" "$work/vectors" >"$work/vector"
    awk -v work="$work" -f lib/bytes.awk -f lib/stun.awk -f test/stun.awk \
        "$work/vector" >"$work/input.$id"
    /usr/bin/openssl dgst -sha1 -hmac 'VOkJxbRl1RmTxUk/WvJxBt' -binary \
        <"$work/input.$id" >"$work/mac"
    cmp "$work/expected.$id" "$work/mac"
    /usr/bin/openssl dgst -sha1 -hmac wrong-password -binary \
        <"$work/input.$id" >"$work/mac"
    if cmp -s "$work/expected.$id" "$work/mac"; then exit 1; fi
    /usr/bin/openssl dgst -sha1 -hmac 'VOkJxbRl1RmTxUk/WvJxBt' -binary \
        <"$work/unadjusted.$id" >"$work/mac"
    if cmp -s "$work/expected.$id" "$work/mac"; then exit 1; fi
done
printf 'PASS: RFC STUN requests, IPv4/IPv6 addresses, CRC, HMAC input, and rejection\n'
