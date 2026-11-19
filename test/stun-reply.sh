. "$(dirname "$0")/stun-fixture.sh"
password=VOkJxbRl1RmTxUk/WvJxBt
sed -n '1p' "$work/vectors" | awk '{ for (i=2; i<=NF; i++) printf "%c",$i }' >"$work/request"
reply() { dash bin/webtorrent-stun-reply "$1" "$2" "$3" "$4" <"$work/request"; }
reply evtj:h6vY "$password" 192.0.2.1 32853 >"$work/response"
od -An -v -tu1 "$work/response" >"$work/response.bytes"
awk -v expected="$work/expected" -f lib/core/bytes.awk -f lib/ice/stun.awk \
    -f test/stun-reply.awk "$work/response.bytes" >"$work/preimage"
/usr/bin/openssl dgst -sha1 -hmac "$password" -binary <"$work/preimage" >"$work/mac"
cmp "$work/expected" "$work/mac"
reject() {
    if reply "$@" >"$work/rejected"; then printf 'FAIL: accepted bad input\n' >&2; exit 1; fi
    [ ! -s "$work/rejected" ]
}
reject evtj:h6vY wrongpassword 192.0.2.1 32853
reject evtj:other "$password" 192.0.2.1 32853
reject evtj:h6vY "$password" 256.0.2.1 32853
reject evtj:h6vY "$password" 192.0.2.1 65536
cp "$work/request" "$work/original"
od -An -v -tu1 "$work/request" >"$work/bytes"
# A changed MAC with a fresh valid CRC must still fail authentication.
awk -f lib/core/bytes.awk -f lib/ice/stun.awk -f - "$work/bytes" >"$work/request" <<'AWK'
{ for (i=1; i<=NF; i++) b[++n]=$i }
END {
    if (!stun_layout(b,n,a)) exit 1
    b[a[8]+4]=xor32(b[a[8]+4],1)
    be_put(b,n-3,xor32(crc32(b,n-8,3988292384,0),1398035790),4)
    for (i=1; i<=n; i++) printf "%c",b[i]
}
AWK
reject evtj:h6vY "$password" 192.0.2.1 32853
. "$LIB_DIR/ice/reply.sh"
if stun_reply evtj:h6vY "$password" 192.0.2.1 32853 < "$work/request" > "$work/rejected"; then exit 1; fi
[ ! -s "$work/rejected" ]
if stun_reply evtj:h6vY wrongpassword 192.0.2.1 32853 < "$work/original" > "$work/rejected"; then exit 1; fi
[ ! -s "$work/rejected" ]
cp "$work/original" "$work/request"
# A username appended after integrity is unprotected and cannot override it.
awk -f lib/core/bytes.awk -f lib/ice/stun.awk -f - "$work/bytes" >"$work/request" <<'AWK'
{ for (i=1; i<=NF; i++) b[++n]=$i }
END {
    for (i=1; i<=n-8; i++) r[i]=b[i]
    be_put(r,n-7,6,2); be_put(r,n-5,4,2)
    for (i=n-3; i<=n; i++) r[i]=88
    for (i=1; i<=8; i++) r[n+i]=b[n-8+i]
    n+=8; be_put(r,3,n-20,2)
    be_put(r,n-3,xor32(crc32(r,n-8,3988292384,0),1398035790),4)
    for (i=1; i<=n; i++) printf "%c",r[i]
}
AWK
reply evtj:h6vY "$password" 192.0.2.1 32853 >"$work/after"
cmp "$work/response" "$work/after"
dd if=/dev/zero of="$work/request" bs=4097 count=1 2>/dev/null
reject evtj:h6vY "$password" 192.0.2.1 32853
printf 'PASS: authenticated STUN reply, mapped peer, request binding, and rejection\n'
